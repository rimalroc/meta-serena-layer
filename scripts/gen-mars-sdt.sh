#!/usr/bin/env bash
set -euo pipefail

if (( $# != 2 )); then
    printf 'Usage: %s <Mars XSA> <SDT output directory>\n' "$0" >&2
    exit 2
fi

: "${ROSS_SKILLS:?Set ROSS_SKILLS to the pinned Ross skill directory}"
layer=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
xsa=$(realpath -e -- "$1")
output=$(realpath -m -- "$2")
if [[ -e "$output" ]]; then
    printf 'Choose a new SDT output directory: %s\n' "$output" >&2
    exit 2
fi
carrier="$layer/recipes-bsp/device-tree/files/mars-xu3-st3-carrier.dtsi"
exec bash "$ROSS_SKILLS/esw-xsa-to-sdt/scripts/gen_sdt.sh" \
    "$xsa" --custom-dts "$carrier" --outdir "$output"
