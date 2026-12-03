#!/bin/sh
set -eu

echo '=== pc1 -> gateways y srv1 ==='
docker exec clab-empresa-pc1 ping -c 3 10.5.1.1
docker exec clab-empresa-pc1 ping -c 3 10.5.0.1
docker exec clab-empresa-pc1 ping -c 3 10.5.2.10
echo '=== HTTP pc1 -> srv1 ==='
docker exec clab-empresa-pc1 curl -fsS -o /dev/null -w 'HTTP %{http_code}\n' http://10.5.2.10/
