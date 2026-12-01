# Evidencias de la verificación de la versión 1.1.0

Material de la verificación descrita en [`../auditoria.md`](../auditoria.md), hecha en Windows 11 (compilación 26300, en español) con Windows PowerShell 5.1 y PowerShell 7.7.

| Carpeta o archivo | Contenido |
|---|---|
| `resultados/` | JSON de cada fase. Solo contienen estados, recuentos y comprobaciones booleanas, nunca salidas de órdenes, direcciones IP o MAC, nombres de redes ni claves. Los campos `…Huella` se publican como `redactado` (véase «Privacidad» en `../auditoria.md`). Los del banco final son `fase6-banco-usuario.json` y `fase6-banco-admin.json` |
| `resultados-previos/` | Resultados de la primera ejecución del banco, anterior a la verificación (solo PowerShell 5.1) |
| `scripts/` | Scripts que produjeron esos resultados, tal como se usaron. Los patrones de número de bloque corresponden a la numeración de cada fase y esperan los bloques extraídos en `build/bloques` |

Los scripts que cambian la configuración (perfiles Wi-Fi, DNS, perfil de red, métrica, DHCP, reinicio del adaptador) guardan antes el estado, lo restauran y comparan el resultado; aun así, revíselos antes de ejecutarlos en otro equipo.
