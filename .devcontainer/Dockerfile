# digest は mise run bump が上げる
ARG BASE_IMAGE=ubuntu:26.04@sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd
FROM ${BASE_IMAGE} AS base

# パッケージのインストールを非対話形式で行う
ENV DEBIAN_FRONTEND=noninteractive
ENV DOCKER=true

ENV TZ=Asia/Tokyo
ENV LANG=ja_JP.UTF-8
ENV LC_ALL=ja_JP.UTF-8
ENV LANGUAGE=ja_JP:ja

# package の一覧は config/config.*.toml だけに置き、install.sh が入れる。
# ここは、dotfiles を clone して make init を始めるのに要るものだけ。
# 以前だけ入れていたもの: byobu, gawk, pwgen, apt-transport-https, software-properties-common
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    apt-get update -y && \
    apt-get install -y --no-install-recommends ca-certificates curl git make sudo && \
    rm -rf /var/lib/apt/lists/*

# ENTRYPOINT を/usr/bin/にコピーしてシンボリックリンクを作成
COPY ./entrypoint.sh /usr/bin/
RUN ln -s /usr/bin/entrypoint.sh /usr/bin/entrypoint
RUN chmod +x /usr/bin/entrypoint

# アプリユーザー設定。Debian 系の base image には ubuntu ユーザーが無いので無ければ作る
# CMD は exec 形式で ARG を展開できない。APP_USER を変えたら run 時の引数も合わせる
ARG APP_USER=ubuntu
RUN if ! id "${APP_USER}" >/dev/null 2>&1; then \
        useradd --create-home --shell /usr/bin/zsh "${APP_USER}"; \
    fi && \
    usermod -aG sudo "${APP_USER}" && \
    echo "${APP_USER} ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/${APP_USER}" && \
    chmod 0440 "/etc/sudoers.d/${APP_USER}" && \
    mkdir -p "/home/${APP_USER}" && \
    chown -R "${APP_USER}:$(id -gn "${APP_USER}")" "/home/${APP_USER}"

USER ${APP_USER}
WORKDIR /home/${APP_USER}
# GitHub の dotfiles repository を clone する
ARG DOTFILES_REF=main
ARG DOTFILES_REV=unknown
RUN --mount=type=secret,id=github_token,env=GITHUB_TOKEN \
    echo "dotfiles revision: ${DOTFILES_REV}" && \
    if [ -n "${GITHUB_TOKEN:-}" ]; then \
        auth="$(printf 'x-access-token:%s' "${GITHUB_TOKEN}" | base64 -w0)"; \
        git -c "http.extraheader=AUTHORIZATION: basic ${auth}" \
            clone --depth=1 --branch "${DOTFILES_REF}" https://github.com/budybye/dotfiles.git; \
    else \
        git clone --depth=1 --branch "${DOTFILES_REF}" https://github.com/budybye/dotfiles.git; \
    fi && \
    if [ "${DOTFILES_REV}" != "unknown" ]; then \
        test "$(git -C dotfiles rev-parse HEAD)" = "${DOTFILES_REV}"; \
    fi
# package・設定の段（token は渡さない）。
# openssh-server が作る host 鍵は、同じ段で消す。後の段で消しても、image を取得した誰もが前の段から取り出せる。
# root に切り替えると段が分かれるので、sudo を使う
# hadolint ignore=DL3004
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    export MISE_ENV=gui,docker,rdp && \
    cd dotfiles && ./install.sh --skip final-hook && \
    sudo rm -f /etc/ssh/ssh_host_* && \
    sudo apt-get autoremove -y && \
    sudo rm -rf /var/lib/apt/lists/*
# tool の段（rate limit 回避の token はこの段だけに渡す）。
# cache と download は同じ段で消さないと image の layer に残る
RUN --mount=type=secret,id=github_token,env=GITHUB_TOKEN \
    export PATH="$HOME/.local/bin:$PATH" MISE_GITHUB_TOKEN="${GITHUB_TOKEN:-}" && \
    mise install -y && \
    mise cache clear && \
    rm -rf "$HOME/.local/share/mise/downloads" "$HOME/.cache/mise" "$HOME/.cache/uv" "$HOME/.cache/pip" "$HOME/.npm"

USER root
# privileged なしの container では Chromium 系の sandbox を作れず、起動しない。この image の menu だけ外す。
# VM と実機では付けない
RUN set -eu; \
    for f in /usr/share/applications/brave-browser.desktop \
        /home/"${APP_USER}"/.local/share/applications/obsidian.desktop \
        /home/"${APP_USER}"/.local/share/applications/ferdium.desktop; do \
        sed -i -E 's/^(Exec=[^ ]+)/\1 --no-sandbox/' "$f"; \
        grep -q -- '--no-sandbox' "$f"; \
    done

EXPOSE 3389
ENTRYPOINT ["entrypoint"]
CMD ["ubuntu", "ubuntu", "yes"]
# $1 ユーザー名
# $2 パスワード
# $3 sudo グループに追加するか yes or other（APP_USER には、どちらでも build 時に付けた NOPASSWD の sudo がある）
