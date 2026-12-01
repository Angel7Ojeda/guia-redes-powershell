# Kit de verificación — Guía de comandos de red en Windows PowerShell

Descomprima esta carpeta en su equipo (por ejemplo, en `Documentos\guia-redes-powershell`).

## Estructura

| Carpeta o archivo | Qué contiene |
|---|---|
| `guia-redes-powershell.tex` / `.pdf` | Guía verificada y corregida, versión 1.1.0 (102 bloques PowerShell, 58 páginas), con el capítulo de velocidad y seguridad Wi-Fi |
| `INFORME-VERIFICACION.md` | Resultado de la verificación en Windows 11 (5.1 y 7): tabla por bloque, correcciones y lo que no se pudo probar |
| `latexmkrc` | Configuración de compilación (`latexmk` desde la raíz; salida en `build/`) |
| `pruebas/` | `pruebas-guia-red.ps1`: banco de pruebas autónomo generado desde el `.tex` (fase de usuario y de administrador). Escribe `resultados-usuario.json` y `resultados-admin.json` junto a sí mismo |
| `herramientas/` | Generador del banco, extracción y análisis de bloques, y scripts de diagnóstico de cada fase (ver abajo) |
| `referencia/` | `guia-v1.0-86-bloques.tex`: versión 1.0, que el generador usa para traducir los números antiguos de bloque |
| `resultados-previos/` | Resultados de la primera ejecución en este equipo (Windows 11 26300, es-ES, solo PowerShell 5.1) |
| `resultados/` | JSON de la verificación actual (5.1 y 7) |
| `bloques/`, `build/` | Generados (bloques extraídos y compilación); Git los ignora |
| `capturas/` | Capturas personales; Git las ignora porque pueden mostrar la IP pública |

## Herramientas

| Archivo | Qué es |
|---|---|
| `generar_banco.py` + `plantilla.ps1` | Generan `pruebas/pruebas-guia-red.ps1`. Uso: `python herramientas/generar_banco.py guia-redes-powershell.tex banco.json referencia/guia-v1.0-86-bloques.tex`; después se incrusta `banco.json` en base64 en `plantilla.ps1` (marcador `__BANCO__`), guardado como UTF-8 con BOM y CRLF |
| `extraer.py` | Extrae los bloques PowerShell del `.tex` a `bloques/` (`python herramientas/extraer.py guia-redes-powershell.tex bloques`) |
| `analizar.ps1` | Analiza la sintaxis de cada bloque con el parser de PowerShell |
| `compat.ps1` | Compatibilidad 5.1 / 7 con PSScriptAnalyzer (necesita el módulo instalado) |
| `funcional.ps1`, `prueba-capitulo-wifi.ps1` | Pruebas de la lógica de los bloques con datos simulados (el segundo espera `bloques/` en la raíz del kit) |
| `validar.py`, `copiado.py` | Longitud de líneas e indicadores de privilegio; fidelidad del copiado desde el PDF (`pdftotext`, `pdfminer`) |
| `latexmkrc-del-repositorio` | Configuración de compilación del repositorio de referencia |
| `diag-admin-fase1.ps1` | Fase 1: `Get-NetAdapterPowerManagement` elevado (solo lectura) |
| `diag-wifi-fase2.ps1`, `escanear-wifi.ps1` | Fase 2: análisis de la salida real de `netsh` (bloques 88, 89, 96) y escaneo Wi-Fi previo |
| `prueba-wifi-privilegios*.ps1`, `prueba-wifi-bloques-sin-elevar.ps1` | Fase 2: etiquetas de privilegio sobre el perfil ficticio `PRUEBA GUIA`, con restauración |
| `estado-red.ps1`, `fase3-*.ps1` | Fase 3: bloques que cambian la configuración (estado guardado, cambio, restauración y comparación por huellas) |
| `fase5-*.ps1` | Fase 5: mensajes citados, provocados de forma inocua o buscados en los recursos de Windows |
| `fase6-*.ps1` | Fase 6: pruebas de los bloques corregidos (sin elevar y elevado) |
| `compilar.sh` | Compila la guía con `latexmk` en WSL y resume el registro (`sh herramientas/compilar.sh`) |
| `construir_banco.py` | Genera e incrusta el banco en un paso: `python herramientas/construir_banco.py guia-redes-powershell.tex pruebas/pruebas-guia-red.ps1` |
| `reconstruir_pdf.py` | Reconstruye los bloques desde el PDF y los compara con el `.tex` (fase 4) |
| `informe_tabla.py` | Genera la tabla por bloque de `INFORME-VERIFICACION.md` |
| `paginas_cambiadas.py`, `paginas_png.sh` | Localizan páginas del PDF por su texto y las renderizan en PNG para revisarlas |

Los resultados no contienen salidas de órdenes: solo estados, errores (anonimizados) y comprobaciones.
