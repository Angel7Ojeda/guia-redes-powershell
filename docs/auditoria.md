# Informe de verificación (versión 1.1.0)

Verificación de la guía (`src/guia-redes-powershell.tex`) en un equipo real. Todas las cifras proceden de ejecuciones hechas en este equipo durante la verificación; las evidencias están en [`verificacion/resultados/`](verificacion/resultados/), los scripts que las produjeron en [`verificacion/scripts/`](verificacion/scripts/) y el detalle de cada paso en el historial de git.

## Resumen

| | |
|---|---|
| Equipo | Windows 11 Home Single Language, compilación 26300, en español (es-ES), adaptador Wi-Fi 802.11ac conectado (5 GHz) |
| Intérpretes | Windows PowerShell 5.1.26100 y PowerShell 7.7.0 (instalado durante la verificación, paquete MSIX) |
| Cuenta | Administrador de Windows; las pruebas «sin elevar» usan una consola normal (token filtrado por UAC) |
| Fecha | 1 de diciembre de 2026 |
| Versión de la guía | 1.0.0 (noviembre de 2026) → **1.1.0** (diciembre de 2026), con las correcciones de este informe |
| Bloques | 102 bloques PowerShell (101 en la versión recibida; el de propiedades del adaptador se dividió en dos) |
| Banco final | Fase de usuario: 149 OK, 17 denegados esperados, 16 omitidos justificados, **0 fallos** (5.1 y 7). Fase de administrador: **22/22 OK en 5.1 y 18/18 en 7** |
| Etiquetas | 7 etiquetas de privilegio corregidas; tras la corrección, todas coinciden con lo comprobado |
| PDF | 58 páginas, sin errores, sin cajas desbordadas ni referencias sin resolver, todas las fuentes incrustadas; 751/751 líneas de código idénticas al extraerlas del PDF |

## Método

1. **Fase 0.** Repositorio git local (con el git de WSL), inventario de herramientas, compilación con `latexmk` en WSL (TeX Live 2025) e instalación, con permiso, de PowerShell 7 y PSScriptAnalyzer.
2. **Fase 1.** Banco de pruebas `tests/pruebas-guia-red.ps1` en una consola normal y en una elevada, en 5.1 y en 7. Análisis estático: parser de 5.1 y de 7, PSScriptAnalyzer (reglas de compatibilidad 5.1/7, comprobadas antes con código incompatible a propósito) y `validar.py`.
3. **Fase 2.** Capítulo Wi-Fi con la salida real de `netsh` en español: lógica de cada bloque frente a un análisis independiente, RSSI real de cada punto de acceso leído con la API nativa de Wi-Fi, velocidad frente a speed.cloudflare.com y etiquetas de privilegio sobre un perfil ficticio `PRUEBA GUIA`.
4. **Fase 3.** Bloques que cambian la configuración, con permiso para cada acción: estado guardado, cambio, verificación, restauración y comparación por huellas (hash) sin escribir IP en ningún archivo.
5. **Fase 4.** PDF compilado, texto extraído con `pdftotext -layout`, bloques reconstruidos desde el PDF y banco generado y ejecutado a partir de ellos.
6. **Fase 5.** Cada mensaje citado provocado de forma inocua en 5.1 y en 7, o buscado en los recursos de Windows en español cuando no podía provocarse.
7. **Fase 6.** Correcciones en el `.tex`, nuevas versiones de los bloques probadas antes de darlas por buenas, banco regenerado y ejecutado completo, compilación final y revisión visual de las páginas modificadas en PNG.

**Privacidad.** Los resultados solo contienen estados, recuentos y comprobaciones booleanas. Antes de cada commit se comprobó que ningún JSON contiene el usuario, el nombre del equipo, IP o MAC locales, el SSID ni nombres de perfiles. Las capturas de pantalla usadas en la comparación de velocidad muestran la IP pública y no se incluyen en el repositorio.

Durante la verificación, los estados de la red se compararon mediante huellas (hash) de la IP, la puerta de enlace y los DNS. Una auditoría previa a la publicación detectó que un hash simple de una dirección IPv4 se puede revertir por fuerza bruta, así que esos valores se sustituyeron por `redactado` en todo el historial del repositorio; el resultado de cada comparación consta en los campos booleanos (`Restaurado`, `TodoIgual`…). Los scripts calculan ahora las huellas con HMAC-SHA256 y una clave aleatoria que solo existe en el equipo donde se ejecutan. La auditoría de todo el historial (164 versiones de archivos en 23 commits) no encontró el nombre del equipo, rutas con el usuario, direcciones IP o MAC, el SSID, los nombres de los perfiles Wi-Fi ni el correo.

## Resultado por bloque

Leyenda: **U** = consola normal, **A** = consola de Administrador; *denegado* = falló por permisos, como se esperaba; *omitido* = el banco no lo ejecuta (se probó aparte, columna Evidencia). **F1–F6** = fase de la verificación.

| Nº | Descripción | Etiqueta | Comprobado | 5.1 | 7 | Resultado | Evidencia |
|---:|---|---|---|---|---|---|---|
| 1 | Versión del intérprete y de Windows | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 2 | Abre una nueva ventana elevada (Windows pide confirmación) | Usuario | Usuario | U: omitido · A: OK | — | ✔ | Abre una consola elevada; se probó en la fase de administrador (solo 5.1) |
| 3 | ¿Se está ejecutando como Administrador? (True o False) | Usuario | Usuario | U: OK · A: OK | U: OK · A: OK | ✔ | Banco de pruebas (fase 6) |
| 4 | Listar los cmdlets de un módulo y ver ejemplos de uno de ellos | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 5 | Guarda el contenido del portapapeles como script en Documentos | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 6 | Consultar y ajustar la política de ejecución para su usuario | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 7 | Permitir scripts solo en esta ventana (se pierde al cerrarla) | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 8 | Ejecutar un único script sin tocar la política | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 9 | Desbloquear un script descargado tras revisarlo | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 10 | Ejecutar el script guardado en el paso 1 (use una consola de Administrador si el script lo requiere) | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 11 | Configuración IP de todas las interfaces | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 12 | Ficha de la interfaz principal | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 13 | Direcciones IPv4 asignadas, sin la de bucle local ni las automáticas | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 14 | Direcciones IPv6 en uso | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 15 | IP pública por HTTPS | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 16 | IP pública por DNS | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 17 | Rutas predeterminadas ordenadas por preferencia | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 18 | Ruta y dirección de origen que Windows usará hacia un destino | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 19 | Comprobar que la puerta de enlace responde | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 20 | Adaptadores físicos y virtuales con su estado y velocidad | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 21 | Solo adaptadores físicos conectados | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 22 | Detalles de la conexión Wi-Fi activa | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 23 | Rutas IPv4 sin las de multidifusión y difusión | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 24 | Añadir y quitar una ruta estática temporal | Admin. | Admin. | U: denegado · A: OK | U: denegado · A: OK | ✔ | Banco de pruebas (fase 6) |
| 25 | Servidores DNS por interfaz y sufijos de búsqueda | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 26 | Fijar servidores DNS y restablecer los automáticos | Admin. | Admin. | U: denegado · A: OK | U: denegado · A: OK | ✔ | F3: sin elevar «…recurso CIM»; elevado fija y restablece los DNS (huella igual) |
| 27 | Ver el perfil de cada conexión | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 28 | Marcar una red como privada | Admin. | Admin. | U: denegado · A: OK | U: denegado · A: OK | ✔ corregido | F3/F6: Public→Private y restaurado; alias pasado a variable con marca |
| 29 | Liberar y renovar la dirección por DHCP | Usuario | Usuario | U: OK · A: OK | U: OK · A: OK | ✔ corregido | F3: release/renew sin elevar; conexión en 0,1 s, misma IP |
| 30 | Vecinos IPv4 de la interfaz principal, ordenados por IP | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 31 | Vaciar la caché de vecinos IPv4 | Admin. | Admin. | U: denegado · A: OK | U: denegado · A: OK | ✔ | Banco de pruebas (fase 6) |
| 32 | Barrido de la subred y lista de equipos activos (con o sin respuesta al ping) | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 33 | Paso 1: guardar la lista de referencia | Usuario | Usuario | U: OK | U: OK | ✔ corregido | Nota sobre -NoTypeInformation en 7.7 |
| 34 | Paso 2 (más tarde): comparar con la situación actual | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 35 | Nombre de una IP por DNS inverso, por el sistema y por NetBIOS | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 36 | Función Get-NombreEquipo y su aplicación a todos los vecinos | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 37 | MAC de los adaptadores propios | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 38 | MAC de un equipo de la red a partir de su IP | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 39 | Fabricante de una MAC mediante la API de macvendors | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 40 | Descargar la lista de prefijos del IEEE (una sola vez) | Usuario | Usuario | U: OK | U: OK | ✔ corregido | Agente de usuario completo (418 con Mozilla/5.0) |
| 41 | Cargar la lista y consultar fabricantes (de una MAC o de todos los vecinos) | Usuario | Usuario | U: OK | U: OK | ✔ corregido | Funciona tras corregir el 40 |
| 42 | Función Get-TipoMac y clasificación de los vecinos | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 43 | ¿Usa este equipo una MAC aleatoria? | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 44 | Comprobación rápida de puertos característicos de un equipo | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 45 | Cabecera Server y título de la página web de un equipo | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 46 | Detectar el panel del router y abrirlo en el navegador | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 47 | Comprobar el cliente SSH y si el router acepta conexiones SSH | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 48 | Instalar el cliente OpenSSH | Admin. | Admin. | estado: Installed | Dism: «Clase no registrada» | ✔ nota 7 | F3: no se instaló (ya instalado); Get-WindowsCapability exige elevación |
| 49 | Abrir una sesión SSH en el router | Usuario | — | — | — | no probado | El router no acepta SSH (puerto 22 cerrado) |
| 50 | Conexión a un router con algoritmos antiguos | Usuario | — | — | — | no probado | El router no acepta SSH (puerto 22 cerrado) |
| 51 | Leer las concesiones DHCP de OpenWrt desde PowerShell | Usuario | — | — | — | no probado | Requiere un router OpenWrt con SSH |
| 52 | Bloquear toda comunicación entre este PC y un equipo de la LAN | Admin. | Admin. | U: denegado · A: OK | U: denegado · A: OK | ✔ | Banco de pruebas (fase 6) |
| 53 | Listar las reglas de bloqueo con sus direcciones | Usuario | Usuario | U: OK · A: OK | U: OK · A: OK | ✔ corregido | F6: el código literal listó sin elevar 52 reglas de un grupo de Windows; elevado, OK en el banco |
| 54 | Desactivar, reactivar o eliminar los bloqueos | Admin. | Admin. | A: OK | A: OK | ✔ | Solo elevado; sin elevar, crear reglas (bloque 52) se deniega con «Acceso denegado» |
| 55 | Puertos TCP en escucha y el programa que los abre | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 56 | ¿Qué programa está usando un puerto concreto? | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 57 | Servicios alojados en el proceso que atiende un puerto | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 58 | Conexiones establecidas hacia el exterior y programas que las mantienen | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 59 | Puertos UDP abiertos | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 60 | netstat con PID | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 61 | netstat con el nombre del ejecutable | Admin. | Admin. | U: denegado · A: OK | U: denegado · A: OK | ✔ | Banco de pruebas (fase 6) |
| 62 | Probar puertos TCP con Test-NetConnection | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 63 | Función Test-PuertoTcp con tiempo de espera configurable | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 64 | Trazar la ruta hasta un destino | Usuario | Usuario | U: OK | — | ✔ | El banco solo lo ejecuta en 5.1 (pathping tarda minutos) |
| 65 | Latencia y pérdida de paquetes durante 30 pings | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 66 | MTU configurado y prueba del MTU real hacia Internet | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 67 | Fijar la prioridad de una interfaz y restaurarla | Admin. | Admin. | U: denegado · A: OK | U: denegado · A: OK | ✔ corregido | F3: la restauración dejaba la métrica en el almacén persistente; F6: versión con ActiveStore |
| 68 | Consultas por tipo de registro y contra un servidor concreto | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 69 | Comparar el tiempo de respuesta de varios servidores DNS | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 70 | Ver la caché DNS (completa o filtrada) | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 71 | Vaciar la caché DNS con el cmdlet | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 72 | Vaciar la caché DNS con la utilidad clásica | Admin. | Admin. | U: denegado · A: OK | U: denegado · A: OK | ✔ | Banco de pruebas (fase 6) |
| 73 | Ver las entradas activas del archivo hosts y abrirlo para editar | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 74 | Servidores DoH conocidos por Windows 11 | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 75 | Perfiles guardados, conexión actual y redes cercanas | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 76 | Listar todas las redes Wi-Fi guardadas con su clave | Usuario | Usuario | U: OK · A: OK | U: OK · A: OK | ✔ | Banco de pruebas (fase 6) |
| 77 | Eliminar un perfil Wi-Fi guardado | Usuario | Usuario | U: OK | U: OK | ✔ corregido | F2: borró sin elevar un perfil ficticio de todos los usuarios (--%, nombre con espacio) |
| 78 | Generar y abrir el informe de Wi-Fi | Admin. | Admin. | U: denegado · A: OK | U: denegado · A: OK | ✔ | Banco de pruebas (fase 6) |
| 79 | Bytes transferidos y errores por adaptador | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 80 | Velocidad actual de subida y bajada (muestra de 5 segundos) | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 81 | Paso 1: filtrar y empezar a capturar | Admin. | Admin. | U: denegado · A: OK | — | ✔ | El banco solo lo ejecuta en 5.1 (pktmon) |
| 82 | Paso 2: detener y convertir a pcapng | Admin. | Admin. | U: denegado · A: OK | — | ✔ | F1: sin elevar, pktmon stop dio «Acceso denegado»; el banco solo lo ejecuta en 5.1 |
| 83 | Enviar un paquete mágico Wake-on-LAN | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 84 | Desglose de tiempos de una petición HTTPS | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 85 | Reiniciar un adaptador | Admin. | Admin. | U: denegado · A: OK | U: denegado · A: OK | ✔ | F3: «Acceso denegado» sin elevar; elevado reconecta en 8–10 s |
| 86 | Restablecer la pila de red (requiere reiniciar) | Admin. | — | — | — | no ejecutado | Prohibido por las reglas; solo se comprobó que netsh lista los reset en su ayuda |
| 87 | Capacidades del adaptador Wi-Fi | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 88 | Estado del enlace Wi-Fi y señal en dBm | Usuario | Usuario | U: OK | U: OK | ✔ corregido | Línea Rssi; la fórmula era optimista hasta 17 dB |
| 89 | Puntos de acceso cercanos por banda y canal | Usuario | Usuario | U: OK | U: OK | ✔ corregido | Banda anclada a su línea; abre la lista de redes |
| 90 | Velocidad de bajada y de subida (25 MB) | Usuario | Usuario | U: OK | U: OK | ✔ corregido | Subida con WebClient (curl.exe medía 12–50 frente a 191) |
| 91 | Prueba de bufferbloat: latencia en reposo y durante cuatro descargas | Usuario | Usuario | U: OK | U: OK | ✔ corregido | 99 MB por descarga (100 MB → 403, sin carga) |
| 92 | Consultar el ahorro de energía del adaptador Wi-Fi | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 93 | Máximo rendimiento con corriente y con batería | Usuario | Usuario | U: OK · A: OK | U: OK · A: OK | ✔ corregido | F2/F3: powercfg cambia el valor sin elevar; restaurado (0/2) |
| 94 | Desactivar y reactivar la búsqueda de redes en el adaptador Wi-Fi | Admin. | Admin. | U: denegado · A: OK | U: denegado · A: OK | ✔ | Banco de pruebas (fase 6) |
| 95 | Propiedades avanzadas del adaptador Wi-Fi | Usuario | Usuario | U: OK | U: OK | ✔ corregido | Separado del bloque de energía |
| 96 | Opciones de energía del adaptador Wi-Fi | Admin. | Admin. | U: error · A: OK | U: error · A: OK | ✔ corregido | Bloque nuevo; sin elevar falla con «Uno de los dispositivos conectados al sistema no funciona» (F1, F6) |
| 97 | Auditoría de seguridad de los perfiles Wi-Fi guardados | Usuario | Usuario | U: OK | U: OK | ✔ corregido | Orden por riesgo; WEP; etiqueta para WPA3 |
| 98 | Pasar a conexión manual todos los perfiles abiertos | Usuario | Usuario | U: OK | U: OK | ✔ corregido | F2: pasó a manual solo el perfil ficticio, sin elevar |
| 99 | Estado de la aleatorización de MAC | Usuario | Usuario | U: OK | U: OK | ✔ | Banco de pruebas (fase 6) |
| 100 | MAC aleatoria nueva cada día para un perfil | Usuario | Usuario | U: OK | U: OK | ✔ corregido | F2: aleatorización diaria aplicada sin elevar al perfil ficticio |
| 101 | Ver, añadir y quitar un filtro de bloqueo | Admin. | Admin. | U: denegado · A: OK | U: denegado · A: OK | ✔ | Banco de pruebas (fase 6) |
| 102 | inventario-red.ps1 | Usuario | Usuario | U: OK | U: OK | ✔ corregido | Nota sobre -NoTypeInformation en 7.7 |

## Correcciones aplicadas a la guía

### Etiquetas de privilegio
| Bloque | Antes | Ahora | Evidencia |
|---|---|---|---|
| 29 `ipconfig /release` y `/renew` | Admin. | Usuario | Funcionó sin elevar en 5.1 y 7; conexión recuperada en 0,1 s con la misma IP (F3) |
| 53 Listar las reglas de bloqueo | Admin. | Usuario | Leyó sin elevar 52 reglas y sus direcciones (F6) |
| 77 Borrar un perfil Wi-Fi | Admin. | Usuario | Borró sin elevar un perfil ficticio de todos los usuarios (F2) |
| 93 `powercfg /setacvalueindex` y `/setdcvalueindex` | Admin. | Usuario | Cambió el valor sin elevar; restaurado (F2, F3) |
| 95 Propiedades avanzadas **y de energía** | Usuario | Dividido: 95 Usuario + 96 Admin. | `Get-NetAdapterPowerManagement` falla sin elevar con «Uno de los dispositivos conectados al sistema no funciona» (F1, F6) |
| 98 Pasar a manual los perfiles abiertos | Admin. | Usuario | Bloque literal sin elevar sobre el perfil ficticio (F2) |
| 100 MAC aleatoria diaria | Admin. | Usuario | Bloque literal sin elevar sobre el perfil ficticio (F2) |

También se corrigieron la convención de la guía, que prometía «Acceso denegado» para todo bloque de Administrador (los mensajes reales son tres distintos), y la fila correspondiente de la tabla de errores frecuentes. Se añadió el alcance de la comprobación: cuenta de administrador sin elevar; una cuenta estándar no se probó.

### Órdenes y bloques
| Bloque | Problema encontrado | Corrección |
|---|---|---|
| 40 y 41 Lista del IEEE | El servidor respondió 418 a 8 de 9 descargas con el agente `Mozilla/5.0`; el tamaño real es 3,7 MB, no 6 | Agente de usuario completo (10/10 descargas correctas, en 5.1 y 7) y tamaño corregido |
| 67 Métrica de interfaz | `-AutomaticMetric Enabled` dejaba `InterfaceMetric=10` en el almacén persistente; tras reiniciar el adaptador la interfaz volvió a métrica fija (reproducido) | Cambio solo en el almacén activo (`-PolicyStore ActiveStore`) y explicación del efecto; comprobado que el persistente no cambia (F6) |
| 28 y 67 | Alias de interfaz literal sin la marca `# <- cambie este valor` (y `'Ethernet'`, que no existía en el equipo) | Variable con la marca |
| 88 Señal en dBm | El porcentaje del controlador no sigue la regla de Microsoft: 100 % con −67 dBm reales; error de hasta 19,5 dB en 26 puntos de acceso | Usa la línea `Rssi` de `netsh` (dBm medidos) y la fórmula solo como respaldo |
| 89 Canales | Un SSID con «GHz» en el nombre se tomaba como banda del punto de acceso anterior; `netsh` solo muestra el último escaneo (1 punto de acceso antes de escanear, 30–34 después) | Banda anclada a su línea; el bloque abre la lista de redes (`ms-availablenetworks:`) para forzar una búsqueda |
| 90 Velocidad | `curl.exe` subía con una conexión a 12–50 Mbit/s cuando speed.cloudflare.com medía 191 | Subida con `WebClient` y calentamiento de 2 MB: 160–194 Mbit/s en 5.1 y 7 |
| 91 Bufferbloat | `__down?bytes=100000000` responde **403** (el máximo es 99 999 999): la prueba no descargaba nada (0 MB) y medía 0 ms de aumento | 99 MB por descarga: unos 180 MB recibidos durante la prueba y +4 ms en 5.1 y 7, coherente con Cloudflare (20,1 ms en reposo; 18,6 durante la bajada y 24,6 durante la subida) |
| 97 Auditoría de perfiles | `Sort-Object Riesgo -Descending` dejaba los ALTO detrás de los Bajo; WPA3 salía sin texto; WEP con autenticación `open` se veía como «abierta» | Orden por nivel numérico, etiqueta «Correcta», WEP como obsoleto (30 perfiles, los 3 ALTO primero) |
| 48 OpenSSH | En PowerShell 7 los cmdlets de Dism fallan con «Clase no registrada» | Nota: usar 5.1 o `Import-Module Dism -UseWindowsPowerShell` |
| 33 y 102 CSV | PowerShell 7.7 avisa de que `-NoTypeInformation` está obsoleto | Nota (el parámetro sigue haciendo falta en 5.1, que si no escribe `#TYPE`) |

### Mensajes citados (comprobados en Windows en español)
| Cita en la guía | Lo que muestra este Windows | Cambio |
|---|---|---|
| «Está a punto de pegar texto que contiene varias líneas» | Windows Terminal 1.25: «Va a pegar texto que contiene varias líneas…» | Corregida |
| Aviso de ubicación solo en inglés | «Los comandos de shell de red necesitan permiso de ubicación para acceder a la información de WLAN» (`wlancfg.dll.mui`, es-ES) | Añadida en español |
| Ping con DF solo en inglés | «Es necesario fragmentar el paquete pero se especificó DF.» | Añadida en español |
| «401 No autorizado» | 5.1: «(401) No autorizado»; 7: «401 (Unauthorized)» | Matizada |
| «Acceso denegado» como mensaje único | También «La operación solicitada requiere elevación» y «El cliente no tenía acceso disponible a un recurso CIM» | Convención y errores frecuentes |
| Política de ejecución, `else` huérfano, canal SSL/TLS, «Host desconocido», «Paquete DNS erróneo», «Perfil de todos los usuarios», «IEEE Registration Authority», «Ã³» sin BOM, confirmación de `Invoke-WebRequest`, «Codificación» / «UTF-8 con BOM» del Bloc de notas | Coinciden | — |

### Maquetación
Opción duplicada en un párrafo, bloque de bufferbloat partido entre páginas y cabecera de tabla en tres líneas, detectados en la revisión de las páginas en PNG.

### Herramientas y banco
- Banco regenerado (`tests/pruebas-guia-red.ps1`): B033 cuenta con `@()` (en 5.1 un objeto suelto no tiene `.Count`); la limpieza de `pktmon` sale de la fase de usuario; el bufferbloat comprueba que llegaron más de 50 MB; el bloque de energía pasa a la fase de administrador.
- Nuevas: compilación con `make` y `latexmk`; pruebas de humo `tests/smoke.sh` (PDF y bloques) y `tests/smoke.ps1` (5.1 y 7); `construir_banco.py` (genera e incrusta el banco en un paso; reproduce byte a byte el del kit); `reconstruir_pdf.py`; revisión de páginas; `informe_tabla.py` y los scripts de diagnóstico de cada fase (`docs/verificacion/scripts`).
- Se añadió el BOM a cinco scripts con caracteres no ASCII, que 5.1 leía mal.

## Lo que no se pudo probar

| Qué | Motivo |
|---|---|
| Bloques 49–51 y los de la shell de OpenWrt y MikroTik | El router no acepta SSH (puerto 22 cerrado) |
| Bloque 86 (`netsh winsock reset`, `netsh int ip reset`) | Prohibido por las reglas; solo se comprobó que existen en la ayuda de `netsh` |
| Instalación real de OpenSSH (bloque 48) | El cliente ya estaba instalado; solo se consultó su estado |
| Etiquetas en una cuenta de usuario estándar | Habría que crear una cuenta local; las pruebas usan una cuenta de administrador sin elevar. En una cuenta estándar, los bloques 29, 77, 93, 98 y 100 podrían comportarse distinto |
| Desactivar o borrar reglas sin elevar (bloque 54) | Probarlo sobre reglas reales podría desactivarlas; se comprobó solo elevado (crear reglas sin elevar sí se deniega) |
| Aviso de ubicación en pantalla | Denegar la ubicación a las aplicaciones de escritorio no lo provocó; no se tocó el ajuste general. El texto se verificó en los recursos de Windows |
| Mensajes de SSH (`no matching host key type found`…) | No hay un servidor SSH antiguo con el que provocarlos |
| Copiar desde un visor de PDF concreto y pegar en la consola | Se usaron `pdftotext` (tres modos) y `pdfminer`; cada visor puede tratar distinto los espacios |
| Bloques 64, 81 y 82 en PowerShell 7 | El banco solo los ejecuta en 5.1 (`pathping` tarda minutos; `pktmon` se prueba una vez) |

## Estado final del equipo

DNS, perfil de red (Public), dirección IP, puerta de enlace, métrica IPv4 (35, automática, almacén persistente vacío), ahorro de energía del Wi-Fi (0/2), perfiles Wi-Fi (huella idéntica, 30 perfiles), filtros, firewall, rutas y permiso de ubicación están **igual que al principio**, comprobado por huellas.

**Resto conocido:** el bloque 67 *original* dejó en el almacén persistente de **IPv6** una métrica 10 con la métrica automática activada. No hay cmdlet ni opción de `netsh` que la borre y no se editaron almacenes binarios del sistema. Tras dos reinicios del adaptador, IPv6 siguió usando la métrica automática (35), así que no tiene efecto práctico. La versión corregida del bloque ya no deja este resto.

## Entregables

- `src/guia-redes-powershell.tex` corregido; el PDF (58 páginas) se publica en las versiones del repositorio.
- Este informe.
- `docs/verificacion/resultados/`: JSON de cada fase (`fase6-banco-*.json` son los del banco final).
- Historial de git con los commits de cada fase (`git log`).

Para reproducir: `make` compila la guía y `make test` ejecuta la prueba de humo (Ubuntu o WSL); `make banco` regenera el banco, que se ejecuta con `powershell.exe -NoProfile -ExecutionPolicy Bypass -File tests\pruebas-guia-red.ps1` (y `-Admin` en una consola elevada). Los scripts de `docs/verificacion/scripts` se usaron tal como están, con la numeración de bloques de cada fase; esperan los bloques extraídos en `build/bloques` (`python tests/herramientas/extraer.py src/guia-redes-powershell.tex build/bloques`).

## Cumplimiento de las reglas de la verificación

| Regla | Cómo se cumplió |
|---|---|
| 1. Por fases y con aprobación | Resumen al final de cada fase y continuación solo tras el visto bueno |
| 2. Ningún cambio sin permiso explícito | Permiso pedido por acción, estado guardado, cambio, verificación, restauración y comparación por huellas (F2, F3, F5, F6) |
| 3. Objetos de prueba | Perfil ficticio `PRUEBA GUIA`, filtro «Red sospechosa», rutas 198.51.100.0/24 y firewall 192.0.2.50; perfiles reales sin cambios (huella) |
| 4. Privacidad | Ni claves, ni caché DNS, ni IP, MAC, SSID o nombres de equipo en el chat ni en archivos; comprobado por recuento antes de cada commit |
| 5. Prohibiciones | `netsh winsock reset` e `int ip reset` no se ejecutaron; software instalado solo con permiso (PowerShell 7, PSScriptAnalyzer); sin `git push` ni publicaciones |
| 6. Cortes de conexión | Script con espera y recuperación automática, lanzado con permiso como último paso de la fase 3 |
| 7. Evidencia antes de afirmar | Cada afirmación procede de una ejecución de esta verificación; lo no probado figura arriba con su motivo |
