#!/bin/bash
# build_inside.sh — Ejecuta DENTRO del contenedor x86_64
set -euo pipefail

OPENWRT_VERSION="24.10.5"
PROFILE="vocore_vocore2"
PACKAGES="aircrack-ng"

cd /workspace

echo "========================================="
echo "  Build Inside Container (x86_64)"
echo "========================================="

# --- 1. Descargar Image Builder ---
IB_FILE="openwrt-imagebuilder-${OPENWRT_VERSION}-ramips-mt76x8.Linux-x86_64.tar.zst"
TC_FILE="openwrt-toolchain-${OPENWRT_VERSION}-ramips-mt76x8_gcc-13.3.0_musl.Linux-x86_64.tar.zst"

if [ ! -f "${IB_FILE}" ]; then
    echo "📦 Descargando Image Builder..."
    wget -q "https://downloads.openwrt.org/releases/${OPENWRT_VERSION}/targets/ramips/mt76x8/${IB_FILE}"
    echo "   ✅ Image Builder descargado"
else
    echo "📦 Image Builder ya existe (usando caché)"
fi

if [ ! -f "${TC_FILE}" ]; then
    echo "📦 Descargando Toolchain..."
    wget -q "https://downloads.openwrt.org/releases/${OPENWRT_VERSION}/targets/ramips/mt76x8/${TC_FILE}"
    echo "   ✅ Toolchain descargada"
else
    echo "📦 Toolchain ya existe (usando caché)"
fi

# --- 2. Extraer ---
echo "📂 Extrayendo Image Builder..."
if [ ! -d "openwrt-imagebuilder-${OPENWRT_VERSION}-ramips-mt76x8.Linux-x86_64" ]; then
    tar --zstd --no-same-permissions -xf "${IB_FILE}"
    echo "   ✅ Image Builder extraído"
else
    echo "   ✅ Image Builder ya extraído"
fi

echo "📂 Extrayendo Toolchain..."
if [ ! -d "openwrt-toolchain-${OPENWRT_VERSION}-ramips-mt76x8_gcc-13.3.0_musl.Linux-x86_64" ]; then
    tar --zstd -xf "${TC_FILE}"
    echo "   ✅ Toolchain extraída"
else
    echo "   ✅ Toolchain ya extraída"
fi

# --- 3. Configurar PATH con toolchain ---
TOOLCHAIN_DIR="/workspace/openwrt-toolchain-${OPENWRT_VERSION}-ramips-mt76x8_gcc-13.3.0_musl.Linux-x86_64/toolchain-mipsel_24kc_gcc-13.3.0_musl/bin"
export PATH="${TOOLCHAIN_DIR}:${PATH}"
export STAGING_DIR="/workspace/openwrt-toolchain-${OPENWRT_VERSION}-ramips-mt76x8_gcc-13.3.0_musl.Linux-x86_64/toolchain-mipsel_24kc_gcc-13.3.0_musl"

echo ""
echo "🔧 Toolchain configurada:"
echo "   PATH: ${TOOLCHAIN_DIR}"
mipsel-openwrt-linux-gcc --version | head -1

# --- 4. Cross-compilar ejercicio3.c ---
echo ""
echo "🔧 Compilando ejercicio3.c para MIPS..."
cd /workspace

# Asegurar directorio files/root existe
mkdir -p files/root

# Compilar con -static -s -Os
mipsel-openwrt-linux-gcc -static -s -Os -o files/root/ejercicio3 src/ejercicio3.c

echo "   ✅ Compilación completada"

# Verificar binario
echo ""
echo "📋 Verificación del binario compilado:"
file files/root/ejercicio3
strings files/root/ejercicio3 | grep "TAREA 3 UCM" && echo "   ✅ Cadena 'TAREA 3 UCM' encontrada" || echo "   ⚠️  Cadena NO encontrada"

# --- 5. Make image ---
echo ""
echo "🏗️  Construyendo imagen OpenWRT..."
echo "   Profile:   ${PROFILE}"
echo "   Packages:  ${PACKAGES}"
echo "   FILES:     files/"
echo ""

cd "openwrt-imagebuilder-${OPENWRT_VERSION}-ramips-mt76x8.Linux-x86_64"

# Copiar files/ al directorio del Image Builder
cp -r /workspace/files .

# Bypasar el check de prerrequisitos que falla por el sistema de archivos case-insensitive y VirtioFS
mkdir -p staging_dir/host
touch staging_dir/host/.prereq-build

make image \
    PROFILE="${PROFILE}" \
    PACKAGES="${PACKAGES}" \
    FILES="files/" \
    FORCE=1

echo ""
echo "✅ make image completado"

# --- 6. Copiar resultado ---
echo ""
echo "📋 Resultados disponibles:"
ls -la bin/targets/ramips/mt76x8/*vocore2* 2>/dev/null || echo "   ⚠️ No se encontraron archivos vocore2"

# Copiar al workspace
cp bin/targets/ramips/mt76x8/*vocore2*.bin /workspace/ 2>/dev/null && \
    echo "   ✅ Archivos .bin copiados al workspace" || \
    echo "   ⚠️ No se pudo copiar"

echo ""
echo "📋 Contenido del workspace:"
ls -la /workspace/*.bin 2>/dev/null || echo "   (sin archivos .bin)"
