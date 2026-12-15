# Guía técnica de comandos de red en Windows PowerShell

[![Compilar y probar](../../actions/workflows/compilar.yml/badge.svg)](../../actions/workflows/compilar.yml)
[![Licencia: CC BY-NC-SA 4.0](https://img.shields.io/badge/licencia-CC%20BY--NC--SA%204.0-lightgrey.svg)](LICENSE)

Manual de consulta en español para trabajar con la red local desde **Windows PowerShell 5.1 y PowerShell 7** en Windows 10 y Windows 11: configuración, descubrimiento e identificación de equipos, control con el Firewall de Windows, diagnóstico avanzado y optimización del Wi-Fi.

**[Descargar el PDF de la última versión](../../releases/latest/download/guia-redes-powershell.pdf)** · [Scripts listos para descargar](scripts/README.md) · [Todas las versiones](../../releases) · [English summary](README.en.md)

## Qué problema resuelve

Las tareas de red más habituales en Windows (saber la IP pública, ver qué equipos hay en la red, identificar a quién pertenece una MAC, averiguar qué programa usa un puerto, medir la velocidad real del Wi-Fi) están repartidas entre cmdlets, utilidades clásicas como `netsh` o `ipconfig` y páginas de configuración, cada una con sus particularidades: salidas traducidas al idioma de Windows, órdenes que exigen ser Administrador y otras que no, diferencias entre PowerShell 5.1 y 7. Esta guía reúne en un solo documento bloques listos para copiar, explica qué hace cada orden y por qué, e indica si necesita una consola de Administrador.

## Qué contiene

Seis bloques temáticos, dos capítulos preparatorios y los apéndices, con 104 bloques de órdenes en 64 páginas (y los 29 scripts largos listos para descargar en [`scripts/`](scripts/README.md)):

| Capítulo | Contenido |
|---|---|
| El entorno y la ejecución de scripts | PowerShell 5.1 y 7, consola de Administrador, pegar bloques largos, política de ejecución y codificación |
| Información local y configuración de red | IP local y pública, puerta de enlace, interfaces, rutas, DNS, perfil de red y DHCP |
| Descubrimiento de dispositivos | Caché de vecinos (ARP), barrido asíncrono de la subred, altas y bajas |
| Identificación de equipos | Nombre por DNS inverso y NetBIOS, MAC, fabricante por OUI, MAC aleatorias, servicios abiertos |
| Gestión y desconexión | Panel del router, SSH (OpenWrt, MikroTik), bloqueo con el Firewall de Windows y detección de ataques en la red local (ARP, DHCP, Wi-Fi) |
| Comandos avanzados | Puertos y procesos, pruebas TCP, MTU, DNS avanzado, perfiles y claves Wi-Fi, tráfico, `pktmon`, Wake-on-LAN |
| Velocidad y seguridad del Wi-Fi | Señal en dBm, congestión de canales, velocidad real, *bufferbloat*, ajustes de Windows, auditoría de perfiles y ajustes del router |
| Apéndices | Script completo de inventario de la red, referencia rápida, errores frecuentes y documentación oficial |

Cada bloque lleva una etiqueta que indica si funciona en una consola normal o exige una de Administrador. Las etiquetas, las órdenes y los mensajes que cita la guía se comprobaron en un equipo real con Windows 11 en español (véase [Cómo se verifica](#cómo-se-verifica)).

## Requisitos

Windows 10 22H2 o Windows 11, con Windows PowerShell 5.1 (incluido en Windows) o PowerShell 7. Todos los cmdlets pertenecen a módulos incluidos en Windows (NetTCPIP, NetAdapter, DnsClient, NetSecurity, NetConnection); no hace falta instalar software de terceros. En Windows 11 24H2 y posteriores, las órdenes `netsh wlan` que muestran redes Wi-Fi necesitan los servicios de ubicación activados.

## Inicio rápido

```powershell
Get-NetIPConfiguration                                # configuración IP de cada interfaz
Invoke-RestMethod -Uri 'https://api.ipify.org'        # IP pública
Get-NetNeighbor -AddressFamily IPv4                   # equipos vistos recientemente
Get-NetTCPConnection -LocalPort 8080                  # qué usa un puerto
Test-NetConnection -ComputerName example.com -Port 443
```

La sección 1.3 de la guía («Localizador rápido») indica qué orden usar para cada tarea.

## Compilar la guía

El código fuente está en `src/guia-redes-powershell.tex` y se compila con pdfLaTeX mediante `latexmk`, en Ubuntu (por ejemplo, en WSL).

```bash
# Ubuntu: dependencias de compilación y de las pruebas
sudo apt install make latexmk texlive-latex-recommended texlive-latex-extra \
    texlive-fonts-recommended texlive-lang-spanish lmodern \
    poppler-utils python3 python3-pdfminer

git clone https://github.com/Angel7Ojeda/guia-redes-powershell.git
cd guia-redes-powershell
make            # genera build/guia-redes-powershell.pdf
make test       # prueba de humo del PDF, los bloques y los scripts
make scripts    # regenera los scripts descargables en scripts/
make banco      # regenera el banco de pruebas tras cambiar un bloque
make clean      # borra los archivos auxiliares de LaTeX
```

La compilación se detiene si queda alguna referencia interna sin resolver. Los archivos generados van a `build/`, que Git ignora.

## Cómo se verifica

Hay tres niveles de comprobación:

1. **GitHub Actions, en cada cambio de `main` y en cada solicitud de cambios.** En Ubuntu 26.04 se compila el PDF y se ejecuta `tests/smoke.sh`: compilación sin cajas desbordadas ni referencias sin resolver, fuentes incrustadas, reglas de los bloques (indicador de privilegios, sin tabuladores, sin sintaxis exclusiva de PowerShell 7), copiado fiel desde el PDF con tres extractores de texto, banco de pruebas y scripts descargables al día. En Windows se ejecuta `tests/smoke.ps1` con Windows PowerShell 5.1 y con PowerShell 7: sintaxis de cada bloque y de `scripts/*.ps1`, y compatibilidad entre ambas versiones con PSScriptAnalyzer.
2. **Banco de pruebas en un equipo real.** `tests/pruebas-guia-red.ps1` ejecuta cada bloque en procesos separados de 5.1 y 7, primero en una consola normal y después, con `-Admin`, en una elevada; no cambia la configuración de red y solo guarda estados y recuentos, nunca la salida de las órdenes. Los bloques que cambian la configuración se probaron aparte, con restauración comprobada.
3. **Auditoría.** El informe [`docs/auditoria.md`](docs/auditoria.md) describe la verificación de la versión 1.1.0 en Windows 11 (compilación 26300, en español): resultado de cada bloque, privilegio etiquetado y comprobado, correcciones aplicadas y lo que no se pudo probar. Las evidencias están en `docs/verificacion/`.

Al subir una etiqueta `vX.Y.Z`, otro flujo comprueba que coincide con la versión de la guía, compila, ejecuta las pruebas y publica la versión con el PDF, el paquete ZIP de `scripts/` y sus sumas SHA-256. Una vez por semana se comprueban los enlaces externos.

```powershell
# Banco de pruebas en su equipo (consola normal; al final ofrece la fase de Administrador)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tests\pruebas-guia-red.ps1
# Prueba de humo en Windows
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tests\smoke.ps1
```

## Estructura del repositorio

```
.
├── src/guia-redes-powershell.tex   código fuente de la guía (LaTeX)
├── scripts/                        29 scripts .ps1 listos para descargar e índice
├── tests/smoke.sh                  prueba de humo en Linux (PDF, bloques y scripts)
├── tests/smoke.ps1                 prueba de humo en Windows (5.1 y 7)
├── tests/pruebas-guia-red.ps1      banco de pruebas para un equipo real
├── tests/herramientas/             generador del banco y utilidades de las pruebas
├── docs/auditoria.md               informe de la verificación
├── docs/verificacion/              evidencias: resultados, scripts de cada fase
├── .github/                        automatizaciones, Dependabot y plantillas
├── Makefile, latexmkrc             compilación con make y latexmk
├── CHANGELOG.md                    historial de versiones
├── CONTRIBUTING.md                 cómo contribuir
├── SECURITY.md                     cómo informar de un problema de seguridad
└── LICENSE                         licencias: texto CC BY-NC-SA 4.0, código MIT
```

## Contribuir

Los avisos de errores, las correcciones y las propuestas son bienvenidos. [`CONTRIBUTING.md`](CONTRIBUTING.md) explica cómo compilar, cómo probar y qué convenciones sigue la guía; las plantillas de *issues* piden la información necesaria para reproducir un problema.

## Hoja de ruta

- Comprobar las etiquetas de privilegio en una cuenta de usuario estándar (la verificación usó una cuenta de administrador sin elevar).
- Probar los bloques de SSH con un router OpenWrt o MikroTik.
- Revisar la guía con cada versión de Windows 11 y de PowerShell 7.

## Licencia y atribución

El texto de la guía y la documentación se publican con la licencia [Creative Commons Atribución-NoComercial-CompartirIgual 4.0 Internacional](https://creativecommons.org/licenses/by-nc-sa/4.0/deed.es) (CC BY-NC-SA 4.0): pueden copiarse, compartirse y adaptarse sin fines comerciales, siempre que se cite la autoría y las adaptaciones se distribuyan con la misma licencia. **La venta de copias y cualquier otro uso comercial requieren la autorización previa y por escrito del autor.** Ejemplo de atribución: «Guía técnica de comandos de red en Windows PowerShell», de Angel David Ojeda Peralta, CC BY-NC-SA 4.0.

El código del repositorio (`Makefile`, `latexmkrc`, `scripts/`, `tests/`, los scripts de `docs/verificacion/scripts` y los flujos de `.github/`) usa la licencia MIT. Los textos de ambas licencias están en [`LICENSE`](LICENSE).

Windows, PowerShell y los demás nombres de productos pertenecen a sus respectivos propietarios; esta guía no está afiliada a Microsoft ni a ningún fabricante.

## Autor

Angel David Ojeda Peralta.  
[LinkedIn](https://www.linkedin.com/in/angel-ojeda-2424893a3) | [GitHub](https://github.com/Angel7Ojeda)
