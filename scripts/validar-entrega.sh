#!/bin/sh
# Revisión estática: no imprime contenidos coincidentes ni valores potencialmente secretos.
set -eu

uso() {
  echo "Uso: $0 <Grupo_5_Proyecto.zip>" >&2
  echo "   o: $0 --directorio <Grupo_5_Proyecto/proyecto>" >&2
  exit 2
}

revisar_nombres() {
  lista=$1
  if rg -i -l '(^|/)(\.git|\.secrets|\.aws|\.codex|\.agents)(/|$)|(^|/)clab-[^/]+(/|$)|(^|/)(cliente/wireguard|empresa/borde/wireguard/wg0\.conf)(/|$)|(^|/)(__pycache__|\.pytest_cache|\.mypy_cache|\.ruff_cache)(/|$)|\.(key|p12|pfx|env|swp|tmp)$|(^|/)id_(rsa|ed25519)$|~$' "$lista" >/dev/null 2>&1; then
    echo "ERROR: el paquete contiene nombres de archivo prohibidos:" >&2
    rg -i '(^|/)(\.git|\.secrets|\.aws|\.codex|\.agents)(/|$)|(^|/)clab-[^/]+(/|$)|(^|/)(cliente/wireguard|empresa/borde/wireguard/wg0\.conf)(/|$)|(^|/)(__pycache__|\.pytest_cache|\.mypy_cache|\.ruff_cache)(/|$)|\.(key|p12|pfx|env|swp|tmp)$|(^|/)id_(rsa|ed25519)$|~$' "$lista" >&2
    return 1
  fi
}

revisar_contenido() {
  directorio=$1
  sospechosos=$(mktemp)

  rg -l \
    -e 'PrivateKey[[:space:]]*=[[:space:]]*[A-Za-z0-9+/]{40,}={0,2}' \
    -e 'BEGIN [A-Z ]*PRIVATE KEY' \
    -e 'AWS_SECRET_ACCESS_KEY[[:space:]]*=' \
    -e 'github_pat_[A-Za-z0-9_]+' \
    -e 'ghp_[A-Za-z0-9]{20,}' \
    -e 'sk-[A-Za-z0-9]{20,}' \
    "$directorio" > "$sospechosos" || true

  if [ -s "$sospechosos" ]; then
    echo "ERROR: posibles secretos detectados en estos archivos:" >&2
    sed "s#^$directorio/##" "$sospechosos" >&2
    rm -f "$sospechosos"
    return 1
  fi

  rm -f "$sospechosos"
}

if [ "${1:-}" = "--directorio" ]; then
  [ "$#" -eq 2 ] || uso
  DIRECTORIO=$2
  [ -d "$DIRECTORIO" ] || { echo "No existe el directorio: $DIRECTORIO" >&2; exit 1; }
  LISTA=$(mktemp)
  trap 'rm -f "$LISTA"' EXIT HUP INT TERM
  find "$DIRECTORIO" -mindepth 1 -printf '%P\n' > "$LISTA"
  revisar_nombres "$LISTA"
  revisar_contenido "$DIRECTORIO"
  rm -f "$LISTA"
  trap - EXIT HUP INT TERM
  echo "Validación estática correcta: $DIRECTORIO"
  exit 0
fi

[ "$#" -eq 1 ] || uso
ZIP=$1
[ -f "$ZIP" ] || { echo "No existe el ZIP: $ZIP" >&2; exit 1; }
command -v unzip >/dev/null 2>&1 || { echo "Falta unzip." >&2; exit 1; }
command -v rg >/dev/null 2>&1 || { echo "Falta rg (ripgrep)." >&2; exit 1; }

LISTA=$(mktemp)
TEMP=$(mktemp -d)
trap 'rm -f "$LISTA"; rm -rf "$TEMP"' EXIT HUP INT TERM

unzip -Z1 "$ZIP" > "$LISTA"

if rg '(^/|(^|/)\.\.(/|$))' "$LISTA" >/dev/null 2>&1; then
  echo "ERROR: el ZIP contiene rutas absolutas o recorridos '..'." >&2
  exit 1
fi

revisar_nombres "$LISTA"
unzip -qq "$ZIP" -d "$TEMP"
revisar_contenido "$TEMP"

echo "Validación estática correcta: $ZIP"
