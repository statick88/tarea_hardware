#!/bin/bash
# build.sh — Script principal para construir imagen OpenWRT
# Ejecutar en ARM64 (Mac) con Docker
# Uso: bash scripts/build.sh [--no-cache]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
WORKDIR="$(dirname "$SCRIPT_DIR")"

echo "========================================="
echo "  OpenWRT Image Builder para VoCore2"
echo "========================================="
echo ""
echo "Target:   ramips/mt76x8"
echo "Profile:  vocore_vocore2"
echo "OpenWRT:  24.10.5"
echo ""

# Verificar Docker
if ! command -v docker &>/dev/null; then
    echo "❌ Docker no encontrado. Instálalo primero."
    exit 1
fi

# Verificar QEMU binfmt (necesario para --platform linux/amd64 en ARM64)
echo "🔧 Verificando QEMU binfmt..."
docker run --rm --privileged tonistiigi/binfmt --install all 2>/dev/null || true
echo ""

# Construir imagen Docker (si no existe o --no-cache)
BUILD_ARGS=""
if [ "${1:-}" = "--no-cache" ]; then
    BUILD_ARGS="--no-cache"
    echo "🧹 Modo --no-cache: reconstruyendo imagen desde cero"
fi

echo "🏗️  Construyendo imagen Docker..."
docker build --platform linux/amd64 -t openwrt-builder ${BUILD_ARGS} "${WORKDIR}"
echo ""

# Ejecutar build dentro del contenedor x86_64
echo "🚀 Ejecutando build en contenedor x86_64 (QEMU)..."
echo "   Esto puede tomar 10-15 minutos en el primer build."
echo ""

docker run --rm --platform linux/amd64 \
    -v "${WORKDIR}:/workspace" \
    openwrt-builder \
    bash /workspace/scripts/build_inside.sh

echo ""
echo "✅ Build completado."
echo "   Revisa el directorio raíz del proyecto para el archivo .bin"
