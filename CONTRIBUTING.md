# Cómo contribuir

Gracias por ayudar a mejorar la guía. Este documento explica cómo informar de un problema, cómo preparar un cambio y qué convenciones sigue el texto.

## Informar de un error o proponer una mejora

Abra un *issue* con la plantilla «Error en un comando» o «Propuesta de mejora». En los errores, incluya la orden exacta, el mensaje completo, la versión de Windows (`winver` o `[Environment]::OSVersion`), la de PowerShell (`$PSVersionTable.PSVersion`) y si la consola era normal o de Administrador. No pegue salidas con direcciones IP, MAC, nombres de redes Wi-Fi ni claves.

## Preparar el entorno

- **Para probar las órdenes**: Windows 10 22H2 o Windows 11, con Windows PowerShell 5.1 y PowerShell 7 (`winget install Microsoft.PowerShell`). Para la prueba de compatibilidad, PSScriptAnalyzer: `Install-Module PSScriptAnalyzer -Scope CurrentUser` en cada versión.
- **Para compilar**: Ubuntu (por ejemplo, en WSL2) con `make latexmk texlive-latex-recommended texlive-latex-extra texlive-fonts-recommended texlive-lang-spanish lmodern poppler-utils python3 python3-pdfminer`.

## Flujo de trabajo

1. Cree una rama: `git switch -c fix/descripcion-breve`.
2. Edite `src/guia-redes-powershell.tex`.
3. Pruebe cada bloque nuevo o modificado en Windows PowerShell 5.1 y en PowerShell 7, en una consola normal y, si hace falta, en una de Administrador. Si el bloque cambia la configuración, anote antes el estado y compruebe que lo puede restaurar.
4. Si cambia un bloque, regenere el banco con `make banco` y los scripts descargables con `make scripts`. Si el banco hace sustituciones sobre ese bloque (rutas temporales, direcciones de documentación), actualícelas en `tests/herramientas/generar_banco.py`.
5. Compile y pruebe: `make && make test` en Ubuntu, y `tests\smoke.ps1` con `powershell.exe` y con `pwsh.exe` en Windows.
6. Anote el cambio en la sección «Sin publicar» de `CHANGELOG.md`.
7. Haga commit, suba la rama y abra una solicitud de cambios. GitHub Actions compila la guía y ejecuta las pruebas de humo en Ubuntu y en Windows antes de integrar.

La rama `main` está protegida: los cambios entran solo mediante solicitudes de cambios con las dos comprobaciones de «Compilar y probar» en verde, y no se puede forzar su historial ni borrarla. Las etiquetas `v*` no se pueden mover ni borrar, y las versiones publicadas son inmutables. Los commits y las etiquetas del mantenedor se firman con SSH.

## Convenciones de la guía

- **Etiqueta de privilegios.** Cada bloque ejecutable va precedido de `\requiere{\usuario}{…}` o `\requiere{\admin}{…}`. La etiqueta se comprueba: `\usuario` si el bloque funciona en una consola normal y `\admin` si en ella falla por permisos.
- **Compatibles con 5.1 y 7.** Nada de sintaxis exclusiva de PowerShell 7 (`??`, `?.`, `&&`, `||`, operador ternario, `-Parallel`). Los cmdlets que solo existen o fallan en una versión se indican en el texto.
- **Bloques de código (`lstlisting`).** El contenido empieza en la columna 0, sin tabuladores y con 4 espacios por nivel. Las líneas largas se parten después de `|`, de una coma o dentro de llaves; nunca con el acento grave como continuación. `} else {`, `} catch {` y `} finally {` van en una sola línea, y no se dejan líneas en blanco dentro de una instrucción, para que el bloque funcione también al pegarlo línea a línea. Mantenga las líneas en 84 caracteres como máximo: es el ancho comprobado que cabe en el PDF sin partirse (`make test` falla con líneas más largas).
- **Solo ASCII en el código.** Las letras con tilde y la ñ solo aparecen en los comentarios; en cadenas y nombres se escribe sin tilde (`'Senal'`). Así el bloque funciona aunque se guarde con otra codificación.
- **Estilos de bloque.** Sin opción: órdenes para copiar. `[style=sintaxis]`: plantillas que el lector adapta. `[style=salida]`: salida de un programa o contenido de un archivo.
- **Valores que se cambian.** Se asignan a una variable en las primeras líneas con el comentario `# <- cambie este valor`.
- **Marcado.** `\cmd{}` para cmdlets y programas, `\opt{}` para parámetros, `\arch{}` para archivos y rutas, `\val{}` para valores. Cajas: `nota`, `consejo`, `advertencia`, `importante`, `limitacion` y `ejemplo`.
- **Datos personales.** Ni nombres reales, ni direcciones de redes concretas, ni claves. Los ejemplos usan las direcciones habituales de una red doméstica (`192.168.1.x`) y, en las pruebas, las de documentación (`192.0.2.0/24`, `198.51.100.0/24`).
- **Mensajes reales.** Los mensajes de error y de salida se copian de una ejecución real en Windows en español, sin traducirlos ni reconstruirlos de memoria. Si se cita el texto en inglés, se indica.
- **Fuentes.** Las afirmaciones técnicas se apoyan en la documentación oficial de Microsoft o en la ayuda de la orden (`Get-Help`, `netsh … ?`).
- **Afirmaciones con alcance.** «Siempre», «nunca» y «por defecto» indican su alcance cuando dependen de la versión de Windows, de PowerShell o del controlador.
- **Un concepto, un término**, y **sin relleno**: cada frase debe aportar algo que el lector necesita.

## Licencia de las contribuciones

El texto se publica bajo CC BY-NC-SA 4.0 y el código bajo MIT. Al contribuir con texto, concede además al autor permiso para publicarlo con otras condiciones, incluidas licencias comerciales. Si no está de acuerdo, indíquelo en la solicitud de cambios antes de que se integre.

## Mensajes de commit

Formato `tipo(ámbito): descripción`, en español y en infinitivo. Por ejemplo: `fix(guia): corregir la etiqueta del bloque de DHCP`. Tipos habituales: `docs` (contenido), `fix` (correcciones), `style` (formato sin cambios de contenido), `build`, `test`, `ci` y `chore` (mantenimiento).

## Publicar una versión (mantenimiento)

1. Actualice `\newcommand{\versionguia}{X.Y.Z}` y la fecha de la portada en `src/guia-redes-powershell.tex`.
2. En `CHANGELOG.md`, pase lo de «Sin publicar» a una sección `## [X.Y.Z] - AAAA-MM-DD`.
3. Haga commit, `git push` y espere a que el flujo «Compilar y probar» termine en verde.
4. Cree y suba la etiqueta: `git tag -a vX.Y.Z -m "Versión X.Y.Z"` y `git push origin vX.Y.Z`.
5. El flujo «Publicar versión» comprueba que la etiqueta coincide con `\versionguia`, compila, ejecuta las pruebas y crea la versión con el PDF, el paquete ZIP de `scripts/` y sus sumas SHA-256.
