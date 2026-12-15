# Scripts listos para descargar

Esta carpeta reúne los 29 scripts completos, funciones y bloques largos de la guía en archivos `.ps1` listos para descargar, sin tener que copiarlos del PDF. Todos se generan directamente desde [`src/guia-redes-powershell.tex`](../src/guia-redes-powershell.tex) en UTF-8 con BOM y saltos de línea CRLF para que funcionen igual en Windows PowerShell 5.1 y en PowerShell 7.

## Cómo descargar y ejecutar un script

1. **Descarga:** abra el archivo que necesite en GitHub y pulse el botón **Download raw file**, o descargue el paquete `scripts-guia-redes-powershell.zip` desde la sección [Releases](../../../releases).
2. **Revisión y desbloqueo:** lea siempre el archivo antes de ejecutarlo (sobre todo los marcados con *Revisar valores*, donde conviene ajustar la IP, la MAC o el destino señalados con `# <-`). Los archivos bajados desde el navegador llevan una marca de origen en Internet que puede bloquear `RemoteSigned`; quítela tras revisarlos:
   ```powershell
   Unblock-File -Path "$env:USERPROFILE\Downloads\inventario-red.ps1"
   ```
3. **Ejecución:** ejecute el script sin cambiar la política de ejecución permanente (abra una consola de Administrador solo cuando la tabla indique **Admin.**):
   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\inventario-red.ps1
   ```
   Si ya tiene `RemoteSigned` en su usuario, basta `.\inventario-red.ps1`. Para conservar las funciones en la sesión actual (`Get-NombreEquipo`, `Get-Fabricante`, `Get-TipoMac`, `Test-PuertoTcp`), cárguelo con *dot-sourcing*: `. .\probar-puerto-tcp.ps1`.

## Catálogo de scripts

### Información local y descubrimiento

| Script | Sección | Privilegio | Revisar valores | Qué hace |
|---|---|---|---|---|
| [`ficha-interfaz-principal.ps1`](ficha-interfaz-principal.ps1) | 4.1 | Usuario | No | Resumen de la interfaz principal (IP, puerta de enlace, DNS, MAC, velocidad) |
| [`barrido-subred.ps1`](barrido-subred.ps1) | 5.2 | Usuario | No | Barrido asíncrono de la subred y vecinos ARP (incluye equipos silenciosos) |
| [`guardar-vecinos-referencia.ps1`](guardar-vecinos-referencia.ps1) | 5.3 | Usuario | No | Guarda la lista base de vecinos IPv4 en CSV |
| [`comparar-vecinos.ps1`](comparar-vecinos.ps1) | 5.3 | Usuario | No | Compara los vecinos actuales con la lista base (altas y bajas) |

### Identificación de equipos

| Script | Sección | Privilegio | Revisar valores | Qué hace |
|---|---|---|---|---|
| [`nombres-vecinos.ps1`](nombres-vecinos.ps1) | 6.1 | Usuario | No | Define `Get-NombreEquipo` (DNS del router, sistema y NetBIOS) para los vecinos de la interfaz principal |
| [`consultar-mac-api.ps1`](consultar-mac-api.ps1) | 6.3 | Usuario | Sí (`$mac` o arg.) | Consulta el fabricante de una MAC en `macvendors`, filtra MAC aleatorias y distingue 404/429 |
| [`descargar-oui.ps1`](descargar-oui.ps1) | 6.3 | Usuario | No | Descarga la lista oficial de prefijos OUI del IEEE (`oui.csv`) |
| [`fabricantes-vecinos.ps1`](fabricantes-vecinos.ps1) | 6.3 | Usuario | No | Carga `oui.csv`, define `Get-Fabricante` y consulta los vecinos |
| [`clasificar-mac-vecinos.ps1`](clasificar-mac-vecinos.ps1) | 6.4 | Usuario | No | Define `Get-TipoMac` y distingue MAC de fábrica frente a aleatorias |
| [`puertos-caracteristicos.ps1`](puertos-caracteristicos.ps1) | 6.5 | Usuario | Sí (`$equipo` o arg.) | Comprueba en paralelo puertos TCP habituales de un equipo |
| [`cabecera-web-equipo.ps1`](cabecera-web-equipo.ps1) | 6.5 | Usuario | Sí (`$equipo`) | Lee la cabecera `Server` y el título web de un equipo |

### Gestión, control y detección en la red local

| Script | Sección | Privilegio | Revisar valores | Qué hace |
|---|---|---|---|---|
| [`abrir-panel-router.ps1`](abrir-panel-router.ps1) | 7.2 | Usuario | No | Detecta puertos web de la puerta de enlace y abre el panel del router |
| [`bloquear-equipo-lan.ps1`](bloquear-equipo-lan.ps1) | 7.4 | Admin. | Sí (`$equipo`) | Bloquea entrada y salida con esa IP en el Firewall de Windows |
| [`listar-bloqueos-lan.ps1`](listar-bloqueos-lan.ps1) | 7.4 | Usuario | No | Lista las reglas del grupo `Bloqueos LAN` con sus direcciones |
| [`comprobar-arp-router.ps1`](comprobar-arp-router.ps1) | 7.5 | Usuario | No | Muestra la MAC de la puerta de enlace y busca MAC duplicadas en ARP |
| [`comprobar-servidor-dhcp.ps1`](comprobar-servidor-dhcp.ps1) | 7.5 | Usuario | No | Muestra el servidor DHCP, la puerta de enlace y los DNS recibidos |

### Diagnóstico avanzado

| Script | Sección | Privilegio | Revisar valores | Qué hace |
|---|---|---|---|---|
| [`probar-puerto-tcp.ps1`](probar-puerto-tcp.ps1) | 8.2 | Usuario | No | Define `Test-PuertoTcp` con tiempo de espera configurable y ejemplos |
| [`latencia-30-pings.ps1`](latencia-30-pings.ps1) | 8.2 | Usuario | Opcional (`$destino`) | Mide mínimo, media, máximo y pérdida durante 30 pings |
| [`comparar-dns.ps1`](comparar-dns.ps1) | 8.4 | Usuario | No | Compara el tiempo de respuesta de varios servidores DNS |
| [`claves-wifi.ps1`](claves-wifi.ps1) | 8.5 | Usuario | No | Lista las redes Wi-Fi guardadas con su clave y limpia los temporales |
| [`velocidad-actual.ps1`](velocidad-actual.ps1) | 8.6 | Usuario | No | Mide la velocidad de subida y bajada en una muestra de 5 segundos |
| [`wake-on-lan.ps1`](wake-on-lan.ps1) | 8.8 | Usuario | Sí (`$mac`) | Envía un paquete mágico Wake-on-LAN |

### Velocidad y seguridad del Wi-Fi

| Script | Sección | Privilegio | Revisar valores | Qué hace |
|---|---|---|---|---|
| [`senal-wifi-dbm.ps1`](senal-wifi-dbm.ps1) | 9.2 | Usuario | No | Muestra el estado del enlace Wi-Fi y la señal medida en dBm |
| [`canales-wifi.ps1`](canales-wifi.ps1) | 9.2 | Usuario | No | Agrupa puntos de acceso cercanos por banda y canal |
| [`velocidad-internet.ps1`](velocidad-internet.ps1) | 9.3 | Usuario | No | Mide velocidad real de bajada y subida (25 MB) |
| [`prueba-bufferbloat.ps1`](prueba-bufferbloat.ps1) | 9.4 | Usuario | Opcional (`$destino`) | Mide la latencia en reposo y bajo cuatro descargas simultáneas |
| [`auditoria-perfiles-wifi.ps1`](auditoria-perfiles-wifi.ps1) | 9.6 | Usuario | No | Clasifica los perfiles Wi-Fi guardados por nivel de riesgo |
| [`perfiles-abiertos-manual.ps1`](perfiles-abiertos-manual.ps1) | 9.6 | Usuario | No | Pasa a conexión manual todos los perfiles abiertos con autoconexión |

### Inventario completo

| Script | Sección | Privilegio | Revisar valores | Qué hace |
|---|---|---|---|---|
| [`inventario-red.ps1`](inventario-red.ps1) | Apéndice A | Usuario | No | Recoge toda la red local (barrido, nombres, MAC, fabricantes) y exporta a CSV |

## Sincronización y licencia

No edite los archivos `.ps1` de esta carpeta por separado: modifique el bloque en `src/guia-redes-powershell.tex` y regenere los scripts con `make scripts`. Los scripts de esta carpeta se publican bajo licencia MIT (véase [`LICENSE`](../LICENSE)).
