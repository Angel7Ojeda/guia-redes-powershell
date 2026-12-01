# Registro de cambios

Este archivo recoge los cambios relevantes de cada versión publicada de la guía. El formato se basa en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y la numeración sigue el [versionado semántico](https://semver.org/lang/es/), adaptado a un documento:

- **MAYOR**: reorganización profunda o cambio de las versiones de Windows o de PowerShell de referencia.
- **MENOR**: capítulos, secciones o bloques nuevos, o correcciones que cambian el comportamiento de los bloques.
- **PARCHE**: correcciones y aclaraciones.

## [Sin publicar]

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
