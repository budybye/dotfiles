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

RUN apt-get update -y && \
    apt-get install -y --fix-broken

# 日本語環境を設定
# language-pack-ja* は Ubuntu 専用なので、apt に存在する場合だけ入れる
RUN apt-get install -y \
    manpages-ja \
    tzdata \
    fcitx5-mozc \
    locales && \
    if apt-cache show language-pack-ja >/dev/null 2>&1; then \
        apt-get install -y language-pack-ja language-pack-ja-base; \
    fi

RUN ln -snf /usr/share/zoneinfo/${TZ} /etc/localtime && echo ${TZ} > /etc/timezone && \
    sed -i 's/^# *\(ja_JP.UTF-8 UTF-8\)/\1/' /etc/locale.gen && \
    locale-gen ja_JP.UTF-8 && \
    echo LANGUAGE=${LANGUAGE} >> /etc/default/locale && \
    echo LANG=${LANG} >> /etc/default/locale && \
    echo LC_ALL=${LC_ALL} >> /etc/default/locale

RUN apt-get install -y \
    xfce4 \
    xfce4-clipman-plugin \
    xfce4-cpugraph-plugin \
    xfce4-netload-plugin \
    xfce4-screenshooter \
    xfce4-taskmanager \
    xfce4-terminal \
    xfce4-xkb-plugin

RUN apt-get install -y \
    dbus-x11 \
    xorgxrdp \
    xrdp && \
    apt-get remove -y light-locker xscreensaver

# 必須パッケージをインストール
RUN apt-get install -y \
    zsh \
    make \
    curl \
    sudo \
    wget \
    git \
    gh \
    gzip \
    age \
    gnupg \
    xsel \
    xdotool \
    vim \
    tree \
    jq \
    ncdu \
    pwgen \
    gawk \
    mpd \
    mpc \
    ncmpcpp \
    mkcert \
    ufw \
    byobu \
    openssh-server \
    avahi-daemon

# 開発用パッケージをインストール 言語のビルドに必要なパッケージ
RUN apt-get install -y \
    g++ \
    cmake \
    build-essential \
    libssl-dev \
    pkg-config \
    libfreetype6-dev \
    libfontconfig1-dev \
    libxcb-xfixes0-dev \
    libxkbcommon-dev \
    ca-certificates \
    apt-transport-https \
    command-not-found \
    flatpak && \
    if apt-cache show software-properties-common >/dev/null 2>&1; then \
        apt-get install -y software-properties-common; \
    fi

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
# GitHub の dotfiles repository を Chezmoi source にする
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
# mise rate limit 回避に GITHUB_TOKEN 設定
RUN --mount=type=secret,id=github_token,env=GITHUB_TOKEN \
    export MISE_GITHUB_TOKEN="${GITHUB_TOKEN:-}" MISE_ENV=gui,docker,rdp && \
    cd dotfiles && make init

USER root
# privileged なしの container では Chromium 系の sandbox を作れず、起動しない。この image の menu だけ外す。
# VM と実機では付けない
RUN set -eu; \
    for f in /usr/share/applications/brave-browser.desktop \
        /home/"${APP_USER}"/.local/share/applications/obsidian.desktop \
        /home/"${APP_USER}"/.local/share/applications/ferdium.desktop \
        /home/"${APP_USER}"/.local/share/applications/github-desktop.desktop; do \
        sed -i -E 's/^(Exec=[^ ]+)/\1 --no-sandbox/' "$f"; \
        grep -q -- '--no-sandbox' "$f"; \
    done
# build 後の apt cache を削除
RUN apt-get autoremove -y && \
    apt-get clean && \
    rm -rf /var/cache/apt /var/lib/apt/lists/*

EXPOSE 3389
ENTRYPOINT ["entrypoint"]
CMD ["ubuntu", "ubuntu", "yes"]
# $1 ユーザー名
# $2 パスワード
# $3 sudo グループに追加するか yes or other（APP_USER には、どちらでも build 時に付けた NOPASSWD の sudo がある）
