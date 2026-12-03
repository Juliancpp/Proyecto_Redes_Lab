#!/bin/sh
# Crea una copia limpia y un ZIP sin modificar el proyecto ni sus evidencias originales.
set -eu
umask 077

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BASE=${1:-"$(dirname -- "$ROOT")"}
PAQUETE="$BASE/Grupo_5_Proyecto"
COPIA="$PAQUETE/proyecto"
ZIP="$BASE/Grupo_5_Proyecto.zip"

if [ -e "$PAQUETE" ] || [ -e "$ZIP" ]; then
  echo "Ya existe $PAQUETE o $ZIP; muévalo o elimínelo conscientemente antes de repetir." >&2
  exit 1
fi

command -v tar >/dev/null 2>&1 || { echo "Falta tar." >&2; exit 1; }
command -v zip >/dev/null 2>&1 || { echo "Falta zip." >&2; exit 1; }
command -v unzip >/dev/null 2>&1 || { echo "Falta unzip." >&2; exit 1; }
command -v rg >/dev/null 2>&1 || { echo "Falta rg (ripgrep)." >&2; exit 1; }

mkdir -p "$COPIA"

# Las evidencias y PCAP no se excluyen: se copian sin alterarlos.
tar -C "$ROOT" \
  --exclude='./.git' \
  --exclude='./.git/**' \
  --exclude='./.agents' \
  --exclude='./.agents/**' \
  --exclude='./.codex' \
  --exclude='./.codex/**' \
  --exclude='./.aws' \
  --exclude='./.aws/**' \
  --exclude='./.secrets' \
  --exclude='./.secrets/**' \
  --exclude='./empresa/borde/wireguard/wg0.conf' \
  --exclude='./cliente/wireguard' \
  --exclude='./cliente/wireguard/**' \
  --exclude='./cliente/iphone/parametros.txt' \
  --exclude='./empresa/clab-*' \
  --exclude='./empresa/clab-*/**' \
  --exclude='./cliente/clab-*' \
  --exclude='./cliente/clab-*/**' \
  --exclude='./Grupo_5_Proyecto' \
  --exclude='./Grupo_5_Proyecto.zip' \
  --exclude='*/__pycache__' \
  --exclude='*/__pycache__/**' \
  --exclude='*/.pytest_cache' \
  --exclude='*/.pytest_cache/**' \
  --exclude='*/.mypy_cache' \
  --exclude='*/.mypy_cache/**' \
  --exclude='*/.ruff_cache' \
  --exclude='*/.ruff_cache/**' \
  --exclude='.env' \
  --exclude='*.env' \
  --exclude='*.key' \
  --exclude='*.p12' \
  --exclude='*.pfx' \
  --exclude='id_rsa' \
  --exclude='id_ed25519' \
  --exclude='*.tmp' \
  --exclude='*.swp' \
  --exclude='*~' \
  -cf - . | tar -C "$COPIA" -xf -

"$COPIA/scripts/validar-entrega.sh" --directorio "$COPIA"

(
  cd "$BASE"
  zip -q -r "$ZIP" Grupo_5_Proyecto
)

"$ROOT/scripts/validar-entrega.sh" "$ZIP"

echo "Copia limpia: $COPIA"
echo "Archivo ZIP:  $ZIP"
