# Prueba de bufferbloat: latencia en reposo y durante cuatro descargas
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 9.4)
# Privilegios: Consola normal (Usuario)
# Nota: revise los valores marcados con "# <-" antes de ejecutar este script.
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

$destino = '1.1.1.1' # <- o la IP del router para medir solo el Wi-Fi
$p = New-Object System.Net.NetworkInformation.Ping
function Get-LatenciaMediana ([int]$Veces) {
    $t = foreach ($i in 1..$Veces) {
        $r = $p.Send($destino, 2000)
        if ($r.Status -eq 'Success') { $r.RoundtripTime }
        Start-Sleep -Milliseconds 200
    }
    $o = @($t | Sort-Object)
    if ($o.Count) { $o[[int][math]::Floor(($o.Count - 1) / 2)] }
}
$reposo = Get-LatenciaMediana 15
$url = 'https://speed.cloudflare.com/__down?bytes=99000000' # máximo: < 100 MB
$arg = @{ FilePath = 'curl.exe'; ArgumentList = '-s', '-o', 'NUL', $url }
$carga = foreach ($i in 1..4) { Start-Process @arg -WindowStyle Hidden -PassThru }
Start-Sleep -Seconds 2
$bajo = Get-LatenciaMediana 25
$carga | Stop-Process -ErrorAction Ignore
'Reposo: {0} ms | con carga: {1} ms | aumento: {2} ms' -f $reposo, $bajo,
    ($bajo - $reposo)
