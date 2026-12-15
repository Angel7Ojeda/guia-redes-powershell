# Detectar el panel del router y abrirlo en el navegador
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 7.2)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

$gw = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' |
    Sort-Object { $_.RouteMetric + $_.InterfaceMetric } |
    Select-Object -First 1).NextHop
"Puerta de enlace: $gw"
foreach ($p in 80, 443, 8080, 8443) {
    $c = New-Object System.Net.Sockets.TcpClient
    try {
        if ($c.ConnectAsync($gw, $p).Wait(800) -and $c.Connected) {
            "Puerto $p abierto"
        }
    } catch { } finally { $c.Close() }
}
Start-Process "http://$gw"
