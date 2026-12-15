#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_ROOT="$ROOT"
source "$ROOT/utils/common"
source "$ROOT/utils/packages"
source "$ROOT/utils/installs"

ui_step() { :; }
ui_success() { :; }
ui_info() { :; }
ui_error() { :; }

PLATFORM=freebsd

pciconf() {
    cat <<'EOF'
vgapci0@pci0:1:0:0: class=0x030000 rev=0xc7 hdr=0x00
    vendor = 'Advanced Micro Devices, Inc. [AMD/ATI]'
    device = 'Ellesmere [Radeon RX 580]'
EOF
}
freebsd_has_amd_gpu || { printf 'FAIL AMD PCI display controller was not detected\n' >&2; exit 1; }

pciconf() {
    cat <<'EOF'
vgapci0@pci0:0:2:0: class=0x030000 rev=0x00 hdr=0x00
    vendor = 'Intel Corporation'
EOF
}
if freebsd_has_amd_gpu; then
    printf 'FAIL Intel graphics must not trigger AMD packages\n' >&2
    exit 1
fi

pciconf() {
    cat <<'EOF'
hostb0@pci0:0:0:0: class=0x060000 rev=0x00 hdr=0x00
    vendor = 'Advanced Micro Devices, Inc.'
EOF
}
if freebsd_has_amd_gpu; then
    printf 'FAIL AMD chipset devices must not be mistaken for display controllers\n' >&2
    exit 1
fi

MOCK_INSTALLED=""
MOCK_INSTALL_ARGS=""
pkg() {
    case "$1" in
        info)
            case " $MOCK_INSTALLED " in
                *" $3 "*) return 0 ;;
                *) return 1 ;;
            esac
            ;;
        *) return 1 ;;
    esac
}
run_privileged() {
    [[ "$1" == "pkg" && "$2" == "install" ]] || return 1
    MOCK_INSTALL_ARGS="${*:2}"
    for package in "${@:5}"; do
        MOCK_INSTALLED="${MOCK_INSTALLED:+$MOCK_INSTALLED }$package"
    done
}

pciconf() {
    cat <<'EOF'
vgapci0@pci0:1:0:0: class=0x030000 rev=0xc7 hdr=0x00
    vendor = 'Advanced Micro Devices, Inc. [AMD/ATI]'
EOF
}
install_freebsd_gpu_support || { printf 'FAIL AMD graphics package installation\n' >&2; exit 1; }
[[ "$MOCK_INSTALL_ARGS" == "install -U -y xf86-video-amdgpu gpu-firmware-kmod" ]] || {
    printf 'FAIL AMD package transaction was incomplete: %s\n' "$MOCK_INSTALL_ARGS" >&2
    exit 1
}
for package in "${FREEBSD_AMD_PACKAGES[@]}"; do
    case " $MOCK_INSTALLED " in
        *" $package "*) ;;
        *) printf 'FAIL AMD package was not registered: %s\n' "$package" >&2; exit 1 ;;
    esac
done

MOCK_INSTALL_ARGS=""
install_freebsd_gpu_support || { printf 'FAIL idempotent AMD package verification\n' >&2; exit 1; }
[[ -z "$MOCK_INSTALL_ARGS" ]] || { printf 'FAIL installed AMD packages were reinstalled\n' >&2; exit 1; }

pciconf() {
    cat <<'EOF'
vgapci0@pci0:0:2:0: class=0x030000 rev=0x00 hdr=0x00
    vendor = 'Intel Corporation'
EOF
}
MOCK_INSTALL_ARGS=""
install_freebsd_gpu_support || { printf 'FAIL non-AMD graphics skip\n' >&2; exit 1; }
[[ -z "$MOCK_INSTALL_ARGS" ]] || { printf 'FAIL AMD packages were installed on Intel hardware\n' >&2; exit 1; }

printf 'PASS FreeBSD AMD GPU detection, package installation, verification, and non-AMD skip\n'
