# Copyright (C) 2026 Miguel Miranda <ing.mtma@gmail.com>
# Released under the MIT license (see COPYING.MIT for the terms)

SUMMARY = "Sandbox RT lab image (minimal stub)"
LICENSE = "MIT"

inherit core-image

# Keep it minimal; add tools as you actually need them.
IMAGE_INSTALL:append = " \
    openssh \
    iproute2 \
    ethtool \
    procps \
    util-linux \
"


# TODO: Add rtla 
IMAGE_INSTALL:append = " \
    rt-tests \
    perf \
    trace-cmd \
    util-linux \
"

# lane
# RT lane: userspace tooling (meta-realtime)
IMAGE_INSTALL:append = " rt-app latencytop"
