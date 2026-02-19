FROM ubuntu:22.04

ARG DEBIAN_FRONTEND=noninteractive

# Allow matching host UID/GID to avoid bind-mount permission issues
ARG USERNAME=yocto
ARG USER_UID=1000
ARG USER_GID=1000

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

# Pin kas for reproducibility
RUN python3 -m pip install --no-cache-dir --upgrade pip \
  && python3 -m pip install --no-cache-dir kas==5.1

# Non-root user (configurable UID/GID)
RUN groupadd -g ${USER_GID} ${USERNAME} \
 && useradd -m -u ${USER_UID} -g ${USER_GID} -s /bin/bash ${USERNAME}

WORKDIR /workdir
USER ${USERNAME}

# Defaults (kas/local.conf can override; scripts also set)
ENV HISTFILE=/workdir/.bash_history
ENV KAS_WORK_DIR=/workdir/sources
ENV DL_DIR=/workdir/downloads
ENV SSTATE_DIR=/workdir/sstate

CMD ["/bin/bash"]
