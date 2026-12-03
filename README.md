# Proyecto A — Acceso remoto mediante WireGuard

Proyecto del **Grupo 5** para proporcionar acceso remoto a dos redes empresariales mediante WireGuard, enrutamiento dinámico OSPF y publicación UDP a través de Playit.

La solución conserva las direcciones originales de los clientes VPN. No se aplica NAT entre `wg0` y las redes internas, por lo que `srv1` observa `10.5.100.2` para el iPhone y `10.5.100.3` para el cliente contenedor.

## Arquitectura

```text
Internet / 4G
      |
dismissed-fairly.tun.ply.gg:33901/UDP
      |
Playit -> 127.0.0.1:51820/UDP
      |
 borde (FRR + WireGuard)
 eth0: administración/Internet y UDP publicado
 eth1: 10.5.0.1/30
 wg0:  10.5.100.1/24
      |
      | OSPF área 0 — 10.5.0.0/30
      |
 interno (FRR)
 eth1: 10.5.0.2/30
 eth2: 10.5.1.1/24 ---- pc1  10.5.1.10/24
 eth3: 10.5.2.1/24 ---- srv1 10.5.2.10/24, HTTP/80

Peers WireGuard:
  iPhone:             10.5.100.2/24
  cliente contenedor: 10.5.100.3/24, HTTP/8080
```

`eth1` de borde e interno forma la única adyacencia OSPF. Las LAN son pasivas. Borde anuncia `10.5.100.0/24` cuando `wg0` existe, sin redistribuir la interfaz de administración ni anunciar una ruta predeterminada.

## Dependencias

Entorno validado manualmente:

- Fedora 45 x86_64.
- Docker 29.10.1 activo.
- Containerlab 0.83.0.
- WireGuard Tools.
- Playit 2.1.0, vinculado y activo.
- Wireshark 4.6.10 para analizar las capturas.
- Imágenes locales `frr-wg:10.2.1` y `cliente-wg:1.0`.
- `python3`, `tar`, `zip`, `unzip`, `rg` y utilidades POSIX para preparar y revisar la entrega.

El túnel Playit debe ser UDP, con Proxy Protocol desactivado y destino `127.0.0.1:51820`.

## Direccionamiento

| Segmento o equipo | Dirección |
|---|---|
| Tránsito OSPF | `10.5.0.0/30` |
| borde `eth1` | `10.5.0.1/30` |
| interno `eth1` | `10.5.0.2/30` |
| LAN oficinas | `10.5.1.0/24` |
| interno `eth2` | `10.5.1.1/24` |
| pc1 | `10.5.1.10/24`, gateway `10.5.1.1` |
| LAN servidores | `10.5.2.0/24` |
| interno `eth3` | `10.5.2.1/24` |
| srv1 | `10.5.2.10/24`, gateway `10.5.2.1` |
| Red VPN | `10.5.100.0/24` |
| borde `wg0` | `10.5.100.1/24` |
| iPhone | `10.5.100.2/24` |
| Cliente contenedor | `10.5.100.3/24` |

## Archivos importantes

- `empresa/empresa.clab.yml`: topología empresarial y publicación de WireGuard.
- `empresa/borde/frr.conf`: interfaz de tránsito, OSPF y anuncio condicional de la VPN.
- `empresa/interno/frr.conf`: tránsito y LAN empresariales en OSPF.
- `cliente/cliente.clab.yml`: segundo cliente VPN y servicio HTTP de prueba.
- `empresa/borde/wireguard/plantilla.ejemplo`: plantilla segura del servidor.
- `cliente/wg0.conf`: plantilla segura del cliente contenedor.
- `scripts/provisionar-wireguard.sh`: genera claves y configuraciones reales.
- `scripts/desplegar.sh`: despliega la fase 1 o la solución completa.
- `scripts/verificar-*.sh`, `scripts/probar-*.sh`: comprobaciones manuales.
- `scripts/capturar-pcap.sh`: captura simultánea en borde `eth0` e interno `eth3`.
- `scripts/recopilar-evidencias.sh`: guarda salidas reales sin revelar claves privadas.

## Reproducción desde cero

Todos los comandos se ejecutan desde la raíz del proyecto. No se necesita ninguna ruta absoluta asociada a un usuario.

### 1. Preparar las imágenes

Si las imágenes no existen todavía:

```bash
cd imagen
docker build -t frr-wg:10.2.1 .
docker build -t cliente-wg:1.0 cliente/
cd ..
```

### 2. Validar primero OSPF sin WireGuard

La fase 1 se despliega antes de crear `empresa/borde/wireguard/wg0.conf`:

```bash
./scripts/desplegar.sh fase1
./scripts/verificar-fase1.sh
./scripts/probar-fase1.sh
```

Se debe comprobar una vecindad `FULL`, las rutas OSPF hacia ambas LAN, la ruta predeterminada de borde mediante `eth0`, conectividad ICMP y HTTP 200 de `pc1` a `srv1`.

### 3. Aprovisionar WireGuard

En el iPhone se crea un túnel nuevo para que el propio dispositivo genere su llave privada. Solo se copia su llave pública al host:

```bash
./scripts/provisionar-wireguard.sh 'LLAVE_PUBLICA_DEL_IPHONE' \
  'dismissed-fairly.tun.ply.gg:33901'
```

El script:

1. Usa `umask 077`.
2. Conserva los pares de llaves existentes y solo los genera si faltan.
3. Crea `empresa/borde/wireguard/wg0.conf` para el servidor.
4. Crea `cliente/wireguard/wg0.conf` para el cliente contenedor.
5. Genera `cliente/iphone/parametros.txt` con datos no secretos para configurar el peer del iPhone.
6. No imprime llaves privadas.

Para consultar los parámetros del iPhone:

```bash
sed -n '1,120p' cliente/iphone/parametros.txt
```

La llave privada del iPhone nunca abandona el dispositivo. Las llaves privadas del servidor y del contenedor se guardan en `.secrets/wireguard/`; estas rutas y las configuraciones reales están excluidas de Git y del paquete de entrega.

### 4. Desplegar con WireGuard activo

```bash
./scripts/desplegar.sh vpn
```

No se requiere editar archivos después del aprovisionamiento:

- El modo `vpn` verifica que existan ambas configuraciones generadas.
- La topología de empresa monta el directorio `empresa/borde/wireguard` y ejecuta `wg-up`.
- `wg-up` levanta automáticamente cada archivo `.conf` que aún no tenga interfaz activa.
- La topología del cliente monta su configuración generada y ejecuta `wg-quick up wg0`.
- El endpoint público ya queda escrito por el aprovisionamiento.

Después del despliegue se activa el túnel en el iPhone usando datos móviles.

### 5. Validaciones

```bash
./scripts/verificar-wireguard.sh
./scripts/probar-vpn.sh
docker logs --tail 100 clab-empresa-srv1
docker logs --tail 100 clab-cliente-cliente
```

Desde el iPhone:

```text
http://10.5.2.10
http://10.5.100.3:8080
```

Para capturar durante 60 segundos:

```bash
./scripts/capturar-pcap.sh 60 evidencias/pcap
```

Mientras la captura está activa se genera tráfico ICMP y HTTP. Finalmente:

```bash
./scripts/recopilar-evidencias.sh
```

## Resultados reales confirmados

La validación manual realizada confirmó:

- Cinco contenedores desplegados correctamente.
- Vecindad OSPF `FULL` en ambos routers.
- Rutas dinámicas de las LAN y de `10.5.100.0/24`.
- HTTP 200 entre `pc1` y `srv1`.
- Dos handshakes WireGuard.
- iPhone conectado mediante 4G.
- Comunicación entre ambos clientes VPN.
- ICMP sin pérdida en condiciones normales y HTTP desde ambos clientes.
- WireGuard cifrado en borde `eth0`.
- HTTP e ICMP visibles en claro en interno `eth3`.
- Logs HTTP con los orígenes `10.5.100.2` y `10.5.100.3`.
- Recuperación del túnel tras detener y reiniciar Playit.

## Revisión de `AllowedIPs`

El servidor usa selectores estrictos por peer:

- iPhone: `10.5.100.2/32`.
- Cliente contenedor: `10.5.100.3/32`.

Los clientes envían al túnel `10.5.1.0/24`, `10.5.2.0/24` y `10.5.100.0/24`. Esto cubre las dos LAN y la comunicación entre peers, que son el alcance funcional validado.

La red de tránsito `10.5.0.0/30` **no está incluida** en los `AllowedIPs` de los clientes. Por ello, un cliente VPN no debe considerarse capaz de acceder mediante el túnel a `10.5.0.1` o `10.5.0.2`. No afecta al acceso a oficinas, servidores ni al otro peer. Si la rúbrica exige administrar las direcciones de tránsito desde la VPN, se podría añadir `10.5.0.0/30` únicamente a los `AllowedIPs` del peer servidor en cada cliente. No debe añadirse a los peers del servidor. La configuración funcional validada no se modifica en esta entrega.

## Preparación de la entrega

Después de añadir el informe PDF al proyecto:

```bash
./scripts/empaquetar-entrega.sh
```

Se crearán, junto al directorio actual:

```text
Grupo_5_Proyecto/proyecto/
Grupo_5_Proyecto.zip
```

El empaquetado conserva las evidencias y PCAP existentes sin alterarlos. Excluye claves, configuraciones generadas con secretos, estados `clab-*`, Git, caches y archivos temporales. Antes de producir el ZIP ejecuta la misma revisión estática incluida en `scripts/validar-entrega.sh` sobre la copia; después valida también el ZIP terminado.

Para repetir manualmente la inspección:

```bash
./scripts/validar-entrega.sh ../Grupo_5_Proyecto.zip
```

La validación es conservadora, informa únicamente los nombres de archivos sospechosos y nunca muestra el valor de un posible secreto.
