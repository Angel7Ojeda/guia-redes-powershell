# Ficha de la interfaz principal
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 4.1)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

$cfg = Get-NetIPConfiguration |
    Where-Object { $_.IPv4DefaultGateway -and $_.NetAdapter.Status -eq 'Up' } |
    Select-Object -First 1
if (-not $cfg) { throw 'No hay interfaz conectada con puerta de enlace.' }
$dir = $cfg.IPv4Address | Select-Object -First 1
$dns = $cfg.DNSServer | Where-Object AddressFamily -eq 2 # 2 = IPv4
[pscustomobject]@{
    Interfaz = $cfg.InterfaceAlias
    IPv4 = $dir.IPAddress
    Prefijo = $dir.PrefixLength
    PuertaEnlace = ($cfg.IPv4DefaultGateway | Select-Object -First 1).NextHop
    DNS = $dns.ServerAddresses -join ', '
    MAC = $cfg.NetAdapter.MacAddress
}
