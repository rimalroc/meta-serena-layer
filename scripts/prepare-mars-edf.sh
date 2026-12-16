#!/usr/bin/env bash
set -eo pipefail

if (( $# != 3 )); then
    printf 'Usage: %s <EDF checkout> <initialized BitBake directory> <Mars SDT directory>\n' "$0" >&2
    exit 2
fi
: "${ROSS_SKILLS:?Set ROSS_SKILLS to the pinned Ross skill directory}"
test -z "${XILINX_VIVADO:-}${XILINX_VITIS:-}"
layer=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
export EDF_LAYER_ROOT
EDF_LAYER_ROOT=$(realpath -e -- "$1")
build=$(realpath -e -- "$2")
sdt=$(realpath -e -- "$3")
test -s "$build/conf/local.conf"
test -s "$sdt/system-top.dts"

export MACHINE=amd-cortexa53-common PYTHONDONTWRITEBYTECODE=1
source "$ROSS_SKILLS/esw-yocto-source-setup/scripts/setup_yocto_env.sh" "$EDF_LAYER_ROOT/edf-init-build-env" "$build"
yocto_tmp=$(bitbake-getvar --value TMPDIR)
fstype=$(findmnt -T "$yocto_tmp" -no FSTYPE)
case "$fstype" in
    nfs|nfs4|'') printf 'TMPDIR must be on local storage: %s\n' "$yocto_tmp" >&2; exit 1 ;;
esac
if [[ ! -d "$yocto_tmp" ]]; then
    printf 'Create TMPDIR before running the Mars build: %s\n' "$yocto_tmp" >&2
    exit 1
fi
df -h "$yocto_tmp"

layers=$(bitbake-layers show-layers)
if ! awk -v wanted="$layer" '$2 == wanted { found=1 } END { exit !found }' <<< "$layers"; then
    bitbake-layers add-layer "$layer"
fi
python3 -c 'import yaml'
gen-machine-conf --help >/dev/null
gen-machine-conf parse-sdt --help >/dev/null
bash "$ROSS_SKILLS/esw-gen-machine-conf/scripts/run_gen_machine_conf.sh" \
    "$sdt" --machine-name mars-xu3-st3 --
