#!/bin/sh
set -eu

echo '=== Cliente contenedor -> servidor WireGuard e interno ==='
docker exec clab-cliente-cliente ping -c 3 10.5.100.1
docker exec clab-cliente-cliente ping -c 3 10.5.1.10
docker exec clab-cliente-cliente ping -c 3 10.5.2.10
echo '=== HTTP cliente contenedor -> srv1 ==='
docker exec clab-cliente-cliente wget -qO- http://10.5.2.10/ >/dev/null
echo 'HTTP correcto'
echo '=== Cliente contenedor -> iPhone (requiere tunel activo) ==='
docker exec clab-cliente-cliente ping -c 3 10.5.100.2
echo 'En el iPhone, abrir http://10.5.2.10 para probar HTTP.'
echo 'En el iPhone, abrir http://10.5.100.3:8080 para probar cliente a cliente.'
echo 'Los logs de srv1 deben mostrar como origen 10.5.100.2 o 10.5.100.3.'
