#!/usr/bin/env bash
set -euo pipefail

if (( $# != 1 )); then
    printf 'Usage: %s <compiled Mars DTB>\n' "$0" >&2
    exit 2
fi
: "${FDTGET:=fdtget}"
dtb=$1
gem=$("$FDTGET" -t s "$dtb" /aliases ethernet0)
phy="$gem/mdio/ethernet-phy@3"
sd=/axi/mmc@ff170000

expect() {
    local type=$1 node=$2 property=$3 value=$4 actual
    actual=$("$FDTGET" -t "$type" "$dtb" "$node" "$property")
    if [[ $actual != "$value" ]]; then
        printf '%s %s expected %s, found %s\n' "$node" "$property" "$value" "$actual" >&2
        return 1
    fi
}

expect s "$gem" status okay
expect s "$gem" phy-mode rgmii-id
expect x "$phy" reg 3
expect x "$gem" phy-handle "$("$FDTGET" -t x "$dtb" "$phy" phandle)"
expect u "$phy" txc-skew-ps 1800
expect u "$phy" rxc-skew-ps 900
for pin in txen txd0 txd1 txd2 txd3 rxdv rxd0 rxd1 rxd2 rxd3; do
    expect u "$phy" "$pin-skew-ps" 420
done
expect u "$sd" xlnx,mio_bank 1
expect u "$sd" max-frequency 26000000
"$FDTGET" "$dtb" "$sd" no-1-8-v >/dev/null
"$FDTGET" "$dtb" "$sd" wp-inverted >/dev/null
printf 'Verified GEM3 PHY and SD1 properties in %s\n' "$dtb"
sha256sum "$dtb"
