# Use the Pseudo revision carried by the OE-Core Scarthgap 1.9.4 update.
# EDF 25.11's older native Pseudo cannot track openat2 calls from EL9 tar.
FILESEXTRAPATHS:prepend:class-native := "${THISDIR}/files:"
SRC_URI:remove:class-native = "file://0001-configure-Prune-PIE-flags.patch file://glibc238.patch"
SRCREV:class-native = "6c0d8c6b81ca7c2ef2b5a9a996605e1a51814442"
PV:class-native = "1.9.4"
