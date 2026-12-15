# Cabecera Server y título de la página web de un equipo
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 6.5)
# Privilegios: Consola normal (Usuario)
# Nota: revise los valores marcados con "# <-" antes de ejecutar este script.
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

$equipo = '192.168.1.20' # <- cambie este valor
try {
    $w = Invoke-WebRequest -Uri "http://$equipo" -UseBasicParsing -TimeoutSec 5
    'Servidor: ' + $w.Headers['Server']
    if ($w.Content -match '(?is)<title>(.*?)</title>') {
        'Titulo: ' + $Matches[1].Trim()
    }
} catch {
    'Sin respuesta web: ' + $_.Exception.Message
}
