#!/bin/sh
set -eu

DURACION=${1:-30}
DESTINO=${2:-evidencias/pcap}

case "$DURACION" in
  *[!0-9]*|'') echo "La duracion debe ser un numero de segundos." >&2; exit 1 ;;
esac

mkdir -p "$DESTINO"
echo "Capturando durante $DURACION segundos. Genere trafico ahora..."
timeout "$DURACION" docker exec clab-empresa-borde tcpdump -i eth0 -nn -U -w - > "$DESTINO/borde-eth0.pcap" 2> "$DESTINO/borde-eth0.log" &
PID_BORDE=$!
timeout "$DURACION" docker exec clab-empresa-interno tcpdump -i eth3 -nn -U -w - > "$DESTINO/interno-eth3.pcap" 2> "$DESTINO/interno-eth3.log" &
PID_INTERNO=$!
wait "$PID_BORDE" || true
wait "$PID_INTERNO" || true
echo "Capturas guardadas en $DESTINO"
