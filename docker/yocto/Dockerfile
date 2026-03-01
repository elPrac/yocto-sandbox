# yocto-sandbox Dockerfile
# Deterministic kas install: build kas wheel from pinned git commit, install into isolated venv.

# ---- Global defaults (must still be re-declared per stage to use) ----
ARG UBUNTU_VERSION=22.04

# Pin Python packaging toolchain (determinism + avoid pip 26+ behavior changes)
ARG PIP_VERSION=25.2
ARG SETUPTOOLS_VERSION=75.1.0
ARG WHEEL_VERSION=0.44.0

# Pin kas to an immutable commit SHA (REPLACE with full 40-char SHA you standardize on)
ARG KAS_GIT_SHA=c5191c8

# ---------------- Builder stage: build kas wheel from pinned commit ----------------
FROM ubuntu:${UBUNTU_VERSION} AS kas_wheel_builder

ARG DEBIAN_FRONTEND=noninteractive
ARG PIP_VERSION
ARG SETUPTOOLS_VERSION
ARG WHEEL_VERSION
ARG KAS_GIT_SHA

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates git python3 python3-venv python3-pip build-essential \
  && rm -rf /var/lib/apt/lists/*

ENV PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_NO_CACHE_DIR=1

# Pin pip/setuptools/wheel deterministically (no floating upgrades)
RUN python3 -m pip install --no-cache-dir \
      "pip==${PIP_VERSION}" \
      "setuptools==${SETUPTOOLS_VERSION}" \
      "wheel==${WHEEL_VERSION}"

# Fetch kas at the exact commit and build a wheel
RUN git clone https://github.com/siemens/kas.git /tmp/kas \
 && cd /tmp/kas \
 && git checkout --detach "${KAS_GIT_SHA}" \
 && python3 -m pip wheel --no-deps -w /tmp/wheels .

# ---------------- Final stage: Yocto image with kas installed in a venv ----------------
FROM ubuntu:${UBUNTU_VERSION}

ARG DEBIAN_FRONTEND=noninteractive

ARG USERNAME=yocto
ARG USER_UID=1000
ARG USER_GID=1000

ARG PIP_VERSION
ARG SETUPTOOLS_VERSION
ARG WHEEL_VERSION

RUN apt-get update && apt-get install -y --no-install-recommends \
    bash ca-certificates curl file gawk gcc git iputils-ping locales \
    make patch diffstat unzip texinfo chrpath socat cpio \
    python3 python3-pip python3-pexpect python3-venv python3-setuptools \
    xz-utils debianutils zstd lz4 rsync bc bzip2 wget \
    build-essential libssl-dev \
    bison flex \
    libncurses5-dev libncursesw5-dev \
  && rm -rf /var/lib/apt/lists/*

RUN locale-gen en_US.UTF-8
ENV LANG=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8

ENV PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_NO_CACHE_DIR=1

# Create venv for kas + deps (isolated from system site-packages)
RUN python3 -m venv /opt/kas-venv \
 && /opt/kas-venv/bin/python -m pip install --no-cache-dir \
      "pip==${PIP_VERSION}" \
      "setuptools==${SETUPTOOLS_VERSION}" \
      "wheel==${WHEEL_VERSION}"

# Install kas wheel into venv, and expose kas on PATH
COPY --from=kas_wheel_builder /tmp/wheels /tmp/wheels
RUN /opt/kas-venv/bin/python -m pip install --no-cache-dir /tmp/wheels/kas-*.whl \
 && ln -sf /opt/kas-venv/bin/kas /usr/local/bin/kas \
 && kas --version

# Create user matching host UID/GID to avoid bind-mount permission issues
RUN groupadd -g ${USER_GID} ${USERNAME} \
 && useradd -m -u ${USER_UID} -g ${USER_GID} -s /bin/bash ${USERNAME}

WORKDIR /workdir
USER ${USERNAME}

# Convenience envs for your repo layout
ENV HISTFILE=/workdir/.bash_history
ENV KAS_WORK_DIR=/workdir/sources
ENV DL_DIR=/workdir/downloads
ENV SSTATE_DIR=/workdir/sstate

CMD ["/bin/bash"]
