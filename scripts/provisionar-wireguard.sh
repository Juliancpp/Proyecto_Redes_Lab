#!/bin/sh
# Genera configuraciones sin imprimir ni reemplazar innecesariamente las llaves privadas.
set -eu
umask 077

IPHONE_PUBLIC_KEY=${1:-}
ENDPOINT=${2:-dismissed-fairly.tun.ply.gg:33901}

if [ -z "$IPHONE_PUBLIC_KEY" ]; then
  echo "Uso: $0 <llave-publica-iphone> [host:puerto]" >&2
  exit 1
fi

case "$IPHONE_PUBLIC_KEY" in
  *[!A-Za-z0-9+/=]*|'')
    echo "La llave publica del iPhone tiene caracteres invalidos." >&2
    exit 1
    ;;
esac

if [ "${#IPHONE_PUBLIC_KEY}" -ne 44 ]; then
  echo "La llave publica del iPhone debe tener 44 caracteres." >&2
  exit 1
fi

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
SECRETS="$ROOT/.secrets/wireguard"
SERVER_DIR="$ROOT/empresa/borde/wireguard"
CLIENT_DIR="$ROOT/cliente/wireguard"
IPHONE_DIR="$ROOT/cliente/iphone"

mkdir -p "$SECRETS" "$SERVER_DIR" "$CLIENT_DIR" "$IPHONE_DIR"
chmod 700 "$SECRETS" "$SERVER_DIR" "$CLIENT_DIR" "$IPHONE_DIR"

crear_par() {
  nombre=$1
  privada="$SECRETS/$nombre.key"
  publica="$SECRETS/$nombre.pub"
  if [ ! -s "$privada" ]; then
    wg genkey > "$privada"
  fi
  wg pubkey < "$privada" > "$publica"
  chmod 600 "$privada" "$publica"
}

crear_par servidor
crear_par cliente_contenedor

SERVER_PRIVATE=$(sed -n '1p' "$SECRETS/servidor.key")
SERVER_PUBLIC=$(sed -n '1p' "$SECRETS/servidor.pub")
CLIENT_PRIVATE=$(sed -n '1p' "$SECRETS/cliente_contenedor.key")
CLIENT_PUBLIC=$(sed -n '1p' "$SECRETS/cliente_contenedor.pub")

SERVER_TMP="$SERVER_DIR/.wg0.conf.tmp"
CLIENT_TMP="$CLIENT_DIR/.wg0.conf.tmp"
IPHONE_TMP="$IPHONE_DIR/.parametros.txt.tmp"
trap 'rm -f "$SERVER_TMP" "$CLIENT_TMP" "$IPHONE_TMP"' EXIT HUP INT TERM

{
  printf '%s\n' '[Interface]'
  printf '%s\n' 'Address = 10.5.100.1/24'
  printf '%s\n' 'ListenPort = 51820'
  printf '%s\n' 'MTU = 1280'
  printf 'PrivateKey = %s\n\n' "$SERVER_PRIVATE"
  printf '%s\n' '[Peer]'
  printf '%s\n' '# iPhone'
  printf 'PublicKey = %s\n' "$IPHONE_PUBLIC_KEY"
  printf '%s\n\n' 'AllowedIPs = 10.5.100.2/32'
  printf '%s\n' '[Peer]'
  printf '%s\n' '# Cliente contenedor'
  printf 'PublicKey = %s\n' "$CLIENT_PUBLIC"
  printf '%s\n' 'AllowedIPs = 10.5.100.3/32'
} > "$SERVER_TMP"

{
  printf '%s\n' '[Interface]'
  printf '%s\n' 'Address = 10.5.100.3/24'
  printf '%s\n' 'MTU = 1280'
  printf 'PrivateKey = %s\n\n' "$CLIENT_PRIVATE"
  printf '%s\n' '[Peer]'
  printf 'PublicKey = %s\n' "$SERVER_PUBLIC"
  printf 'Endpoint = %s\n' "$ENDPOINT"
  printf '%s\n' 'AllowedIPs = 10.5.1.0/24, 10.5.2.0/24, 10.5.100.0/24'
  printf '%s\n' 'PersistentKeepalive = 25'
} > "$CLIENT_TMP"

{
  printf '%s\n' 'Configurar un tunel nuevo en la aplicacion WireGuard del iPhone:'
  printf '%s\n' 'INTERFAZ'
  printf '%s\n' '  La llave privada se genera exclusivamente en el iPhone.'
  printf '%s\n' '  Address: 10.5.100.2/24'
  printf '%s\n' '  MTU: 1280'
  printf '%s\n' 'PEER'
  printf '  PublicKey: %s\n' "$SERVER_PUBLIC"
  printf '  Endpoint: %s\n' "$ENDPOINT"
  printf '%s\n' '  AllowedIPs: 10.5.1.0/24, 10.5.2.0/24, 10.5.100.0/24'
  printf '%s\n' '  PersistentKeepalive: 25'
} > "$IPHONE_TMP"

mv "$SERVER_TMP" "$SERVER_DIR/wg0.conf"
mv "$CLIENT_TMP" "$CLIENT_DIR/wg0.conf"
mv "$IPHONE_TMP" "$IPHONE_DIR/parametros.txt"
chmod 600 "$SERVER_DIR/wg0.conf" "$CLIENT_DIR/wg0.conf" "$IPHONE_DIR/parametros.txt"
trap - EXIT HUP INT TERM

echo "Configuraciones creadas. No se mostraron llaves privadas."
echo "Parametros para el iPhone: cliente/iphone/parametros.txt"
