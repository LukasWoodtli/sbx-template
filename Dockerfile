# inspired by: https://github.com/easybe/ez-claude/blob/master/Dockerfile
FROM docker/sandbox-templates:claude-code-docker
USER root
ENV DEBIAN_FRONTEND=noninteractive \
    PIP_NO_CACHE_DIR=1 \
    POETRY_VIRTUALENVS_IN_PROJECT=1

# Keep update+install in one layer so a cached index can never go stale.
RUN apt-get update && apt-get install -y --no-install-recommends \
        bat \
        build-essential \
        bzip2 \
        ca-certificates \
        cgdb \
        chrpath \
        clang \
        clang-format \
        clang-tidy \
        clangd \
        cmake \
        cpio \
        curl \
        diffstat \
        doxygen \
        fd-find \
        file \
        gawk \
        gcc \
        git \
        graphviz \
        iputils-ping \
        libavahi-client-dev \
        libavahi-compat-libdnssd-dev \
        libcjson-dev \
        libcmocka-dev \
        libcurl4-openssl-dev \
        libevdev-dev \
        libmbedtls-dev \
        libssl-dev \
        locales \
        lz4 \
        make \
        mc \
        ninja-build \
        openssh-client \
        pipx \
        pkg-config \
        python3 \
        python3-git \
        python3-jinja2 \
        python3-pexpect \
        python3-pip \
        python3-subunit \
        python3-venv \
        ripgrep \
        screen \
        socat \
        software-properties-common \
        texinfo \
        texlive-base \
        texlive-latex-base \
        texlive-latex-extra \
        texlive-latex-recommended \
        tig \
        tmux \
        unzip \
        uuid-dev \
        vim \
        wget \
        zstd && \
        apt-get clean && \
        rm -rf /var/lib/apt/lists/*

RUN add-apt-repository ppa:deadsnakes/ppa -y && \
    apt-get install -y \
    python3.12 python3.12-venv python3.12-dev \
    python3.13 python3.13-venv python3.13-dev \
    python3.14 python3.14-venv python3.14-dev


# BitBake aborts unless en_US.UTF-8 exists (bb.utils.check_system_locale).
RUN sed -i 's/^# *\(en_US.UTF-8 UTF-8\)/\1/' /etc/locale.gen \
    && locale-gen
ENV LANG=en_US.UTF-8

USER agent

RUN pipx install poetry && \
    pipx install uv && \
    pipx install pre-commit && \
    pipx install reuse && \
    pipx install gha-update && \
    pipx install zizmor && \
    pipx ensurepath


COPY claude/CLAUDE.md /home/agent/.claude/CLAUDE.md

RUN ln -s $(which fdfind) ~/.local/bin/fd && \
    ln -s $(which batcat) ~/.local/bin/bat

# `screen` defaults to /run/screen, which agent cannot create (owned by
# root, mode 755). Point SCREENDIR at a directory agent owns instead.
RUN mkdir -p /home/agent/.screen && chmod 700 /home/agent/.screen && \
    echo 'export SCREENDIR="$HOME/.screen"' >> /etc/sandbox-persistent.sh

RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -vy && \
    . "$HOME/.cargo/env" && \
    rustup install 1.75 --profile default && \
    rustup install 1.94 --profile default && \
    rustup install stable --profile default && \
    echo . "$HOME/.cargo/env" >> /etc/sandbox-persistent.sh


RUN claude plugin marketplace add obra/superpowers-marketplace && \
    claude plugin install superpowers@superpowers-marketplace && \
    claude plugin marketplace add AminBlg/SimpleEnglish && \
    claude plugin install simple-english@simple-english && \
    claude plugin marketplace add ayghri/i-have-adhd && \
    claude plugin install i-have-adhd@i-have-adhd


# `sbx run` overwrites ~/.claude/settings.json on every sandbox start, which
# wipes the `enabledPlugins` entry that `claude plugin enable` just wrote (the
# plugin files under ~/.claude/plugins survive, so it comes up installed but
# disabled). Pin the enablement in system-wide managed settings instead - the
# highest-precedence source and one the sandbox runtime does not touch. The
# superpowers plugin's own SessionStart hook then activates the
# using-superpowers skill at the start of every session; simple-english is
# enabled the same way so its skill is loaded and available from the start.
USER root
RUN mkdir -p /etc/claude-code && printf '%s\n' \
    '{' \
    '  "extraKnownMarketplaces": {' \
    '    "superpowers-marketplace": { "source": { "source": "github", "repo": "obra/superpowers-marketplace" } },' \
    '    "simple-english": { "source": { "source": "github", "repo": "AminBlg/SimpleEnglish" } },' \
    '    "i-have-adhd": { "source": { "source": "github", "repo": "ayghri/i-have-adhd" } }' \
    '  },' \
    '  "enabledPlugins": {' \
    '    "superpowers@superpowers-marketplace": true,' \
    '    "simple-english@simple-english": true,' \
    '    "i-have-adhd@i-have-adhd": true' \
    '  }' \
    '}' > /etc/claude-code/managed-settings.json
USER agent
