# Kit de verificación — Guía de comandos de red en Windows PowerShell

Descomprima esta carpeta en su equipo (por ejemplo, en `Documentos\guia-redes-powershell`).

| Archivo | Qué es |
|---|---|
| `guia-redes-powershell.tex` / `.pdf` | Guía actual (101 bloques PowerShell, 57 páginas), con el capítulo de velocidad y seguridad Wi-Fi |
| `pruebas-guia-red.ps1` | Banco de pruebas autónomo generado desde el `.tex` (fase de usuario y de administrador) |
| `herramientas/generar_banco.py` + `plantilla.ps1` | Generan `pruebas-guia-red.ps1`. Uso: `python herramientas/generar_banco.py guia-redes-powershell.tex banco.json referencia/guia-v1.0-86-bloques.tex`; después se incrusta `banco.json` en base64 en `plantilla.ps1` (marcador `__BANCO__`), guardado como UTF-8 con BOM y CRLF |
| `herramientas/extraer.py` | Extrae los bloques PowerShell del `.tex` a `bloques/` (`python herramientas/extraer.py guia-redes-powershell.tex bloques`) |
| `herramientas/analizar.ps1` | Analiza la sintaxis de cada bloque con el parser de PowerShell |
| `herramientas/compat.ps1` | Compatibilidad 5.1 / 7 con PSScriptAnalyzer (necesita el módulo instalado) |
| `herramientas/funcional.ps1`, `prueba-capitulo-wifi.ps1` | Pruebas de la lógica de los bloques con datos simulados (el segundo espera `bloques/` en la raíz del kit) |
| `herramientas/validar.py`, `copiado.py` | Longitud de líneas e indicadores de privilegio; fidelidad del copiado desde el PDF (`pdftotext`, `pdfminer`) |
| `herramientas/latexmkrc-del-repositorio` | Configuración de compilación del repositorio de referencia |
| `referencia/guia-v1.0-86-bloques.tex` | Versión 1.0, que el generador usa para traducir los números antiguos de bloque |
| `resultados-previos/*.json` | Resultados de la primera ejecución en este equipo (Windows 11 26300, es-ES, solo PowerShell 5.1) |

Los resultados no contienen salidas de órdenes: solo estados, errores (anonimizados) y comprobaciones.
