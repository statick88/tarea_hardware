#!/bin/bash
# scripts/verify.sh — Verificación de imagen OpenWRT
# Uso: bash scripts/verify.sh <archivo.bin>
set -euo pipefail

BIN_FILE="${1:-}"
if [ -z "$BIN_FILE" ] || [ ! -f "$BIN_FILE" ]; then
    echo "Uso: $0 <archivo.bin>"
    echo "Ej:  $0 openwrt-*.bin"
    exit 1
fi

echo "=========================================="
echo "🔍 VERIFICACIÓN DE IMAGEN OpenWRT"
echo "=========================================="
echo "Archivo: ${BIN_FILE}"
echo "Tamaño:  $(stat -f%z "$BIN_FILE" 2>/dev/null || stat -c%s "$BIN_FILE" 2>/dev/null) bytes"
echo ""

SCORE=0
MAX=10

# --- Ejercicio 1: Target correcto (3 pts) ---
echo "[Ej1] Target correcto (3 pts)"
FILE_OUTPUT=$(file "${BIN_FILE}")
echo "  file: ${FILE_OUTPUT}"

PTS_EJ1=0
# Verificar que es una imagen de firmware (squashfs, u-boot, data)
if echo "${FILE_OUTPUT}" | grep -qiE "squashfs|u-boot|data|filesystem"; then
    echo "  ✅ Formato de imagen válido"
    PTS_EJ1=$((PTS_EJ1 + 1))
else
    echo "  ⚠️  Formato no reconocido — puede ser válido igualmente"
fi

# Verificar que el nombre contiene ramips y mt76x8
if echo "${BIN_FILE}" | grep -q "ramips"; then
    echo "  ✅ Target ramips en nombre"
    PTS_EJ1=$((PTS_EJ1 + 1))
else
    echo "  ⚠️  No se encontró 'ramips' en el nombre"
fi

if echo "${BIN_FILE}" | grep -q "vocore2"; then
    echo "  ✅ Profile vocore2 en nombre"
    PTS_EJ1=$((PTS_EJ1 + 1))
else
    echo "  ⚠️  No se encontró 'vocore2' en el nombre"
fi

SCORE=$((SCORE + PTS_EJ1))
echo "  → Puntuación Ej1: ${PTS_EJ1}/3"
echo ""

# --- Extraer sistema de archivos ---
echo "[Extracción] Buscando sistema de archivos..."
TMPDIR=$(mktemp -d verify_tmp.XXXXXX)

EXTRACTED=""
if command -v unsquashfs &>/dev/null; then
    # Intentar extracción directa (imagen completa puede ser squashfs)
    if unsquashfs -d "${TMPDIR}/rootfs" "${BIN_FILE}" >/dev/null 2>&1; then
        EXTRACTED="${TMPDIR}/rootfs"
        echo "  ✅ Extraído con unsquashfs directo"
    fi
fi

if [ -z "$EXTRACTED" ] && command -v binwalk &>/dev/null; then
    # binwalk requiere --run-as=root si se ejecuta como root (dentro de Docker, por ejemplo)
    BINWALK_FLAGS=""
    if [ "$(id -u)" -eq 0 ]; then
        BINWALK_FLAGS="--run-as=root"
    fi
    
    if binwalk -e ${BINWALK_FLAGS} "${BIN_FILE}" -C "${TMPDIR}" >/dev/null 2>&1; then
        echo "  ✅ Extraído con binwalk"
        
        # Buscar recursivamente un archivo clave (etc/config/network) para ubicar el rootfs
        FOUND_NET=$(find "${TMPDIR}" -type f -path "*/etc/config/network" | head -n 1)
        if [ -n "$FOUND_NET" ]; then
            EXTRACTED=$(dirname "$(dirname "$(dirname "${FOUND_NET}")")")
        fi
        
        # Si no se encontró así, intentar buscar si binwalk dejó un archivo squashfs sin extraer
        if [ -z "$EXTRACTED" ]; then
            FOUND_SQ=$(find "${TMPDIR}" -type f -name "*.squashfs" | head -n 1)
            if [ -n "$FOUND_SQ" ]; then
                D="${TMPDIR}/rootfs_manual"
                if unsquashfs -d "${D}" "${FOUND_SQ}" >/dev/null 2>&1; then
                    EXTRACTED="${D}"
                fi
            fi
        fi
    fi
fi

if [ -z "$EXTRACTED" ]; then
    echo "  ⚠️  No se pudo extraer automáticamente. Verificación manual requerida."
    echo "  Prueba: binwalk -Me ${BIN_FILE}"
fi
echo ""

# --- Ejercicio 2: aircrack-ng (2 pts) ---
echo "[Ej2] aircrack-ng (2 pts)"
PTS_EJ2=0
if [ -n "$EXTRACTED" ]; then
    if find "${EXTRACTED}" -name "aircrack*" 2>/dev/null | grep -q .; then
        echo "  ✅ aircrack-ng encontrado en la imagen"
        PTS_EJ2=2
    else
        echo "  ⚠️  aircrack-ng no encontrado en extracción directa"
        echo "  (Puede estar en la partición overlay, no en squashfs)"
    fi
else
    echo "  ⚠️  No se pudo verificar (extracción no disponible)"
fi
SCORE=$((SCORE + PTS_EJ2))
echo "  → Puntuación Ej2: ${PTS_EJ2}/2"
echo ""

# --- Ejercicio 3: binario C (3 pts) ---
echo "[Ej3] /root/ejercicio3 (3 pts)"
PTS_EJ3=0
if [ -n "$EXTRACTED" ]; then
    BIN_PATH=$(find "${EXTRACTED}" -path "*/root/ejercicio3" 2>/dev/null | head -1)
    if [ -n "$BIN_PATH" ]; then
        echo "  ✅ Fichero encontrado en: ${BIN_PATH}"
        FILE_BIN=$(file "${BIN_PATH}")
        echo "  file: ${FILE_BIN}"
        if echo "${FILE_BIN}" | grep -qiE "ELF.*MIPS.*LSB|ELF.*32-bit.*MIPS"; then
            echo "  ✅ Es ELF MIPS 32-bit (arquitectura correcta)"
            PTS_EJ3=$((PTS_EJ3 + 2))
        else
            echo "  ❌ NO es MIPS — ARQUITECTURA INCORRECTA"
        fi
        if strings "${BIN_PATH}" | grep -q "TAREA 3 UCM"; then
            echo "  ✅ Contiene 'TAREA 3 UCM'"
            PTS_EJ3=$((PTS_EJ3 + 1))
        else
            echo "  ❌ No contiene la cadena esperada"
        fi
    else
        echo "  ❌ /root/ejercicio3 NO ENCONTRADO"
    fi
else
    echo "  ⚠️  No se pudo verificar (extracción no disponible)"
fi
SCORE=$((SCORE + PTS_EJ3))
echo "  → Puntuación Ej3: ${PTS_EJ3}/3"
echo ""

# --- Ejercicio 4: IP (2 pts) ---
echo "[Ej4] IP 192.168.250.251 (2 pts)"
PTS_EJ4=0
if [ -n "$EXTRACTED" ]; then
    NET_PATH=$(find "${EXTRACTED}" -path "*/etc/config/network" 2>/dev/null | head -1)
    if [ -n "$NET_PATH" ]; then
        echo "  ✅ network config encontrado en: ${NET_PATH}"
        if grep -q "192.168.250.251" "${NET_PATH}"; then
            echo "  ✅ IP 192.168.250.251 configurada correctamente"
            PTS_EJ4=2
        else
            echo "  ❌ IP NO encontrada en network config"
        fi
    else
        echo "  ❌ /etc/config/network NO ENCONTRADO"
    fi
else
    echo "  ⚠️  No se pudo verificar (extracción no disponible)"
fi
SCORE=$((SCORE + PTS_EJ4))
echo "  → Puntuación Ej4: ${PTS_EJ4}/2"
echo ""

# --- Cleanup ---
echo "🧹 Limpiando..."
rm -rf "${TMPDIR}"

echo ""
echo "=========================================="
echo "📊 SCORE ESTIMADO: ${SCORE}/${MAX}"
echo "=========================================="

if [ "${SCORE}" -ge 9 ]; then
    echo "🏆 ¡Excelente! Listo para entrega."
elif [ "${SCORE}" -ge 7 ]; then
    echo "✅ Bueno, pero revisa los puntos perdidos."
else
    echo "⚠️  Revisa los errores antes de entregar."
fi
echo ""
