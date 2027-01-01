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

.PHONY: help version init update apply check diff test test-server doctor audit verify
.PHONY: docker-build docker-slim-build docker-pull docker-slim-pull docker-run docker-ghcr-run up down exec logs
.PHONY: vm-create vm-info vm-stop vm-start ssh
.PHONY: age-keygen
.PHONY: clean-docker clean-vm clean system-info

##@ General

help: ## Display this help message
	@awk 'BEGIN {FS = ":.*##"; printf "\nUsage:\n  make <target>\n"} /^[a-zA-Z_0-9-]+:.*?##/ { printf "  %-20s %s\n", $$1, $$2 } /^##@/ { printf "\n%s\n", substr($$0, 5) }' $(MAKEFILE_LIST)

version: ## Show version information
	@echo "dotfiles version: $(DOTFILES_VERSION)"
	@echo "OS: $(shell uname -s)"
	@echo "Architecture: $(shell uname -m)"

##@ Setup & Installation

init: ## Initialize dotfiles with mise
	@echo "Initializing dotfiles..."
	./install.sh
	@echo "✓ Dotfiles initialized successfully"

update: ## Update dotfiles from remote repository
	@echo "Updating dotfiles..."
	./scripts/pull.sh
	./scripts/install-mise.sh
	cd "$$HOME" && LC_ALL=C.UTF-8 mise bootstrap -y --skip tools
	@echo "✓ Dotfiles updated successfully"

apply: ## Apply dotfiles changes (MISE_ENV=... also saves the roles)
	@echo "Applying dotfiles changes..."
	cd "$$HOME" && LC_ALL=C.UTF-8 mise bootstrap -y --skip tools $(if $(MISE_ENV),--save-env)
	@echo "✓ Changes applied successfully"

##@ Development

check: ## Check dotfiles configuration
	@echo "Checking dotfiles configuration..."
	cd "$$HOME" && LC_ALL=C.UTF-8 mise dot status
	@echo "✓ Configuration check completed"

diff: ## Show what apply would change (files, packages and OS settings)
	cd "$$HOME" && LC_ALL=C.UTF-8 mise dot diff
	cd "$$HOME" && LC_ALL=C.UTF-8 mise bootstrap plan | grep -v '^unchanged'

test: ## Run dotfiles placement tests in a temporary HOME
	./tests/dotfiles.sh
	@echo "✓ Tests completed"

test-server: ## Test the server role in a throwaway Multipass VM (KEEP=1 keeps the VM)
	./tests/server-vm.sh

doctor: ## Show each drift with its cause and fix (fails if any)
	@./scripts/doctor.sh

audit: ## Check mise tools for known vulnerabilities (fails if any are found)
	mise audit

verify: ## Verify dotfiles and bootstrap state (fails on drift)
	@echo "Verifying destination state..."
	cd "$$HOME" && LC_ALL=C.UTF-8 mise dot status --missing
	cd "$$HOME" && LC_ALL=C.UTF-8 mise bootstrap plan --detailed-exitcode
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
	@echo "次に VM の中で: cd ~/dotfiles && MISE_ENV=gui,docker,rdp,server make init"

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

##@ Security & Encryption

age-keygen: ## Generate local Mise age identity
	@test ! -e "$(HOME)/.config/age/mise.txt" || { echo "$(HOME)/.config/age/mise.txt already exists; refusing to overwrite." >&2; exit 1; }
	@mkdir -p "$(HOME)/.config/age"
	@age-keygen -o "$(HOME)/.config/age/mise.txt"
	@chmod 600 "$(HOME)/.config/age/mise.txt"
	@echo "Age identity written to $(HOME)/.config/age/mise.txt"

##@ Cleanup

clean-docker: ## Remove dotfiles containers and images (nothing of other projects)
	@echo "Cleaning Docker resources..."
	docker rm "$(DOCKER_CONTAINER)" "$(DOCKER_CONTAINER)-ghcr" 2>/dev/null || true # 動いているものは残る
	docker images --format '{{.Repository}}:{{.Tag}}' "$(DOCKER_REGISTRY_IMAGE)" | grep -v ':<none>$$' | xargs -r docker rmi || true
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

system-info: ## Display system information
	@echo "System Information:"
	@echo "Shell: $$SHELL"
	@echo "Dotfiles Version: $(DOTFILES_VERSION)"
	@command -v mise >/dev/null && echo "Mise: $$(mise --version)" || echo "Mise: Not installed"
	@command -v docker >/dev/null && echo "Docker: $$(docker --version)" || echo "Docker: Not installed"
	@command -v multipass >/dev/null && echo "Multipass: $$(multipass version)" || echo "Multipass: Not installed"
