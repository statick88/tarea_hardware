# PLAN DE ACCIÓN — Tarea Hacking Hardware
## OpenWRT Image para VoCore2 (NO Lite)

**Diego Medardo Saavedra García** | MSc Ciberseguridad UCM  
**Período**: 22 mayo → 4 junio 2025  
**Entrega**: `TAREA_DNI_NOMBRE_APELLIDO1_APELLIDO2.bin`

---

## 📋 Índice

1. [Resumen Ejecutivo](#1-resumen-ejecutivo)
2. [Especificaciones Técnicas del VoCore2](#2-especificaciones-técnicas-del-vocore2)
3. [Análisis de Hardware/Herramientas](#3-análisis-de-hardwareherramientas)
   - [3.1 Perfil Researcher](#31-perfil-researcher)
   - [3.2 Perfil Hacker](#32-perfil-hacker)
   - [3.3 Perfil Student](#33-perfil-student)
4. [SDD Methodology Aplicada](#4-sdd-methodology-aplicada)
5. [Docker Build Environment](#5-docker-build-environment)
6. [Pipeline Build Completo](#6-pipeline-build-completo)
7. [Estrategia de Verificación](#7-estrategia-de-verificación)
8. [Malla de Seguridad](#8-malla-de-seguridad)
9. [Timeline Día a Día](#9-timeline-día-a-día)
10. [Anexos](#10-anexos)

---

## 1. Resumen Ejecutivo

| Aspecto | Detalle |
|---------|---------|
| **Qué** | Imagen OpenWRT `.bin` para flashear VoCore2 |
| **Target** | `ramips/mt76x8` → Profile: `vocore_vocore2` |
| **CPU** | MIPS 24KEc little-endian (`mipsel_24kc`) |
| **OpenWRT** | 24.10.5 (kernel 6.6.119) |
| **Ponderación** | 4 ejercicios = 10 pts total |
| **Arquitectura build** | Docker x86_64 container on ARM64 (QEMU binfmt) |

### ¿Por qué Docker + QEMU en lugar del PC x86_64?

❌ **Ruta original**: Usar PC x86_64 separado  
✅ **Ruta optimizada**: Docker con `--platform linux/amd64` en tu ARM64

El OpenWRT **Image Builder** es un binario ELF x86_64. Con el `tonistiigi/binfmt` que ya instalamos, Docker ejecuta binarios x86_64 via QEMU. El **Toolchain standalone** (gcc-13.3.0 musl para MIPS) corre igual. El build completo toma ~10-15 min emulado vs 5 min nativo — perfectamente asumible.

> **Ventaja**: No dependes del PC x86_64. Todo desde tu Mac ARM64. El PC queda como respaldo.

---

## 2. Especificaciones Técnicas del VoCore2

### 2.1 Hardware

```
SoC:      MediaTek MT7628AN
CPU:      MIPS 24KEc v5.0 (little-endian) @ 580MHz
ISA:      MIPS32 release 2
FPU:      No (emulación software)
RAM:      128 MB DDR2
Flash:    16 MB NOR (SPI)
WiFi:     802.11n 2T2R (300 Mbps)
Ethernet: 2x 10/100M
```

### 2.2 OpenWRT Configuration

```makefile
Target System:   MediaTek Ralink MIPS (ramips)
Subtarget:       MT76x8 (based on MT7628)
Target Profile:  VoCore VoCore2
Target Device:   DEVICE_vocore_vocore2
Architecture:    mipsel_24kc
Kernel:          linux-6.6.119
Libc:            musl
GCC:             13.3.0
```

### 2.3 Diagrama de Bloques

```
┌─────────────────────────────────────────────────┐
│              MT7628AN SoC                        │
│  ┌──────────┐  ┌──────────┐  ┌──────────────┐   │
│  │ MIPS 24K │  │ WiFi MAC │  │ Ethernet MAC │   │
│  │ @580MHz  │  │ 802.11n  │  │ 2x 10/100   │   │
│  └──────────┘  └──────────┘  └──────────────┘   │
│  ┌──────────┐  ┌──────────┐  ┌──────────────┐   │
│  │ 128MB    │  │ 16MB     │  │ USB 2.0      │   │
│  │ DDR2     │  │ NOR Flash│  │ PCIe 1.1     │   │
│  └──────────┘  └──────────┘  └──────────────┘   │
└─────────────────────────────────────────────────┘
```

---

## 3. Análisis de Hardware/Herramientas

### 3.1 🔬 Perfil Researcher

**Objetivo**: Investigar la mejor estrategia de build, verificación y documentación.

#### Herramientas analizadas

| Herramienta | ¿Sirve para el build? | ¿Sirve para verificar? | Prioridad |
|---|---|---|---|
| **Docker + QEMU (ARM64)** | ✅ **Primario** — build x86_64 emulado | ❌ Indirecto | ⭐⭐⭐ |
| **Raspberry Pi 4** | ⚠️ Build lento desde fuente | ✅ **Test de red** | ⭐⭐ |
| **TP-Link Router** | ❌ | ✅ **Pruebas de red reales** | ⭐⭐⭐ |
| **VPS Ubuntu** | ✅ Respaldo | ❌ | ⭐⭐ |
| **Kali Linux MCP** | ❌ | ✅ **Binwalk + squashfs-tools** | ⭐⭐⭐ |
| **Android Redmi Note 12** | ❌ | ⚠️ Verificación WiFi | ⭐ |

#### Decisión de Arquitectura

Tres enfoques viables para el build:

| Enfoque | Tiempo | Complejidad | Riesgo | Elección |
|---|---|---|---|---|
| **A: Docker + Image Builder** (x86_64 emulado) | ~15 min | Baja | Bajo | ✅ **PRIMARIO** |
| **B: Build nativo ARM64 desde fuente** | ~4-6 hrs | Media | Medio | 🔄 Respaldo |
| **C: VPS x86_64 directo** | ~5 min | Baja | Bajo | 🆘 Último recurso |

**Decisión final**: Enfoque A por ser el más rápido sin depender de hardware externo.

#### Documentación de Referencia

- [OpenWRT VoCore2 Wiki](https://openwrt.org/toh/vocore/vocore2)
- [OpenWRT 24.10 Release Notes](https://openwrt.org/releases/24.10/notes)
- [Image Builder Documentation](https://openwrt.org/docs/guide-user/additional-software/imagebuilder)
- [OpenWRT Build System Essentials](https://openwrt.org/docs/guide-developer/toolchain/buildsystem_essentials)
- [Download: ramips/mt76x8](https://downloads.openwrt.org/releases/24.10.5/targets/ramips/mt76x8/)

---

### 3.2 🐱‍💻 Perfil Hacker

**Objetivo**: Pipeline técnico de explotación/construcción, verificación forense.

#### 🔪 Estrategia de Cross-Compilation

```bash
# Toolchain: openwrt-toolchain-24.10.5-ramips-mt76x8_gcc-13.3.0_musl.Linux-x86_64.tar.zst
# Cross-compiler: mipsel-openwrt-linux-gcc (gcc 13.3.0, musl libc)

# La compilación DEBE ser estática porque OpenWRT no tiene
# las mismas librerías dinámicas que el host
mipsel-openwrt-linux-gcc -static -s -Os -o files/root/ejercicio3 src/ejercicio3.c
```

> Flags: `-static` (libs embebidas), `-s` (strip, binario más pequeño), `-Os` (optimizar tamaño)

#### 🔪 Firmware Forensics (Verificación)

Después del build, verificar con Kali MCP o herramientas nativas:

```bash
# 1. file — confirmar arquitectura
file files/root/ejercicio3
# → ELF 32-bit LSB executable, MIPS, MIPS32 rel2 version 1, statically linked

# 2. strings — confirmar contenido
strings files/root/ejercicio3 | grep "TAREA 3 UCM"

# 3. readelf — analizar headers
mipsel-openwrt-linux-readelf -h files/root/ejercicio3
# → Machine: MIPS R3000 (MIPS architecture)

# 4. Extraer firmware con binwalk (Kali MCP)
binwalk -Me imagen.bin --directory=extract/

# 5. unsquashfs — extraer sistema de archivos
unsquashfs -d rootfs/ imagen.bin  # si es la partición squashfs directa
# O para extraer del binario completo:
binwalk -e imagen.bin
cd _imagen.bin.extracted/
# Buscar la partición squashfs y extraerla
unsquashfs -d rootfs/ [numero]-squashfs 2>/dev/null

# 6. file sobre binario extraído
file rootfs/root/ejercicio3

# 7. strings con grep para verificar IP
grep -r "192.168.250.251" rootfs/etc/config/network
```

#### 🔪 Estrategia de Test con TP-Link + Raspberry Pi

```
                       ┌─────────────┐
                       │  Internet   │
                       │  (WiFi)     │
                       └──────┬──────┘
                              │
                       ┌──────▼──────┐
                       │ Raspberry   │
                       │ Pi 4 (WiFi) │──┐
                       │ (cliente)   │  │
                       └─────────────┘  │ Ethernet
                                        │
                       ┌────────────────▼──┐
                       │   TP-Link Router  │
                       │   (OpenWRT test)  │
                       └──────────────────┘
```

**Si el TP-Link es compatible con OpenWRT**:
1. Build de test con arch x86_64 (no MIPS) para verificar el FILES overlay
2. Flashear el TP-Link con el build configurado
3. Verificar que la IP 192.168.250.251 se asigna correctamente
4. Verificar aircrack-ng funciona: `ssh root@192.168.250.251 'aircrack-ng --help'`

**Si NO es compatible** (solo como switch de red):
1. Conectar RPi al TP-Link por ethernet
2. Configurar IP estática en RPi: 192.168.250.X
3. Verificar conectividad a 192.168.250.251 cuando el VoCore2 virtual exista

#### 🔪 Vector de Ataque al entregable

Lo que el profesor va a hacer para CORREGIR:
1. Tomar el `.bin`
2. `file` → verificar que es imagen squashfs + kernel
3. Extraer con `binwalk` o `unsquashfs`
4. `file root/ejercicio3` → **DEBE ser MIPS 32-bit LSB**
5. `strings root/ejercicio3 | grep "TAREA 3 UCM"` → **DEBE aparecer**
6. `cat etc/config/network | grep 192.168.250.251` → **DEBE aparecer**
7. Buscar ejecutable aircrack-ng en la imagen

---

### 3.3 👨‍🎓 Perfil Student

**Objetivo**: Cronograma de estudio, errores comunes y checklist.

#### 📚 Conceptos a Dominar ANTES de Empezar

| Concepto | Por qué es importante |
|---|---|
| **Arquitectura MIPS** | No es ARM, no es x86 — si compilas para la ISA equivocada, el binario no ejecuta |
| **Endianness (little/big)** | MIPS puede ser little o big. El MT7628 es **little-endian** |
| **Cross-compilation** | Compilas en x86_64, ejecutas en MIPS — toolchain distinto |
| **Static vs Dynamic linking** | OpenWRT es mínimo — linked dinámico necesita librerías que no existen |
| **Image Builder vs Build System** | Image Builder empaqueta (rápido). Build System compila (lento) |
| **UCI config format** | Formato de configuración de OpenWRT — no es bash, no es JSON |
| **SquashFS** | Sistema de archivos comprimido de solo lectura usado en firmware |
| **Overlay files** | Mecanismo para inyectar archivos en la imagen durante el build |

#### ❌ Errores Comunes que Restan Puntos

| Error | Pts perdidos | Síntoma | Solución |
|---|---|---|---|
| Compilar para ARM en vez de MIPS | **Ej1 = 0 pts** + **Ej3 = 0 pts** | `file` dice ARM | Usar `mipsel-openwrt-linux-gcc` |
| Olvidar `-static` | **Ej3 = 0 pts** | Binario no corre en VoCore2 | Siempre compilar con `-static` |
| No incluir aircrack-ng en PACKAGES | **Ej2 = 0 pts** | Buscar aircrack-ng y no existe | `PACKAGES="aircrack-ng"` |
| IP configurada en script init no en UCI | **Ej4 = 2 pts** | IP no persiste tras reboot | Usar `/etc/config/network` |
| Subir formato incorrecto | **Tarea rechazada** | No es `.bin` | Respetar `TAREA_DNI_...bin` |
| Entregar .bin del VoCore2-Lite | **Ej1 = 0 pts** | Profile incorrecto | Usar `vocore_vocore2` (NO lite) |

#### 🧠 Socratic Questions (Autoevaluación)

Antes de escribir código, responde mentalmente:

1. **"¿Qué significa `mipsel_24kc`?"**
   - `mips` = arquitectura MIPS, `el` = **e**ndian **l**ittle (little-endian), `24kc` = núcleo MIPS 24KEc

2. **"¿Qué pasa si compilo sin `-static`?"**
   - El binario tendrá `.interp` apuntando a `/lib/ld-musl-mipsel-sf.so.1` — si esa librería no existe en el VoCore2 (o está en distinta versión), el binario NO ARRANCA

3. **"¿Cómo verificarías que el binario está bien SIN un VoCore2 físico?"**
   - `file` → ELF 32-bit LSB MIPS MIPS32 rel2
   - `readelf -h` → Machine: MIPS R3000
   - `strings` → "TAREA 3 UCM"

4. **"¿Por qué el Image Builder y no compilar desde fuente?"**
   - Image Builder: descargas 28 MB, build en 5-15 min
   - Build desde fuente: descargas 1+ GB, build en 4-6 horas
   - Resultado: **exactamente el mismo**

5. **"¿Qué diferencia hay entre `vocore_vocore2` y `vocore_vocore2-lite`?"**
   - Lite tiene 8MB flash en vez de 16MB, menos GPIOs
   - La tarea dice explícitamente "NO LITE"

---

## 4. SDD Methodology Aplicada

```
┌─────────────────────────────────────────────────────────────┐
│              SDD Workflow para esta tarea                   │
├─────────────────────────────────────────────────────────────┤
│  Fase           Output           ¿Hecho?                    │
├─────────────────────────────────────────────────────────────┤
│  1. EXPLORE     Análisis PDF     ✅ (22 mayo)                │
│                 Requisitos       ─── Estamos aquí           │
│                                                                              │
│  2. PROPOSE     Plan de acción   🔄 (22 mayo - este doc)    │
│                 Timeline                                        │
│                                                                              │
│  3. SPEC        Especificación   📅 (22 mayo)               │
│                 detallada                                        │
│                                                                              │
│  4. DESIGN      Dockerfile       📅 (23 mayo)               │
│                 Estructura files/                              │
│                                                                              │
│  5. TASKS       Tareas           📅 (23 mayo)               │
│                 individuales                                   │
│                                                                              │
│  6. APPLY       Build + Compile  📅 (25-27 mayo)            │
│                                                                              │
│  7. VERIFY      Verificación     📅 (28-31 mayo)            │
│                                                                              │
│  8. ARCHIVE     Entrega          📅 (4 junio)               │
└─────────────────────────────────────────────────────────────┘
```

### 4.1 Fase EXPLORE — Requisitos

| ID | Requisito | Criterio de aceptación | Pts |
|---|---|---|---|
| **R1** | Target correcto | Target=ramips, subtarget=mt76x8, profile=vocore_vocore2 | 3 |
| **R2** | Paquete aircrack-ng | Incluido en la imagen via PACKAGES | 2 |
| **R3** | Ejecutable /root/ejercicio3 | ELF MIPS 32-bit LSB static, imprime "TAREA 3 UCM" | 3 |
| **R4** | IP 192.168.250.251 persistente | Configurado en /etc/config/network via UCI | 2 |

### 4.2 Fase SPEC — Especificación Técnica

```yaml
build:
  version: 24.10.5
  target: ramips/mt76x8
  profile: vocore_vocore2
  packages: [aircrack-ng]
  
files_overlay:
  - source: files/etc/config/network
    dest: /etc/config/network
    mode: "0644"
  - source: files/root/ejercicio3 (compiled MIPS binary)
    dest: /root/ejercicio3
    mode: "0755"

cross_compile:
  source: src/ejercicio3.c
  output: files/root/ejercicio3
  toolchain: openwrt-toolchain-24.10.5-ramips-mt76x8_gcc-13.3.0_musl
  compiler: mipsel-openwrt-linux-gcc
  flags: [-static, -s, -Os]
```

---

## 5. Docker Build Environment

### 5.1 Dockerfile

```dockerfile
FROM ubuntu:22.04

RUN apt-get update && apt-get install -y \
    build-essential \
    curl \
    file \
    gawk \
    gettext \
    git \
    libncurses5-dev \
    libssl-dev \
    libxml-parser-perl \
    libxslt1-dev \
    lz4 \
    python3 \
    unzip \
    wget \
    xsltproc \
    zlib1g-dev \
    zstd \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /workspace

CMD ["/bin/bash"]
```

### 5.2 Build Script (Docker + QEMU)

```bash
#!/bin/bash
# build.sh — Ejecutar en ARM64 con Docker
set -euo pipefail

OPENWRT_VERSION="24.10.5"
TARGET="ramips/mt76x8"
PROFILE="vocore_vocore2"
PACKAGES="aircrack-ng"

WORKDIR="$(pwd)"
BIN_DIR="${WORKDIR}/bin"

# 1. Construir imagen Docker
docker build -t openwrt-builder .

# 2. Ejecutar build dentro del container x86_64
docker run --rm --platform linux/amd64 \
    -v "${WORKDIR}:/workspace" \
    openwrt-builder \
    bash /workspace/scripts/build_inside.sh
```

### 5.3 Build Inside Script

```bash
#!/bin/bash
# scripts/build_inside.sh — Ejecuta DENTRO del container x86_64
set -euo pipefail

OPENWRT_VERSION="24.10.5"
PROFILE="vocore_vocore2"
PACKAGES="aircrack-ng"

cd /workspace

# Descargar Image Builder
echo "📦 Descargando Image Builder..."
wget -q "https://downloads.openwrt.org/releases/${OPENWRT_VERSION}/targets/ramips/mt76x8/openwrt-imagebuilder-${OPENWRT_VERSION}-ramips-mt76x8.Linux-x86_64.tar.zst"
echo "📦 Descargando Toolchain..."
wget -q "https://downloads.openwrt.org/releases/${OPENWRT_VERSION}/targets/ramips/mt76x8/openwrt-toolchain-${OPENWRT_VERSION}-ramips-mt76x8_gcc-13.3.0_musl.Linux-x86_64.tar.zst"

# Extraer
echo "📂 Extrayendo..."
tar --zstd -xf "openwrt-imagebuilder-${OPENWRT_VERSION}-ramips-mt76x8.Linux-x86_64.tar.zst"
tar --zstd -xf "openwrt-toolchain-${OPENWRT_VERSION}-ramips-mt76x8_gcc-13.3.0_musl.Linux-x86_64.tar.zst"

cd "openwrt-imagebuilder-${OPENWRT_VERSION}-ramips-mt76x8.Linux-x86_64"

# Toolchain path
TOOLCHAIN_DIR="/workspace/openwrt-toolchain-${OPENWRT_VERSION}-ramips-mt76x8_gcc-13.3.0_musl.Linux-x86_64/toolchain-mipsel_24kc_gcc-13.3.0_musl/bin"
export PATH="${TOOLCHAIN_DIR}:${PATH}"
export STAGING_DIR="/workspace/openwrt-toolchain-${OPENWRT_VERSION}-ramips-mt76x8_gcc-13.3.0_musl.Linux-x86_64/toolchain-mipsel_24kc_gcc-13.3.0_musl"

# Cross-compilar ejercicio3.c
echo "🔧 Compilando ejercicio3.c para MIPS..."
cp -r /workspace/files .
cp /workspace/src/ejercicio3.c .
mipsel-openwrt-linux-gcc -static -s -Os -o files/root/ejercicio3 ejercicio3.c

# Verificar binario
echo "✅ Binario compilado:"
file files/root/ejercicio3
strings files/root/ejercicio3 | grep "TAREA 3 UCM"

# Build image
echo "🏗️  Construyendo imagen OpenWRT..."
make image PROFILE="${PROFILE}" PACKAGES="${PACKAGES}" FILES="files/"

# Copiar resultado
echo "📋 Resultados:"
ls -la bin/targets/ramips/mt76x8/*vocore2*
cp bin/targets/ramips/mt76x8/*vocore2*.bin /workspace/
```

---

## 6. Pipeline Build Completo

### 6.1 Diagrama de Flujo

```
┌──────────────────────────────────────────────────────────────────┐
│                        PIPELINE COMPLETO                         │
├──────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │               ARM64 HOST (Mac)                          │    │
│  │                                                          │    │
│  │  ┌──────────────────────────────────────────────────┐   │    │
│  │  │  Docker Container (--platform linux/amd64)       │   │    │
│  │  │  ┌─────────────────────────────────────────────┐ │   │    │
│  │  │  │  1. apt install build-essential, wget, zstd │ │   │    │
│  │  │  │  2. wget Image Builder (28 MB)              │ │   │    │
│  │  │  │  3. wget Toolchain (43 MB)                  │ │   │    │
│  │  │  │  4. tar --zstd -xf Image Builder            │ │   │    │
│  │  │  │  5. tar --zstd -xf Toolchain                │ │   │    │
│  │  │  │  6. mipsel-gcc -static files/root/ejercicio3│ │   │    │
│  │  │  │  7. make image + PACKAGES + FILES           │ │   │    │
│  │  │  │  8. Copiar .bin a volumen compartido        │ │   │    │
│  │  │  └─────────────────────────────────────────────┘ │   │    │
│  │  └──────────────────────────────────────────────────┘   │    │
│  │                                                          │    │
│  │  ┌──────────────────────────────────────────────────┐   │    │
│  │  │  Kali MCP (verificación externa)                 │   │    │
│  │  │  ┌─────────────────────────────────────────────┐ │   │    │
│  │  │  │  binwalk -e imagen.bin                      │ │   │    │
│  │  │  │  unsquashfs rootfs/                         │ │   │    │
│  │  │  │  file + strings sobre binario extraído      │ │   │    │
│  │  │  │  grep IP en network config                  │ │   │    │
│  │  │  └─────────────────────────────────────────────┘ │   │    │
│  │  └──────────────────────────────────────────────────┘   │    │
│  │                                                          │    │
│  │  ┌──────────────────────────────────────────────────┐   │    │
│  │  │  TP-Link + RPi (pruebas de red reales)          │   │    │
│  │  │  ┌─────────────────────────────────────────────┐ │   │    │
│  │  │  │  RPi conectado por ethernet al TP-Link      │ │   │    │
│  │  │  │  RPi a internet por WiFi                    │ │   │    │
│  │  │  │  Verificar conectividad red                 │ │   │    │
│  │  │  └─────────────────────────────────────────────┘ │   │    │
│  │  └──────────────────────────────────────────────────┘   │    │
│  └─────────────────────────────────────────────────────────┘    │
│                                                                  │
│  📤 OUTPUT: TAREA_DNI_NOMBRE_APELLIDO1_APELLIDO2.bin            │
│                                                                  │
└──────────────────────────────────────────────────────────────────┘
```

### 6.2 Tiempos Estimados

| Fase | Tiempo | Acumulado |
|---|---|---|
| Docker build (primera vez) | 2 min | 2 min |
| Descarga Image Builder (28 MB) | 1 min | 3 min |
| Descarga Toolchain (43 MB) | 1 min | 4 min |
| Cross-compile ejercicio3.c | 5 seg | 4 min |
| make image (primer build) | ~10 min | 14 min |
| make image (rebuild con cambios) | ~2 min | ~6 min |

---

## 7. Estrategia de Verificación

### 7.1 Verificación Automática (script)

```bash
#!/bin/bash
# scripts/verify.sh
# Ejecutar DESPUÉS del build para verificar el .bin

BIN_FILE="$1"
if [ -z "$BIN_FILE" ]; then
    echo "Uso: $0 <archivo.bin>"
    exit 1
fi

echo "========================================"
echo "🔍 VERIFICACIÓN DE IMAGEN OpenWRT"
echo "========================================"

SCORE=0
MAX=10

# --- Ejercicio 1: Target correcto (3 pts) ---
echo ""
echo "[Ej1] Target correcto (3 pts)"
file "${BIN_FILE}" | grep -qi "squashfs\|u-boot\|data" && echo "  ✅ Formato de imagen válido" && SCORE=$((SCORE+1))
echo "  → El nombre contiene 'ramips' y 'mt76x8': $(echo ${BIN_FILE} | grep -c 'ramips\|mt76x8')"

# --- Extraer ---
mkdir -p verify_tmp
if command -v binwalk &>/dev/null; then
    binwalk -e "${BIN_FILE}" -C verify_tmp/ >/dev/null 2>&1
elif command -v unsquashfs &>/dev/null; then
    unsquashfs -d verify_tmp/rootfs "${BIN_FILE}" >/dev/null 2>&1
fi

# --- Ejercicio 2: aircrack-ng (2 pts) ---
echo ""
echo "[Ej2] aircrack-ng (2 pts)"
find verify_tmp/ -name "aircrack*" 2>/dev/null | grep -q . && \
    echo "  ✅ aircrack-ng encontrado" && SCORE=$((SCORE+2)) || \
    echo "  ⚠️  aircrack-ng no encontrado en extracción directa"

# --- Ejercicio 3: binario C (3 pts) ---
echo ""
echo "[Ej3] /root/ejercicio3 (3 pts)"
BIN_PATH=$(find verify_tmp/ -path "*/root/ejercicio3" 2>/dev/null | head -1)
if [ -n "$BIN_PATH" ]; then
    echo "  ✅ Fichero encontrado en: ${BIN_PATH}"
    file "${BIN_PATH}" | grep -qi "ELF.*MIPS.*LSB" && \
        echo "  ✅ Es ELF MIPS 32-bit LSB" && SCORE=$((SCORE+2)) || \
        echo "  ❌ NO es MIPS — ARQUITECTURA INCORRECTA"
    strings "${BIN_PATH}" | grep -q "TAREA 3 UCM" && \
        echo "  ✅ Contiene 'TAREA 3 UCM'" && SCORE=$((SCORE+1)) || \
        echo "  ❌ No contiene la cadena esperada"
else
    echo "  ❌ /root/ejercicio3 NO ENCONTRADO"
fi

# --- Ejercicio 4: IP (2 pts) ---
echo ""
echo "[Ej4] IP 192.168.250.251 (2 pts)"
NET_PATH=$(find verify_tmp/ -path "*/etc/config/network" 2>/dev/null | head -1)
if [ -n "$NET_PATH" ]; then
    grep -q "192.168.250.251" "${NET_PATH}" && \
        echo "  ✅ IP configurada correctamente" && SCORE=$((SCORE+2)) || \
        echo "  ❌ IP NO encontrada"
else
    echo "  ❌ /etc/config/network NO ENCONTRADO"
fi

# --- Cleanup ---
rm -rf verify_tmp

echo ""
echo "========================================"
echo "📊 SCORE ESTIMADO: ${SCORE}/${MAX}"
echo "========================================"
```

### 7.2 Verificación Manual con Kali MCP

```bash
# Desde el MCP de Kali (si está disponible)
# 1. binwalk para análisis de firmware
binwalk -Me TAREA_*.bin

# 2. Extraer y verificar
unsquashfs -d /tmp/rootfs/ TAREA_*.bin 2>/dev/null
# Si falla, hacer binwalk primero:
cd /tmp/_TAREA_*.bin.extracted/
for f in *.squashfs; do unsquashfs -d rootfs "$f" 2>/dev/null; done

# 3. Verificar binario
cd rootfs
file root/ejercicio3
strings root/ejercicio3 | grep "TAREA 3 UCM"

# 4. Verificar network
cat etc/config/network | grep "192.168.250.251"
```

### 7.3 Test de Red con TP-Link + RPi

```
1. Conectar RPi al TP-Link (Ethernet)
2. RPi conectado a internet (WiFi)
3. En RPi: sudo ip addr add 192.168.250.100/24 dev eth0
4. ssh root@192.168.250.251 (si el VoCore2 está en la red)
```

---

## 8. Malla de Seguridad

### ¿Qué hago si...?

| Escenario | Solución |
|---|---|
| **Docker build muy lento (>30 min)** | Usar el PC x86_64 como plan original |
| **QEMU binfmt deja de funcionar** | `docker run --privileged --rm tonistiigi/binfmt --install all` |
| **Toolchain no se descarga** | Usar el SDK completo (198 MB) que también incluye toolchain |
| **a href="aircrack-ng" no disponible** | Verificar nombre exacto: `aircrack-ng` (no `aircrack-ng` con guión) |
| **make image falla por FILES mal colocados** | `ls -la files/` debe tener `etc/` directamente dentro |
| **Binario no corre en VoCore2** | Olvidé `-static` — recompilar con `-static` |
| **PC x86_64 no disponible** | Build nativo ARM64 desde fuente (~4-6 hrs) |

### Cachés y descargas reutilizables

Los archivos descargados (Image Builder, Toolchain) se cachean en el directorio del proyecto. No es necesario redescargarlos para rebuilds. El `make image` con los mismos argumentos es **reutilizable** y solo regenera lo necesario en ~2 min.

---

## 9. Timeline Día a Día

### Semana 1 — Setup & Primer Build

| Día | Fecha | Actividad | Perfil | Duración |
|---|---|---|---|---|
| **1** | 22 mayo | ✅ Crear estructura proyecto | Student | 30 min |
| | | ✅ Escribir ejercicio3.c | Student | 10 min |
| | | ✅ Preparar network config | Student | 15 min |
| | | ✅ Registrar QEMU binfmt | Researcher | 10 min |
| | | ✅ Guardar plan en Engram | SDD | 10 min |
| **2** | 23 mayo | Crear Dockerfile | Hacker | 30 min |
| | | Crear build.sh | Hacker | 30 min |
| | | Crear verify.sh | Hacker | 20 min |
| | | Test: Docker build + descargas | Researcher | 15 min |
| **3** | 24 mayo | **PRIMER BUILD** | Hacker | 30 min |
| | | Cross-compile ejercicio3.c | Hacker | 5 min |
| | | make image (esperar ~10 min) | Hacker | 15 min |
| **4** | 25 mayo | Verificar con verify.sh | Student | 15 min |
| | | Extraer con binwalk | Hacker | 10 min |
| | | Si falla → corregir | Hacker | 30 min |

### Semana 2 — Iteración

| Día | Fecha | Actividad | Perfil | Duración |
|---|---|---|---|---|
| **5** | 26 mayo | **SEGUNDO BUILD** (ya con todo OK) | Hacker | 15 min |
| **6** | 27 mayo | Verificación completa | Student | 30 min |
| | | Test en TP-Link + RPi | Hacker | 1 hr |
| **7** | 28 mayo | Kali MCP: análisis forense | Hacker | 30 min |
| | | Verificar puntuación estimada | Student | 15 min |
| **8** | 29 mayo | Buffer / correcciones | Hacker | - |

### Semana 3 — Cierre

| Día | Fecha | Actividad | Perfil | Duración |
|---|---|---|---|---|
| **9** | 30 mayo | Revisión checklist | Student | 15 min |
| **10** | 31 mayo | **BUILD FINAL** | Hacker | 15 min |
| **11** | 1 junio | Verificación final completa | Researcher | 30 min |
| **12** | 2 junio | Renombrar + última verificación | Student | 10 min |
| **13** | 3 junio | **📤 ENTREGA** | Student | 5 min |

**Total tiempo estimado**: ~7 horas distribuidas en 13 días

---

## 10. Anexos

### A. Contenido de Archivos

#### `src/ejercicio3.c`
```c
#include <stdio.h>

int main(void) {
    printf("TAREA 3 UCM\n");
    return 0;
}
```

#### `files/etc/config/network`
```
config interface 'loopback'
    option device 'lo'
    option proto 'static'
    option ipaddr '127.0.0.1'
    option netmask '255.0.0.0'

config globals 'globals'
    option ula_prefix 'fdc0:8e2e:1300::/48'

config device
    option name 'br-lan'
    option type 'bridge'
    list ports 'eth0.1'

config interface 'lan'
    option device 'br-lan'
    option proto 'static'
    option ipaddr '192.168.250.251'
    option netmask '255.255.255.0'
    option ip6assign '60'

config switch
    option name 'switch0'
    option reset '1'
    option enable_vlan '1'

config switch_vlan
    option device 'switch0'
    option vlan '1'
    option ports '0 2 6t'
```

### B. Checklist de Entrega

```markdown
## ✅ CHECKLIST DE ENTREGA

### Pre-build
☐ QEMU binfmt registrado (tonistiigi/binfmt)
☐ Dockerfile listo
☐ ejercicio3.c escrito y verificado
☐ network config con IP 192.168.250.251
☐ files/ estructura correcta (etc/config/network, root/ vacío)

### Post-build
☐ file files/root/ejercicio3 → "ELF 32-bit LSB MIPS"
☐ strings → "TAREA 3 UCM"
☐ aircrack-ng en la imagen
☐ IP 192.168.250.251 en network config

### Entrega
☐ Solo el .bin (sin PDF, sin ZIP)
☐ Nombre: TAREA_DNI_NOMBRE_APELLIDO1_APELLIDO2.bin
☐ SHA256 checksum anotado
☐ Fecha límite: 4 junio 2025
```

### C. Comandos Rápidos

```bash
# Setup QEMU binfmt
docker run --privileged --rm tonistiigi/binfmt --install all

# Build Docker image
docker build -t openwrt-builder .

# Full build
docker run --rm --platform linux/amd64 \
    -v "$(pwd):/workspace" \
    openwrt-builder \
    bash /workspace/scripts/build_inside.sh

# Verificación
bash scripts/verify.sh TAREA_*.bin

# Kali MCP verificación
binwalk -Me TAREA_*.bin
```

---

*Documento generado el 22 de mayo de 2025 — Plan de acción para la Tarea Evaluable de Introducción al Hacking Hardware, Máster en Ciberseguridad UCM.*
