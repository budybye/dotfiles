# Makefile for dotfiles management
# Author: budybye

SHELL := bash
.SHELLFLAGS := -ceuo pipefail
.DEFAULT_GOAL := help

# 最新の semver タグ。glob は tag.yaml と同じだが、strict semver の検証は tag.yaml 側だけ（1.2.3-rc1 も拾う）
DOTFILES_VERSION := $(shell git describe --tags --match '[0-9]*.[0-9]*.[0-9]*' --abbrev=0 2>/dev/null || echo dev)

# Docker build に渡す token。複製を repo に置かず、~/.env の MISE_GITHUB_TOKEN（権限なし）を使う
GITHUB_TOKEN ?= $(MISE_GITHUB_TOKEN)
export GITHUB_TOKEN

# Docker settings
DOCKER_REGISTRY_IMAGE ?= ghcr.io/budybye/dotfiles
# ubuntu(既定)か debian。debian の base image は .devcontainer/debian-image。tag は <distro>-full / <distro>-slim
DOCKER_DISTRO ?= ubuntu
DOCKER_BASE_IMAGE ?= $(if $(filter debian,$(DOCKER_DISTRO)),$(shell cat .devcontainer/debian-image))
DOCKER_BUILD_ARGS := $(if $(DOCKER_BASE_IMAGE),--build-arg BASE_IMAGE=$(DOCKER_BASE_IMAGE))
DOCKER_IMAGE ?= $(DOCKER_REGISTRY_IMAGE):$(DOCKER_DISTRO)-full
DOCKER_SLIM_IMAGE ?= $(DOCKER_REGISTRY_IMAGE):$(DOCKER_DISTRO)-slim
DOCKER_DEV_IMAGE ?= $(DOCKER_REGISTRY_IMAGE):dev
DOCKER_CONTAINER ?= ubuntu-dev
DOCKER_HOSTNAME ?= container
DOCKER_PORTS ?= -p 127.0.0.1:33389:3389
DOCKER_WORKDIR ?= /home/ubuntu
DOCKER_USER ?= ubuntu

# Multipass settings
MP_VM := ubuntu
MP_CPUS := 4
MP_MEMORY := 8G
MP_DISK := 42G
MP_TIMEOUT := 43210

.PHONY: help version init update apply check test completion doctor audit verify
.PHONY: docker-build docker-slim-build docker-pull docker-slim-pull docker-run docker-ghcr-run up down exec logs
.PHONY: vm-create vm-info vm-stop vm-start ssh
.PHONY: git-status age-keygen
.PHONY: clean-docker clean-vm clean list-vms list-containers system-info

##@ General

help: ## Display this help message
	@awk 'BEGIN {FS = ":.*##"; printf "\nUsage:\n  make <target>\n"} /^[a-zA-Z_0-9-]+:.*?##/ { printf "  %-20s %s\n", $$1, $$2 } /^##@/ { printf "\n%s\n", substr($$0, 5) }' $(MAKEFILE_LIST)

version: ## Show version information
	@echo "dotfiles version: $(DOTFILES_VERSION)"
	@echo "OS: $(shell uname -s)"
	@echo "Architecture: $(shell uname -m)"

##@ Setup & Installation

init: ## Initialize dotfiles with chezmoi
	@echo "Initializing dotfiles..."
	./install.sh
	@echo "✓ Dotfiles initialized successfully"

update: ## Update dotfiles from remote repository
	@echo "Updating dotfiles..."
	chezmoi update
	./scripts/bootstrap.sh
	@echo "✓ Dotfiles updated successfully"

apply: ## Apply dotfiles changes
	@echo "Applying dotfiles changes..."
	chezmoi apply
	./scripts/bootstrap.sh
	@echo "✓ Changes applied successfully"

apply-no-encrypted: ## Apply dotfiles changes without encrypted files
	@echo "Applying dotfiles changes without encrypted files..."
	chezmoi apply --exclude=encrypted
	./scripts/bootstrap.sh
	@echo "✓ Changes applied successfully (encrypted files excluded)"

##@ Development

check: ## Check dotfiles configuration (excludes encrypted/externals)
	@echo "Checking dotfiles configuration..."
	chezmoi diff --exclude=encrypted,externals
	@echo "✓ Configuration check completed"

status: ## Show chezmoi status (excludes encrypted/externals)
	@echo "Showing chezmoi status..."
	chezmoi status --exclude=encrypted,externals
	@echo "✓ Status check completed"

test: ## Run tests (render templates applicable to this OS/profile via dry-run apply)
	@echo "Dry-run apply into a temporary destination..."
	@d="$$(mktemp -d)" && trap 'rm -rf "$$d"' EXIT && chezmoi --destination "$$d" apply --dry-run --exclude=encrypted,externals
	@echo "✓ Tests completed"

completion: ## Generate chezmoi shell completion (zsh)
	@chezmoi completion zsh

doctor: ## Run chezmoi doctor (health check)
	@echo "Running chezmoi doctor..."
	chezmoi doctor
	@echo "✓ Doctor completed"

audit: ## Check mise tools for known vulnerabilities (fails if any are found)
	mise audit

verify: ## Verify destination matches chezmoi source (fails on drift)
	@echo "Verifying destination state..."
	@chezmoi verify --exclude=encrypted,externals || { echo "Destination differs from source. Run 'make check' to see the diff." >&2; exit 1; }
	@echo "✓ Verify completed"

##@ Docker

docker-build: ## Build the full Docker image tagged for GHCR
	@test -n "$${GITHUB_TOKEN:-}" || { echo "MISE_GITHUB_TOKEN (~/.env) or GITHUB_TOKEN is required for Docker builds." >&2; exit 1; }
	@echo "Building Docker image: $(DOCKER_IMAGE)..."
	cd .devcontainer && DOCKER_BUILDKIT=1 docker build --secret id=github_token,env=GITHUB_TOKEN $(DOCKER_BUILD_ARGS) -t "$(DOCKER_IMAGE)" .
	@echo "✓ Docker image built successfully: $(DOCKER_IMAGE)"

docker-slim-build: ## Build the Slim CLI image tagged for GHCR
	@test -n "$${GITHUB_TOKEN:-}" || { echo "MISE_GITHUB_TOKEN (~/.env) or GITHUB_TOKEN is required for Docker builds." >&2; exit 1; }
	@echo "Building Slim Docker image: $(DOCKER_SLIM_IMAGE)..."
	cd .devcontainer && DOCKER_BUILDKIT=1 docker build --secret id=github_token,env=GITHUB_TOKEN $(DOCKER_BUILD_ARGS) -f slim.Dockerfile -t "$(DOCKER_SLIM_IMAGE)" .
	@echo "✓ Slim Docker image built successfully: $(DOCKER_SLIM_IMAGE)"

docker-pull: ## Pull the published full GHCR image
	docker pull "$(DOCKER_IMAGE)"

docker-slim-pull: ## Pull the published Slim GHCR image
	docker pull "$(DOCKER_SLIM_IMAGE)"

docker-run: docker-build ## Build and run the full Docker image
	@echo "Running Docker container: $(DOCKER_CONTAINER)..."
	docker run \
		--rm \
		--interactive \
		--detach \
		--tty \
		--privileged \
		--name "$(DOCKER_CONTAINER)" \
		--hostname "$(DOCKER_HOSTNAME)" \
		--user "$(DOCKER_USER)" \
		--workdir "$(DOCKER_WORKDIR)" \
		--env DOCKER=true \
		$(DOCKER_PORTS) \
		"$(DOCKER_IMAGE)"
	@echo "✓ Docker container started"

docker-ghcr-run: docker-pull ## Pull and run the published GHCR image
	@echo "Running GHCR Docker container: $(DOCKER_CONTAINER)-ghcr..."
	docker run \
		--rm \
		--interactive \
		--detach \
		--tty \
		--privileged \
		--name "$(DOCKER_CONTAINER)-ghcr" \
		--hostname "$(DOCKER_HOSTNAME)-ghcr" \
		--user "$(DOCKER_USER)" \
		--workdir "$(DOCKER_WORKDIR)" \
		--env DOCKER=true \
		$(DOCKER_PORTS) \
		"$(DOCKER_IMAGE)"
	@echo "✓ GHCR Docker container started"

up: ## Start Docker Compose services
	@echo "Starting Docker Compose services..."
	cd .devcontainer && docker compose up -d --build
	@echo "✓ Services started"

down: ## Stop Docker Compose services
	@echo "Stopping Docker Compose services..."
	cd .devcontainer && docker compose down
	@echo "✓ Services stopped"

exec: ## Execute bash in Docker container
	@echo "Executing bash in $(DOCKER_CONTAINER)..."
	docker exec -it $(DOCKER_CONTAINER) /bin/bash

logs: ## Show Docker container logs
	@echo "Showing logs for $(DOCKER_CONTAINER)..."
	docker logs -f $(DOCKER_CONTAINER)

##@ Virtual Machine (Multipass)

vm-create: ## Create Multipass VM
	@echo "Creating Multipass VM: $(MP_VM)..."
	multipass launch \
		-n $(MP_VM) \
		-c $(MP_CPUS) \
		-m $(MP_MEMORY) \
		-d $(MP_DISK) \
		--timeout $(MP_TIMEOUT) \
		--cloud-init cloud-init/multipass.yaml
	@echo "✓ VM created successfully"
	@multipass exec $(MP_VM) -- tail -5 /var/log/cloud-init.log
	@echo "次に VM の中で: cd ~/dotfiles && MISE_ENV=gui,docker,rdp make init"

vm-info: ## Show VM information
	@echo "VM Information:"
	multipass info $(MP_VM)

vm-stop: ## Stop Multipass VM
	@echo "Stopping VM: $(MP_VM)..."
	multipass stop $(MP_VM)
	@echo "✓ VM stopped"

vm-start: ## Start Multipass VM
	@echo "Starting VM: $(MP_VM)..."
	multipass start $(MP_VM)
	@echo "✓ VM started"

ssh: ## SSH into Multipass VM
	@echo "Connecting to $(MP_VM) via SSH..."
	ssh $(MP_VM)

##@ Git Operations

git-status: ## Show git status
	@echo "Git Status:"
	git status

##@ Security & Encryption

age-keygen: ## Generate local Mise age identity
	@test ! -e "$(HOME)/.config/mise/age.txt" || { echo "$(HOME)/.config/mise/age.txt already exists; refusing to overwrite." >&2; exit 1; }
	@mkdir -p "$(HOME)/.config/mise"
	@chezmoi age-keygen --output="$(HOME)/.config/mise/age.txt"
	@chmod 600 "$(HOME)/.config/mise/age.txt"
	@echo "Age identity written to $(HOME)/.config/mise/age.txt"

##@ Cleanup

clean-docker: ## Clean Docker resources
	@echo "Cleaning Docker resources..."
	docker container prune -f || true
	docker image prune -f || true
	docker volume prune -f || true
	@echo "✓ Docker resources cleaned"

clean-vm: ## Delete Multipass VM
	@echo "Deleting VM: $(MP_VM)..."
	multipass delete $(MP_VM) || true
	multipass purge || true
	@echo "✓ VM deleted"

clean: clean-docker ## Clean all temporary resources
	@echo "Cleaning temporary files..."
	find . \( -path ./.git -o -path ./.jj \) -prune -o -type f \( -name "*.tmp" -o -name "*.log" \) -print -delete
	@echo "✓ Cleanup completed"

##@ Information

list-vms: ## List all Multipass VMs
	@echo "Multipass VMs:"
	multipass list

list-containers: ## List all Docker containers
	@echo "Docker Containers:"
	docker ps -a

system-info: ## Display system information
	@echo "System Information:"
	@echo "Shell: $$SHELL"
	@echo "Dotfiles Version: $(DOTFILES_VERSION)"
	@command -v chezmoi >/dev/null && echo "Chezmoi: $$(chezmoi --version)" || echo "Chezmoi: Not installed"
	@command -v docker >/dev/null && echo "Docker: $$(docker --version)" || echo "Docker: Not installed"
	@command -v multipass >/dev/null && echo "Multipass: $$(multipass version)" || echo "Multipass: Not installed"
