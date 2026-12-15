# Comprobar la MAC de la puerta de enlace y buscar MAC duplicadas
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 7.5)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

$gw = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' |
    Sort-Object { $_.RouteMetric + $_.InterfaceMetric } |
    Select-Object -First 1).NextHop
$vecinos = @(Get-NetNeighbor -AddressFamily IPv4 |
    Where-Object { $_.State -in 'Reachable', 'Stale', 'Delay', 'Probe' })
$vecinos | Where-Object IPAddress -eq $gw |
    Select-Object IPAddress, LinkLayerAddress, State | Format-Table -AutoSize
$vecinos | Group-Object LinkLayerAddress | Where-Object Count -gt 1 |
    ForEach-Object {
        [pscustomobject]@{
            MAC = $_.Name
            IPs = ($_.Group.IPAddress -join ', ')
        }
    } | Format-Table -AutoSize
