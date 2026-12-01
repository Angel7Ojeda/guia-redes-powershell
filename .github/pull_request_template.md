## Qué cambia

<!-- Describa el cambio y la sección de la guía afectada. -->

## Comprobaciones

- [ ] `make` compila la guía sin errores y `make test` termina sin fallos.
- [ ] `tests\smoke.ps1` pasa con `powershell.exe` (5.1) y con `pwsh.exe` (7).
- [ ] Los bloques nuevos o modificados se han probado en Windows PowerShell 5.1 y en PowerShell 7, y su etiqueta de privilegios se ha comprobado en una consola normal.
- [ ] Si cambia un bloque, el banco se ha regenerado con `make banco`.
- [ ] `CHANGELOG.md` recoge el cambio en «Sin publicar».
- [ ] Acepto las condiciones de «Licencia de las contribuciones» de `CONTRIBUTING.md`.
