````markdown
# Yocto Sandbox

A deterministic, Dockerized Yocto + kas workspace for Linux kernel experimentation, multi-machine builds, and RT/network research — without contaminating your host.

This repository is intentionally structured to:

- Isolate Yocto tooling inside Docker
- Separate proprietary and third-party layers
- Support multi-machine builds cleanly
- Enable kernel experimentation (PREEMPT_RT, tracing, kselftest)
- Keep artifacts host-visible for deployment/testing

Host requirements:

- `git`
- `docker`
- `qemu-system-x86_64` (only if running QEMU locally)

No Yocto dependencies are required on the host.

---

# Philosophy

This workspace is engineered for serious kernel development:

- Reproducible builds
- Deterministic layer checkouts
- Clean separation of trust boundaries
- Explicit multi-machine scalability
- RT and performance experimentation readiness

It intentionally avoids:

- Host toolchain contamination
- Wrapper-heavy workflows
- Layer sprawl outside controlled paths
- Mixing proprietary and third-party code trees

---

# Repository Layout

```
yocto-sandbox/
├── kas/
│   ├── common.yml
│   └── qemu-x86_64.yml
├── meta-sandbox/            # Proprietary layer (tracked)
├── sources/                 # Third-party layer checkouts (gitignored)
├── downloads/               # Shared source downloads (gitignored)
├── sstate/                  # Shared sstate cache (gitignored)
├── build-qemux86-64/        # Per-machine build directory (gitignored)
├── scripts/
│   ├── yocto-start.sh
│   ├── yocto-build.sh
│   └── yocto-run-qemu.sh
├── docker/
│   └── yocto/Dockerfile
└── .bash_history
```

---

# Directory Policy (Strict)

- `sources/`  
  Third-party layer checkouts only (poky, meta-openembedded, BSPs).

- `meta-sandbox/`  
  Proprietary layer owned by this repository.

- `build-<machine>/`  
  One build directory per machine.

- `downloads/` and `sstate/`  
  Shared across all machines.

No external layer should ever be cloned outside `sources/`.

---

# Quick Start (Interactive – Recommended)

Start a kas-provisioned development shell:

```bash
./scripts/yocto-start.sh kas/qemu-x86_64.yml
```

This will:

- Build the Docker image if missing
- Match container UID/GID to host (avoids permission issues)
- Mount the repo as workspace
- Launch `kas shell`

Inside the container:

```bash
bitbake sandbox-rtlab-image
```

You now have full manual control over the Yocto environment.

---

# Convenience Build (Non-Interactive)

For CI or quick builds:

```bash
./scripts/yocto-build.sh kas/qemu-x86_64.yml sandbox-rtlab-image
```

This runs:

```
kas build <kasfile> -- <target>
```

inside Docker.

---

# Running QEMU (Host-Side)

After building:

```bash
./scripts/yocto-run-qemu.sh kas/qemu-x86_64.yml
```

This boots:

- `bzImage`
- Latest generated `.ext4` rootfs
- Using host QEMU (no privileged container required)

SSH forwarded to:

```
localhost:10022
```

---

# Sanity Checks

After entering `kas shell`:

## Verify third-party checkouts

```bash
ls sources/poky
ls sources/meta-openembedded
```

## Verify build directory

```bash
ls build-qemux86-64/conf
```

## Verify shared caches

```bash
bitbake -e | grep ^DL_DIR=
bitbake -e | grep ^SSTATE_DIR=
```

Expected:

```
DL_DIR="/workdir/downloads"
SSTATE_DIR="/workdir/sstate"
```

## Verify environment

```bash
echo $MACHINE
echo $TOPDIR
```

Expected:

```
qemux86-64
/workdir/build-qemux86-64
```

---

# Multi-Machine Expansion

Adding support for a new machine is explicit and controlled.

## Step 1: Create a new kas file

Example: `kas/rpi4.yml`

```yaml
header:
  version: 20

includes:
  - common.yml

machine: raspberrypi4-64
target: sandbox-rtlab-image
build_dir: /workdir/build-raspberrypi4-64
```

## Step 2: Add mapping in scripts

Update the mapping tables in:

- `scripts/yocto-start.sh`
- `scripts/yocto-build.sh`
- `scripts/yocto-run-qemu.sh`

Example entry:

```bash
["kas/rpi4.yml"]="raspberrypi4-64"
```

## Step 3: Build

```bash
./scripts/yocto-start.sh kas/rpi4.yml
bitbake sandbox-rtlab-image
```

Artifacts will land in:

```
build-raspberrypi4-64/
```

---

# Shared Cache Behavior

All machines share:

```
downloads/
sstate/
```

Benefits:

- Faster incremental builds
- Cross-machine reuse
- Deterministic container behavior

Remove a build directory safely:

```bash
rm -rf build-qemux86-64
```

Full reset:

```bash
rm -rf build-* downloads sstate
```

---

# Adding a BSP Layer

Extend `kas/common.yml`:

```yaml
repos:
  meta-raspberrypi:
    url: https://github.com/agherzan/meta-raspberrypi.git
    refspec: scarthgap
    path: sources/meta-raspberrypi
```

Add layer path to `bblayers`.

Re-enter kas shell and rebuild.

---

# RT and Kernel Development Roadmap

This workspace is designed for:

- PREEMPT_RT experimentation
- Scheduler and IRQ tuning
- Kernel selftests integration
- Tracing (ftrace, trace-cmd, perf)
- Network latency work (TSN, XDP)
- Memory/IOMMU profiling

RT and selftest enablement are intentionally not forced by default.  
They should be layered in deliberately once kernel branch strategy is defined.

---

# Development Workflow Model

Preferred loop:

```
yocto-start.sh
→ kas shell
→ bitbake
→ test
→ modify layer
→ rebuild
```

No wrappers required.

Docker provides:

- Clean build host
- Deterministic environment
- Persistent history
- Host-visible artifacts

---

# Cleanup

Remove build outputs:

```bash
rm -rf build-*
```

Remove caches:

```bash
rm -rf downloads sstate
```

Remove all third-party layers:

```bash
rm -rf sources
```

---

# License

Proprietary layer: internal engineering use.  
Third-party layers retain their respective upstream licenses.

---

If you are reading this, the design goal is simple:

**Reproducible, multi-machine Linux kernel experimentation — without contaminating your host.**
````

