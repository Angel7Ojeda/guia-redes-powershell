# Función Get-NombreEquipo y su aplicación a todos los vecinos
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 6.1)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

$cfg = Get-NetIPConfiguration |
    Where-Object { $_.IPv4DefaultGateway -and $_.NetAdapter.Status -eq 'Up' } |
    Select-Object -First 1
$gw = ($cfg.IPv4DefaultGateway | Select-Object -First 1).NextHop
function Get-NombreEquipo ([string]$Ip, [string]$Servidor = $gw) {
    $opc = @{
        Name = $Ip; Type = 'PTR'; QuickTimeout = $true; ErrorAction = 'Ignore'
    }
    if ($Servidor) { $opc['Server'] = $Servidor }
    $r = Resolve-DnsName @opc |
        Where-Object Type -eq 'PTR' | Select-Object -First 1
    if ($r) { return $r.NameHost }
    try {
        $h = [System.Net.Dns]::GetHostEntry($Ip).HostName
        if ($h -ne $Ip) { return $h }
    } catch { }
    $nb = nbtstat -A $Ip 2>$null | Select-String '<00>\s+(UNIQUE|.?nico)' |
        Select-Object -First 1
    if ($nb -and $nb.Line -match '^\s*(\S+)\s+<00>') { return $Matches[1] }
    return $null
}
Get-NetNeighbor -AddressFamily IPv4 -InterfaceIndex $cfg.InterfaceIndex |
    Where-Object { $_.State -in 'Reachable', 'Stale', 'Delay', 'Probe' } |
    Select-Object IPAddress, LinkLayerAddress,
        @{ n = 'Nombre'; e = { Get-NombreEquipo $_.IPAddress } } |
    Format-Table -AutoSize
