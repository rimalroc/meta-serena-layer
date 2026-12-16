# Building for AMD EDF 25.11 and Vivado 2025.2

This branch (`edf-2025.2`) ports the layer from PetaLinux 2024.2 to AMD EDF 25.11 (Yocto Scarthgap) with a Vivado 2025.2 hardware flow. The original PetaLinux flow stays on the `petalinux-2024.2` tag.

## Prerequisites

- Vivado 2025.2 with Zynq UltraScale+ device support, for the hardware side.
- A Linux build host that meets the Yocto Scarthgap host requirements, with local (non-NFS) storage for `TMPDIR`, `DL_DIR` and `SSTATE_DIR`.
- A clean shell for BitBake: no `XILINX_VIVADO` or `XILINX_VITIS`, and no `settings64.sh` sourced.
- The [Ross AI Assistant](https://github.com/Xilinx/ross-ai-assistant) engineering skills (`esw-xsa-to-sdt`, `esw-gen-machine-conf`, `esw-yocto-source-setup`, `esw-yocto-build`). Set `ROSS_SKILLS` to the directory that contains them.

## 1. Get and modify the hardware project

The hardware is the Enclustra Mars XU3/ST3 reference design with the `myaccip` accelerator added. Use its `serena-myaccip` branch; tag `serena-vivado-2025.2` is the Vivado 2025.2 state this layer was validated against:

```bash
git clone <Mars_XU3_ST3_Reference_Design repository> Mars_XU3_ST3_Reference_Design
git -C Mars_XU3_ST3_Reference_Design checkout serena-vivado-2025.2
```

| Path in the hardware repository | Content |
|---|---|
| `Vivado/MA-XU3-2CG-1E-D10/Mars_XU3_ST3.xpr` | Vivado project |
| `Vivado/MA-XU3-2CG-1E-D10/Mars_XU3_ST3.srcs/sources_1/bd/Mars_XU3/` | Block design with `myaccip_0` (`cern.ch:user:myaccip:2.0`) |
| `Vivado/ip_repo/myaccip_2_0/` | Accelerator IP: AXI-Lite registers plus the ML model RTL in `src/` |
| `Vivado/ip_repo/myaccip_1_0/` | Register-only version of the IP |
| `src/models/`, `src/rtl_more_verilog/` | Source RTL copied into `myaccip_2_0/src/` |
| `src/Mars_XU3_ST3.vhd` | Top level |

To change the accelerator, edit the RTL, copy it into `Vivado/ip_repo/myaccip_2_0/src/`, and re-package the IP in Vivado. The exporter checks that the block design still contains the `myaccip` 2.0 cell. Commit the project changes Vivado makes (`.xpr`, `.bd`, `.xci`) together with the RTL.

## 2. Export the XSA

In a Vivado 2025.2 shell (set `VIVADO` if the launcher is not `vivado`):

```bash
bash scripts/export-mars-xsa.sh <hardware checkout> <new output dir>
```

The script copies the project sources into the new directory, records sha256 sums of its inputs, rebuilds the bitstream and writes `mars-xu3-st3.xsa`. Check the timing report before using the result. If Vivado crashes in `udev_enumerate_scan_devices` inside an AlmaLinux 9 container, run `export LD_PRELOAD="/lib64/libudev.so.1${LD_PRELOAD:+:$LD_PRELOAD}"` in that shell.

## 3. Generate the system device tree

```bash
bash scripts/gen-mars-sdt.sh <xsa> <new sdt dir>
```

`recipes-bsp/device-tree/files/mars-xu3-st3-carrier.dtsi` is passed in as a custom DTS. It carries the carrier-board Ethernet PHY (GEM3) and SD1 settings, taken from the [Enclustra 2024.2_XU3_ST3 BSP](https://github.com/enclustra/meta-enclustra-amd/tree/2024.2_XU3_ST3).

## 4. Fetch the EDF sources

Check out AMD's `amd-edf-rel-v25.11` manifest with `repo` (`Xilinx/yocto-manifests`, `default-edf.xml`), then initialise a build directory:

```bash
source <edf checkout>/edf-init-build-env <build dir>
```

Set `TMPDIR`, `DL_DIR` and `SSTATE_DIR` in `conf/local.conf` to local storage. Only one BitBake session may use a given `TMPDIR` at a time.

## 5. Add the layer and build

```bash
export EDF_LAYER_ROOT=<edf checkout>
bash scripts/prepare-mars-edf.sh "$EDF_LAYER_ROOT" "$BUILDDIR" <sdt dir>
bash scripts/build-mars-edf.sh boot     # firmware: FSBL, PMU, boot.bin
bash scripts/build-mars-edf.sh linux    # kernel, modules and root filesystem
```

Each script accepts `--dry-run` as a second argument. `dtb` and `modules` build those parts alone. Wait for one BitBake session to finish before starting the next.

The image (`serena-mars-xu3-st3-image`) derives from AMD's `edf-linux-disk-image` and adds `libgpiod`, `fpga-manager-script` and the `myaccip-uio-noirq` kernel module. The kernel configuration fragment enables UIO and the Cadence MAC and Micrel PHY drivers.

## 6. Verify and assemble

```bash
FDTGET=<path to fdtget> bash scripts/verify-mars-dtb.sh <compiled dtb>
bash scripts/assemble-mars-wic.sh <rootfs wic> <boot.bin> <native sysroot> <output wic>
```

`verify-mars-dtb.sh` checks the PHY and SD1 properties in the compiled DTB. Run `assemble-mars-wic.sh` inside the sourced EDF shell so the matching `wic` is on `PATH`; it places `boot.bin` in FAT partition 1 and reads it back to verify.

Check that the kernel and modules report the same release (`modinfo -F vermagic <module>`), keep a known-good SD card for rollback, and provision a board-specific MAC address in the board or its U-Boot environment.
