#!/bin/sh
set -eu

MARCA=$(date '+%Y%m%d-%H%M%S')
DESTINO=${1:-evidencias/$MARCA}
mkdir -p "$DESTINO"

date --iso-8601=seconds > "$DESTINO/fecha.txt"
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' > "$DESTINO/contenedores.txt"
docker exec clab-empresa-borde vtysh -c 'show ip ospf neighbor' -c 'show ip route' > "$DESTINO/borde-frr.txt"
docker exec clab-empresa-interno vtysh -c 'show ip ospf neighbor' -c 'show ip route' > "$DESTINO/interno-frr.txt"
docker exec clab-empresa-borde ip -4 addr > "$DESTINO/borde-direcciones.txt"
docker exec clab-empresa-interno ip -4 addr > "$DESTINO/interno-direcciones.txt"

if docker exec clab-empresa-borde ip link show wg0 >/dev/null 2>&1; then
  docker exec clab-empresa-borde wg show wg0 > "$DESTINO/wireguard-servidor.txt"
  docker exec clab-cliente-cliente wg show wg0 > "$DESTINO/wireguard-cliente.txt"
  docker logs --tail 100 clab-empresa-srv1 > "$DESTINO/srv1-http.txt" 2>&1
  docker logs --tail 100 clab-cliente-cliente > "$DESTINO/cliente-http.txt" 2>&1
fi

echo "Evidencias guardadas en $DESTINO"
