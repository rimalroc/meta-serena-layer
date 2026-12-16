#!/usr/bin/env bash
set -euo pipefail

if (( $# < 1 || $# > 2 )) || [[ ${2:-} != "" && ${2:-} != --dry-run ]]; then
    printf 'Usage: %s <dtb|boot|modules|linux> [--dry-run]\n' "$0" >&2
    exit 2
fi
: "${ROSS_SKILLS:?Set ROSS_SKILLS to the pinned Ross skill directory}"
: "${BUILDDIR:?Source the EDF build environment first}"
: "${EDF_LAYER_ROOT:?Set EDF_LAYER_ROOT to the pinned EDF checkout}"
test -z "${XILINX_VIVADO:-}${XILINX_VITIS:-}"

case "$1" in
    dtb) machine=mars-xu3-st3; targets=(device-tree) ;;
    boot) machine=mars-xu3-st3; targets=(xilinx-bootbin) ;;
    modules) machine=amd-cortexa53-common; targets=(myaccip-uio-noirq) ;;
    linux) machine=amd-cortexa53-common; targets=(serena-mars-xu3-st3-image) ;;
    *) printf 'Unknown Mars EDF target: %s\n' "$1" >&2; exit 2 ;;
esac
yocto_tmp=$(MACHINE="$machine" bitbake-getvar --value TMPDIR)
test -d "$yocto_tmp"
df -h "$yocto_tmp"
options=()
if [[ ${2:-} == --dry-run ]]; then
    options+=(--dry-run)
else
    # The Ross wrapper uses tmux's server environment. Isolate each build
    # directory so an existing server cannot supply another build's BBPATH.
    export TMUX_TMPDIR="$BUILDDIR/.tmux"
    mkdir -p -m 700 "$TMUX_TMPDIR"
    unset TMUX
    printf 'To attach, export TMUX_TMPDIR=%s first.\n' "$TMUX_TMPDIR"
fi
exec bash "$ROSS_SKILLS/esw-yocto-build/scripts/run_edf_build.sh" \
    -m "$machine" --min-free "${EDF_BUILDDIR_MIN_GIB:-12}" \
    --log "$BUILDDIR/serena-mars-$1${2:-}.log" "${options[@]}" "${targets[@]}"
