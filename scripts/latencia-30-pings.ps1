# Latencia y pérdida de paquetes durante 30 pings
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 8.2)
# Privilegios: Consola normal (Usuario)
# Nota: revise los valores marcados con "# <-" antes de ejecutar este script.
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

$destino = '8.8.8.8' # <- o la IP del router para probar solo la LAN
$p = New-Object System.Net.NetworkInformation.Ping
$tiempos = @()
$perdidos = 0
foreach ($i in 1..30) {
    $r = $p.Send($destino, 1000)
    if ($r.Status -eq 'Success') {
        $tiempos += $r.RoundtripTime
    } else { $perdidos++ }
    $hora = Get-Date -Format 'HH:mm:ss'
    $linea = '{0} {1,-10} {2} ms' -f $hora, $r.Status, $r.RoundtripTime
    Write-Host $linea
    Start-Sleep -Milliseconds 500
}
$m = $tiempos | Measure-Object -Average -Minimum -Maximum
'Perdidos: {0}/30 min {1} ms media {2:N1} ms max {3} ms' -f $perdidos,
    $m.Minimum, $m.Average, $m.Maximum
