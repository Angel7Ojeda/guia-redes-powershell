# Velocidad actual de subida y bajada (muestra de 5 segundos)
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 8.6)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

$segundos = 5
$a = Get-NetAdapterStatistics
Start-Sleep -Seconds $segundos
$b = Get-NetAdapterStatistics
foreach ($x in $b) {
    $y = $a | Where-Object Name -eq $x.Name
    $bajada = ($x.ReceivedBytes - $y.ReceivedBytes) * 8 / $segundos / 1000
    $subida = ($x.SentBytes - $y.SentBytes) * 8 / $segundos / 1000
    [pscustomobject]@{
        Adaptador = $x.Name
        'Bajada kbit/s' = [math]::Round($bajada, 1)
        'Subida kbit/s' = [math]::Round($subida, 1)
    }
}
