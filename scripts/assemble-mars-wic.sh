#!/usr/bin/env bash
set -euo pipefail

if (( $# != 4 )); then
    printf 'Usage: %s <common rootfs.wic> <Mars boot.bin> <image native sysroot> <output.wic>\n' "$0" >&2
    exit 2
fi
rootfs=$(realpath -e -- "$1")
bootbin=$(realpath -e -- "$2")
sysroot=$(realpath -e -- "$3")
output=$(realpath -m -- "$4")
for path in "$rootfs" "$bootbin" "$sysroot" "$output"; do
    [[ $path =~ ^[[:alnum:]_./+-]+$ ]] || {
        printf 'Use WIC paths without spaces or shell metacharacters: %s\n' "$path" >&2
        exit 2
    }
done
test -s "$rootfs"
test -s "$bootbin"
test ! -e "$output" && test ! -L "$output"
# EDF adds Poky's wic Python entry point to PATH. The native sysroot
# supplies the partition and filesystem utilities it invokes.
wic=$(command -v wic) || {
    printf 'Source the EDF build environment to put wic on PATH.\n' >&2
    exit 1
}

layout=$("$wic" ls "$rootfs" --native-sysroot "$sysroot")
printf '%s\n' "$layout"
awk '
    $1 == 1 && $0 ~ /fat/ { esp=1 }
    $1 == 2 && $0 ~ /ext4/ { boot=1 }
    $1 == 3 && $0 ~ /ext4/ { root=1 }
    END { exit !(esp && boot && root) }
' <<< "$layout"
boot_files=$("$wic" ls "$rootfs:2/" --native-sysroot "$sysroot")
printf '%s\n' "$boot_files"
awk '
    $NF == "Image" { kernel=1 }
    $NF == "boot.scr" { script=1 }
    END { exit !(kernel && script) }
' <<< "$boot_files"

draft=$(mktemp --suffix=.wic "${output}.XXXXXX")
check=$(mktemp -d "${output}.verify.XXXXXX")
trap 'rm -f -- "$draft" "$check/boot.bin"; rmdir -- "$check"' EXIT
cp --reflink=auto --sparse=always -- "$rootfs" "$draft"
cp -- "$bootbin" "$check/boot.bin"
"$wic" cp "$check/boot.bin" "$draft:1/" --native-sysroot "$sysroot"
"$wic" ls "$draft:1/" --native-sysroot "$sysroot"
rm -- "$check/boot.bin"
"$wic" cp "$draft:1/boot.bin" "$check/" --native-sysroot "$sysroot"
cmp -- "$bootbin" "$check/boot.bin"
mv -- "$draft" "$output"
sha256sum "$bootbin" "$output"
