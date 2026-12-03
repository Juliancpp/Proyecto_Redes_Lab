#!/bin/sh
set -eu

echo '=== Vecindad OSPF en borde ==='
docker exec clab-empresa-borde vtysh -c 'show ip ospf neighbor'
echo '=== Rutas de borde ==='
docker exec clab-empresa-borde vtysh -c 'show ip route'
echo '=== Vecindad OSPF en interno ==='
docker exec clab-empresa-interno vtysh -c 'show ip ospf neighbor'
echo '=== Rutas de interno ==='
docker exec clab-empresa-interno vtysh -c 'show ip route'
echo '=== Ruta por defecto de borde mediante eth0 ==='
docker exec clab-empresa-borde ip route show default
echo '=== Direcciones de pc1 y srv1 ==='
docker exec clab-empresa-pc1 ip -4 addr show dev eth1
docker exec clab-empresa-pc1 ip route
docker exec clab-empresa-srv1 ip -4 addr show dev eth1
docker exec clab-empresa-srv1 ip route
