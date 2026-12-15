# Estado de la configuracion que tocan los bloques de la fase 3, sin datos
# sensibles: booleanos, categorias, metricas y huellas (hash) en lugar de IP.
param([string]$Json)
function Get-Hash([string]$t) {
    # Huella HMAC-SHA256 con una clave aleatoria que solo existe en este equipo
    # (fuera del repositorio). Un hash simple de una IP se puede revertir por
    # fuerza bruta; con la clave, no. Las huellas solo sirven para comparar
    # estados en el mismo equipo y no deben publicarse.
    $dir = Join-Path $env:LOCALAPPDATA 'guia-redes-powershell'
    $f = Join-Path $dir 'huella.key'
    if (-not (Test-Path $f)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        $k = New-Object byte[] 32
        [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($k)
        [IO.File]::WriteAllBytes($f, $k)
    }
    $h = New-Object Security.Cryptography.HMACSHA256 (, [IO.File]::ReadAllBytes($f))
    [BitConverter]::ToString($h.ComputeHash([Text.Encoding]::UTF8.GetBytes($t))).Replace('-', '').Substring(0, 16)
}
$wifi = Get-NetAdapter -Physical | Where-Object { $_.PhysicalMediaType -match '802\.11' } | Select-Object -First 1
$e = [ordered]@{ Fecha = (Get-Date).ToString('s'); Version = $PSVersionTable.PSVersion.ToString() }
$e.Adaptadores = @(Get-NetAdapter | ForEach-Object { $etq = if ($_.HardwareInterface) { $_.Name } else { 'Adaptador virtual' }; "$etq [$($_.Status)] fisico=$($_.HardwareInterface)" })
$e.AliasWifi = $wifi.Name
# DNS: si la interfaz tiene servidores fijos en el registro (NameServer) o los recibe por DHCP
$reg = Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\$($wifi.InterfaceGuid)" -ErrorAction Ignore
$e.DnsFijos = [bool]$reg.NameServer
$dns = (Get-DnsClientServerAddress -InterfaceIndex $wifi.ifIndex -AddressFamily IPv4).ServerAddresses
$e.DnsNumero = @($dns).Count
$e.DnsHuella = Get-Hash ($dns -join ',')
$e.DnsSonLosDePrueba = (($dns -join ',') -eq '1.1.1.1,9.9.9.9')
$e.DnsIPv6Huella = Get-Hash ((Get-DnsClientServerAddress -InterfaceIndex $wifi.ifIndex -AddressFamily IPv6).ServerAddresses -join ',')
# Perfil de red
$e.Perfil = (Get-NetConnectionProfile -InterfaceIndex $wifi.ifIndex -ErrorAction Ignore).NetworkCategory.ToString()
# Metricas
$e.Metricas = @(Get-NetIPInterface -AddressFamily IPv4 | Where-Object { $_.InterfaceAlias -notmatch 'Loopback' } |
    Sort-Object InterfaceAlias | ForEach-Object { "$($_.InterfaceAlias): metrica=$($_.InterfaceMetric) auto=$($_.AutomaticMetric) estado=$($_.ConnectionState)" })
# DHCP y direccion (solo huella)
$ip = Get-NetIPAddress -InterfaceIndex $wifi.ifIndex -AddressFamily IPv4 -ErrorAction Ignore | Select-Object -First 1
$e.Dhcp = (Get-NetIPInterface -InterfaceIndex $wifi.ifIndex -AddressFamily IPv4).Dhcp.ToString()
$e.IPOrigen = "$($ip.PrefixOrigin)"
$e.IPHuella = Get-Hash "$($ip.IPAddress)/$($ip.PrefixLength)"
$e.PuertaHuella = Get-Hash ((Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction Ignore | Sort-Object RouteMetric | Select-Object -First 1).NextHop)
$e.AdaptadorWifiEstado = "$((Get-NetAdapter -Name $wifi.Name).Status)"
# Energia del adaptador Wi-Fi
$h = @(powercfg /query SCHEME_CURRENT 19cbb8fa-5279-450e-9fac-8a3d5fedd0c1 12bbebe6-58d6-4636-95bb-3217ef867c1a |
    Select-String -Pattern '0x[0-9a-fA-F]{8}\s*$' | ForEach-Object { [Convert]::ToInt32(($_.Line -replace '.*0x', ''), 16) })
$e.PowercfgAC = $h[-2]; $e.PowercfgDC = $h[-1]
$e.PlanActivoHuella = Get-Hash ((powercfg /getactivescheme) -join '')
# Conectividad
$e.InternetPing = Test-Connection -ComputerName 1.1.1.1 -Count 1 -Quiet
$e.ResolucionDNS = [bool](Resolve-DnsName -Name www.wikipedia.org -Type A -ErrorAction Ignore)
$t = $e | ConvertTo-Json -Depth 3
if ($Json) { $t | Set-Content -Path $Json -Encoding UTF8 }
$t
