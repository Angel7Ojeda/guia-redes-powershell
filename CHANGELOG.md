# Registro de cambios

Este archivo recoge los cambios relevantes de cada versión publicada de la guía. El formato se basa en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y la numeración sigue el [versionado semántico](https://semver.org/lang/es/), adaptado a un documento:

- **MAYOR**: reorganización profunda o cambio de las versiones de Windows o de PowerShell de referencia.
- **MENOR**: capítulos, secciones o bloques nuevos, o correcciones que cambian el comportamiento de los bloques.
- **PARCHE**: correcciones y aclaraciones.

## [Sin publicar]

## [1.2.0] - 2026-12-14

### Añadido

- Carpeta `scripts/` con 29 scripts `.ps1` listos para descargar (UTF-8 con BOM y CRLF) y su índice en `scripts/README.md`, generados directamente desde `src/guia-redes-powershell.tex` con `make scripts` y comprobados en las pruebas de humo (`tests/smoke.sh` y `tests/smoke.ps1`).
- Empaquetado automático de `scripts-guia-redes-powershell.zip` (junto con su suma SHA-256) en el flujo de publicación de versiones.
- Sección 7.5 («Ataques en la red local: cómo funcionan y cómo detectarlos»): explicación a nivel de protocolo de la suplantación ARP, las tramas de desautenticación Wi-Fi, el servidor DHCP fraudulento y el punto de acceso gemelo, junto con dos bloques defensivos para comprobar la MAC de la puerta de enlace, buscar MAC duplicadas en ARP y revisar el servidor DHCP y los DNS recibidos.

### Corregido

- Barrido de subred e `inventario-red.ps1`: dos pasadas en lotes de 64 con liberación explícita (`.Dispose()`) de cada objeto `Ping`, ventana de 1022 direcciones centrada alrededor de la IP local en redes mayores a `/22`, filtrado estricto de vecinos ARP a la subred activa, columna `EstadoARP` (`Reachable`, `Stale`, `Local`) y MAC propia tomada del adaptador.
- Comprobación de puertos TCP (`puertos-caracteristicos.ps1`, `abrir-panel-router.ps1` y `Test-PuertoTcp`): verificación de `$c.Connected` para evitar falsos positivos en `ConnectAsync().Wait()`; escaneo en paralelo en `puertos-caracteristicos.ps1` (espera de 1 s) con soporte para pasar la IP como argumento.
- Consulta de fabricante por API (`consultar-mac-api.ps1`): descarta antes MAC aleatorias o de multidifusión sin llamar a `macvendors`, distingue HTTP 404, 429 y errores de red, y admite la MAC como argumento.
- Resolución de nombres (`Get-NombreEquipo` e `inventario-red.ps1`) y clasificación de MAC (`Get-TipoMac`): `Resolve-DnsName` consulta directamente al DNS de la puerta de enlace (`-Server $gw`) con respaldo de `GetHostEntry` y `nbtstat -A` (compatible en español e inglés); `Get-TipoMac` valida al menos dos dígitos hexadecimales antes de leer el primer octeto; las consultas de vecinos filtran por la interfaz principal e incluyen `Delay` y `Probe`.
- Referencias cruzadas de canales con radar (DFS) y SQM en el capítulo de Wi-Fi: apuntan ahora a la sección 9.8 (ajustes de velocidad del router) en lugar de la 9.7 (seguridad).
- Auditoría de perfiles Wi-Fi: el cifrado `TKIP` se marca ahora como seguridad obsoleta (`ALTO`) incluso cuando acompaña a `WPA2PSK`, en coherencia con la sección 9.7.
- Limpieza de carpetas temporales con `try / finally` (y restauración de ubicación con `Pop-Location`) en los bloques de claves Wi-Fi, auditoría de perfiles y paso a conexión manual, evitando que una interrupción deje archivos XML en `%TEMP%`.
- Selección de la puerta de enlace por métrica total (`RouteMetric + InterfaceMetric`) en los bloques de comprobación de la puerta de enlace, panel del router y comprobación SSH, en coherencia con la sección 4.4.
- Comprobación de interfaz activa antes de calcular la subred en el barrido y en la ficha de la interfaz principal, y `-ErrorAction Ignore` en `Get-Process` al consultar qué programa usa un puerto.
- Aviso de ejecutar solo la línea necesaria en el bloque de ruta estática temporal, comentario aclaratorio en el borrado de reglas del firewall y corrección de erratas menores de texto y resaltado de cmdlets (`New-NetRoute`, `Remove-NetRoute`, `Add-WindowsCapability`).
- Higiene de privacidad: se añade `privado/` a `.gitignore`, se redacta la huella SHA-256 de perfiles Wi-Fi en `docs/verificacion/resultados/privilegios-wifi-admin.json` (pasando el script a HMAC-SHA256 con clave local) y se sustituye el nombre de adaptador virtual en `fase3-estado-inicial.json`.
- Pruebas: reparación de `tests/herramientas/prueba-capitulo-wifi.ps1` (incluyendo prueba para `WPA2PSK + TKIP`), actualización de una nota en `generar_banco.py`, retirada del archivo residual `tests/herramientas/latexmkrc-del-repositorio` y optimización del banco `tests/pruebas-guia-red.ps1` (cierre del árbol de procesos al vencer el tiempo límite, sin repetir el inventario completo en los bloques de invocación de scripts y opción `-Rapido`).

## [1.1.1] - 2026-12-01

Sin cambios en el contenido de la guía respecto a la 1.1.0, cuya publicación se retiró al reorganizar el repositorio.

### Cambiado

- Se retira del repositorio material interno de la verificación; los resultados y los scripts siguen en `docs/verificacion/`.

## [1.1.0] - 2026-12-01

Versión verificada en un equipo real con Windows 11 (compilación 26300, en español), Windows PowerShell 5.1 y PowerShell 7.7. El informe completo está en `docs/auditoria.md`.

### Corregido

- Etiquetas de privilegio: liberar y renovar la concesión DHCP, borrar un perfil Wi-Fi, `powercfg /setacvalueindex` y `/setdcvalueindex`, `netsh wlan set profileparameter` (conexión manual y MAC aleatoria) y listar las reglas de bloqueo funcionan en una consola normal; `Get-NetAdapterPowerManagement` exige una consola de Administrador.
- Señal Wi-Fi en dBm: el bloque usa la línea `Rssi` de `netsh`, con la señal medida por el adaptador; la conversión desde el porcentaje queda como respaldo, porque el controlador no siempre sigue la regla de Microsoft (en las pruebas, 100 % con −67 dBm reales).
- Puntos de acceso por canal: un nombre de red con «GHz» se tomaba como la banda del punto de acceso anterior; además, `netsh` solo muestra la última búsqueda, así que el bloque abre antes la lista de redes de Windows.
- Velocidad de subida: `curl.exe` con una sola conexión la subestimaba (12–50 Mbit/s frente a 191 de speed.cloudflare.com); ahora se mide con `WebClient` y una subida previa de 2 MB.
- Bufferbloat: el servidor rechaza con un 403 las descargas de 100 MB o más, de modo que la prueba no generaba carga; cada descarga es ahora de 99 MB.
- Auditoría de perfiles Wi-Fi: los riesgos ALTO aparecían detrás de los bajos; ahora se ordenan por nivel, el cifrado WEP cuenta como obsoleto y WPA3, OWE y las redes de empresa aparecen como «Correcta».
- Lista de fabricantes del IEEE: el servidor rechazaba casi todas las descargas con el agente de usuario genérico `Mozilla/5.0` (error 418); el bloque usa el agente completo de un navegador. El tamaño de la lista es de unos 4 MB.
- Métrica de interfaz: la línea que restauraba el cálculo automático dejaba la métrica fija en la configuración persistente, que volvía al reiniciar el adaptador; el cambio se hace ahora solo en el almacén activo.
- Mensajes citados tal como aparecen en Windows en español: aviso de pegado de Windows Terminal («Va a pegar texto que contiene varias líneas»), permiso de ubicación de `netsh`, ping con DF y respuesta 401 en 5.1 y 7. La convención de privilegios y la tabla de errores recogen los tres mensajes reales de falta de permisos.

### Añadido

- Bloque «Opciones de energía del adaptador Wi-Fi», separado del de propiedades avanzadas.
- Notas para PowerShell 7: los cmdlets de Dism (`Get-WindowsCapability`, `Add-WindowsCapability`) fallan con «Clase no registrada», y PowerShell 7.7 avisa de que `-NoTypeInformation` está obsoleto.
- Alcance de la comprobación de las etiquetas (cuenta de administrador con una consola sin elevar).
- Repositorio con la estructura del proyecto: compilación con `make`, pruebas de humo en Linux (`tests/smoke.sh`) y en Windows (`tests/smoke.ps1`, con 5.1 y 7), banco de pruebas para un equipo real, flujos de GitHub Actions que compilan, prueban y publican el PDF, y licencia.

### Cambiado

- Los nombres de interfaz de los bloques de perfil de red y de métrica se asignan a una variable con la marca `# <- cambie este valor`.

## [1.0.0]

Primera versión de la guía (noviembre de 2026), con 101 bloques de órdenes, el capítulo de velocidad y seguridad del Wi-Fi y el banco de pruebas autónomo.
