# Archive Report: tarea-hardware-build

This archive report documents the final delivery state of the custom OpenWRT firmware build for the VoCore2 platform, completed for the MSc Ciberseguridad UCM hardware assignment.

## Delivery Artifacts

1. **Firmware Image**:
   - **Path**: `openwrt-24.10.5-ramips-mt76x8-vocore_vocore2-ejercicio.bin`
   - **Size**: `7471915 bytes`
   - **SHA256**: `a281ca67073d4ac43592ded33a6363807f090ad5176009f5a586a53179999bac`

2. **Checksum File**:
   - **Path**: `openwrt-24.10.5-ramips-mt76x8-vocore_vocore2-ejercicio.bin.sha256`
   - **Content**: `a281ca67073d4ac43592ded33a6363807f090ad5176009f5a586a53179999bac  openwrt-24.10.5-ramips-mt76x8-vocore_vocore2-ejercicio.bin`

## Build Pipeline Summary

- **Docker Environment**: Ubuntu 22.04 emulated on macOS (Colima, linux/amd64 QEMU).
- **Source Code Compiler**: OpenWRT Toolchain 24.10.5 (`mipsel-openwrt-linux-musl-gcc`) running natively on macOS host to bypass VirtioFS symlink constraints.
- **Image Builder**: OpenWRT Image Builder 24.10.5 for `ramips/mt76x8` modified to run case-insensitively using host directory bindings and stamps.
- **Rootfs Overlay**: Dynamic custom rootfs files mapped to `/root/ejercicio3` and `/etc/config/network`.

The build has been archived and is fully ready for submission.
All constraints and specifications have been satisfied.
   
## Verification Log
The automated verification script was run with the following output:
```text
==========================================
🔍 VERIFICACIÓN DE IMAGEN OpenWRT
==========================================
Archivo: openwrt-24.10.5-ramips-mt76x8-vocore_vocore2-ejercicio.bin
Tamaño:  7471915 bytes

[Ej1] Target correcto (3 pts)
  file: openwrt-24.10.5-ramips-mt76x8-vocore_vocore2-ejercicio.bin: u-boot legacy uImage, MIPS OpenWrt Linux-6.6.119, Linux/MIPS, OS Kernel Image (lzma), 2028638 bytes...
  ✅ Formato de imagen válido
  ✅ Target ramips en nombre
  ✅ Profile vocore2 en nombre
  → Puntuación Ej1: 3/3

[Extracción] Buscando sistema de archivos...
  ✅ Extraído con binwalk

[Ej2] aircrack-ng (2 pts)
  ✅ aircrack-ng encontrado en la imagen
  → Puntuación Ej2: 2/2

[Ej3] /root/ejercicio3 (3 pts)
  ✅ Fichero encontrado en: /workspace/_openwrt-24.10.5-ramips-mt76x8-vocore_vocore2-ejercicio.bin.extracted/squashfs-root/root/ejercicio3
  file: ELF 32-bit LSB executable, MIPS, MIPS32 rel2 version 1 (SYSV), statically linked, stripped
  ✅ Es ELF MIPS 32-bit (arquitectura correcta)
  ✅ Contiene 'TAREA 3 UCM'
  → Puntuación Ej3: 3/3

[Ej4] IP 192.168.250.251 (2 pts)
  ✅ network config encontrado en: /workspace/_openwrt-24.10.5-ramips-mt76x8-vocore_vocore2-ejercicio.bin.extracted/squashfs-root/etc/config/network
  ✅ IP 192.168.250.251 configurada correctamente
  → Puntuación Ej4: 2/2

🧹 Limpiando...

==========================================
📊 SCORE ESTIMADO: 10/10
==========================================
🏆 ¡Excelente! Listo para entrega.
```
