#!/usr/bin/env bash
set -euo pipefail

if (( $# != 2 )); then
    printf 'Usage: %s <Mars XU3/ST3 Vivado project checkout> <new build directory>\n' "$0" >&2
    exit 2
fi
: "${VIVADO:=vivado}"
source_dir=$(realpath -e -- "$1")
out=$(realpath -m -- "$2")
scripts=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
project=Vivado/MA-XU3-2CG-1E-D10/Mars_XU3_ST3
bd="$project.srcs/sources_1/bd/Mars_XU3/Mars_XU3.bd"
sources=("$project.xpr" "$project.srcs" Vivado/ip_repo/myaccip_1_0
         Vivado/ip_repo/myaccip_2_0 src/Mars_XU3_ST3.vhd src/Mars_XU3_ST3.tcl
         src/Mars_XU3_timing.tcl scripts/settings.tcl)

test ! -e "$out"
test -s "$source_dir/$bd"
grep -q 'cern.ch:user:myaccip:2.0' "$source_dir/$bd"
for item in "${sources[@]}"; do test -e "$source_dir/$item"; done

mkdir -p "$out/reference"
tar -C "$source_dir" -cf - "${sources[@]}" | tar -xf - -C "$out/reference"
(
    cd "$out/reference"
    find "${sources[@]}" -type f -print0 | sort -z | xargs -0 sha256sum
) > "$out/source.sha256"

cd "$out"
"$VIVADO" -mode batch -source "$scripts/export-mars-xsa.tcl" \
    -tclargs "$out/reference/$project.xpr" "$out/mars-xu3-st3.xsa"
test -s "$out/mars-xu3-st3.xsa"
sha256sum "$out/mars-xu3-st3.xsa"
