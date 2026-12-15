# Fabricante de una MAC mediante la API de macvendors
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 6.3)
# Privilegios: Consola normal (Usuario)
# Nota: revise los valores marcados con "# <-" antes de ejecutar este script.
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$mac = if ($args[0]) { $args[0] } else { 'FC-FB-FB-01-FA-21' } # <- MAC o arg.
$hex = $mac -replace '[^0-9A-Fa-f]', ''
$o = -1
if ($hex.Length -ge 6) { $o = [Convert]::ToInt32($hex.Substring(0, 2), 16) }
if ($o -lt 0) {
    'MAC no valida'
} elseif ($o -band 1) {
    'MAC de multidifusion (sin fabricante)'
} elseif ($o -band 2) {
    'MAC aleatoria o local (sin fabricante)'
} else {
    try {
        Invoke-RestMethod -Uri "https://api.macvendors.com/$mac"
    } catch {
        $cod = 0
        if ($_.Exception.Response) {
            $cod = [int]$_.Exception.Response.StatusCode
        }
        if ($cod -eq 404) {
            'Prefijo no registrado en macvendors'
        } elseif ($cod -eq 429) {
            'Limite de consultas (HTTP 429); espere 1 s'
        } else {
            "Error de red o del servicio (HTTP $cod)"
        }
    }
}
