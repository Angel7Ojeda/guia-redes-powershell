# Comparar el tiempo de respuesta de varios servidores DNS
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 8.4)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

$nombre = 'www.wikipedia.org'
$servidores = @('1.1.1.1', '8.8.8.8', '9.9.9.9')
$servidores += Get-DnsClientServerAddress -AddressFamily IPv4 |
    Select-Object -ExpandProperty ServerAddresses
$opc = @{ DnsOnly = $true; NoHostsFile = $true }
$opc += @{ QuickTimeout = $true; ErrorAction = 'Ignore' }
foreach ($s in $servidores | Select-Object -Unique) {
    $t = Measure-Command { Resolve-DnsName -Name $nombre -Server $s @opc }
    '{0,-16} {1,8:N1} ms' -f $s, $t.TotalMilliseconds
}
