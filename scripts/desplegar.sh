#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"

case "${1:-}" in
  fase1)
    if [ -e empresa/borde/wireguard/wg0.conf ]; then
      echo "Ya existe wg0.conf. Para una fase 1 aislada, retiralo antes de desplegar." >&2
      exit 1
    fi
    sudo containerlab deploy --topo empresa/empresa.clab.yml
    ;;
  vpn)
    test -s empresa/borde/wireguard/wg0.conf || { echo "Falta provisionar el servidor WireGuard." >&2; exit 1; }
    test -s cliente/wireguard/wg0.conf || { echo "Falta provisionar el cliente WireGuard." >&2; exit 1; }
    sudo containerlab deploy --topo empresa/empresa.clab.yml --reconfigure
    sudo containerlab deploy --topo cliente/cliente.clab.yml --reconfigure
    ;;
  *)
    echo "Uso: $0 fase1|vpn" >&2
    exit 1
    ;;
esac
