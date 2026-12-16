require recipes-extended/images/edf-linux-disk-image.bb

SUMMARY = "Serena EDF 25.11 Linux image for Mars XU3/ST3"

COMPATIBLE_MACHINE = "^amd-cortexa53-common$"
IMAGE_INSTALL:append = " libgpiod libgpiod-tools fpga-manager-script myaccip-uio-noirq"
