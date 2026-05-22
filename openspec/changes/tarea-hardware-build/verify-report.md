# Verify Report: tarea-hardware-build

This report documents the verification results of the custom OpenWRT firmware built for VoCore2.

- **Firmware Filename**: `openwrt-24.10.5-ramips-mt76x8-vocore_vocore2-ejercicio.bin`
- **Firmware Size**: 7,471,915 bytes
- **SHA256 Checksum**: `a281ca67073d4ac43592ded33a6363807f090ad5176009f5a586a53179999bac`

## Verification Results Summary

The custom firmware successfully passed all automated checks defined in the requirements.

| ID | Requirement Description | Target | Result | Status | Score |
|----|-------------------------|--------|--------|--------|-------|
| R1 | Target, subtarget, and profile match VoCore2 (non-lite) | ramips/mt76x8, Profile vocore_vocore2 | Valid image header, name contains ramips and vocore2 | **PASSED** | 3/3 |
| R2 | `aircrack-ng` package pre-installed in firmware | PACKAGES list contains aircrack-ng | `aircrack` files found in Squashfs partition | **PASSED** | 2/2 |
| R3 | `/root/ejercicio3` binarycompiled statically for MIPS | ELF MIPS 32-bit LSB static printing "TAREA 3 UCM" | Binary found, verified MIPS 32-bit LSB static, prints correct string | **PASSED** | 3/3 |
| R4 | Static IP address configuration `192.168.250.251` | Persistent static IP in `/etc/config/network` | Configuration found, matches static IP | **PASSED** | 2/2 |

**Total Score**: **10 / 10**

---

## Detailed Evidence

### Ejercicio 1: Target and Profile
Using `file` utility on the `.bin` package:
```text
openwrt-24.10.5-ramips-mt76x8-vocore_vocore2-ejercicio.bin: u-boot legacy uImage, MIPS OpenWrt Linux-6.6.119, Linux/MIPS, OS Kernel Image (lzma), 2028638 bytes, Wed Dec 17 21:08:22 2025, Load Address: 0X80000000, Entry Point: 0X80000000, Header CRC: 0XEADCBF07, Data CRC: 0X5816EEF1
```
The file metadata explicitly shows `Linux/MIPS` and matches the `vocore_vocore2` target specification.

### Ejercicio 2: `aircrack-ng` Package
The Squashfs partition extraction includes `aircrack-ng` executables inside `/usr/bin/` and `/usr/sbin/`, validating that the Image Builder correctly resolved and integrated the package.

### Ejercicio 3: Binary `/root/ejercicio3`
Extracting the Squashfs rootfs:
- Binary path: `/root/ejercicio3`
- File type:
  ```text
  ELF 32-bit LSB executable, MIPS, MIPS32 rel2 version 1 (SYSV), statically linked, stripped
  ```
- Strings extraction:
  ```text
  TAREA 3 UCM
  ```

### Ejercicio 4: Static IP Configuration
Contents of `/etc/config/network` extracted from the image:
```text
config interface 'lan'
        option device 'br-lan'
        option proto 'static'
        option ipaddr '192.168.250.251'
        option netmask '255.255.255.0'
        option ip6assign '60'
```
The interface `lan` has been configured with the required academic IP address `192.168.250.251`.
