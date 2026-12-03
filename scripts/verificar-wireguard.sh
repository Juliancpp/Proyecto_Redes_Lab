#!/bin/sh
set -eu

echo '=== Servidor WireGuard ==='
docker exec clab-empresa-borde wg show wg0
echo '=== Direccion y ruta VPN en borde ==='
docker exec clab-empresa-borde ip -4 addr show dev wg0
docker exec clab-empresa-borde vtysh -c 'show ip ospf route'
echo '=== Cliente contenedor ==='
docker exec clab-cliente-cliente wg show wg0
docker exec clab-cliente-cliente ip -4 route
