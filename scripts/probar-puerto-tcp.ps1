# Función Test-PuertoTcp con tiempo de espera configurable
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 8.2)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

function Test-PuertoTcp ([string]$Equipo, [int]$Puerto, [int]$Ms = 1000) {
    $c = New-Object System.Net.Sockets.TcpClient
    try {
        return ($c.ConnectAsync($Equipo, $Puerto).Wait($Ms) -and $c.Connected)
    } catch { return $false } finally { $c.Close() }
}
Test-PuertoTcp 'www.microsoft.com' 443
1..1024 | Where-Object { Test-PuertoTcp '192.168.1.1' $_ 100 } # tarda 1-2 min
