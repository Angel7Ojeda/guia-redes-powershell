# Función Get-TipoMac y clasificación de los vecinos
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 6.4)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

function Get-TipoMac ([string]$Mac) {
    $hex = $Mac -replace '[^0-9A-Fa-f]', ''
    if ($hex.Length -lt 2 -or $hex -match '^0+$') { return 'Desconocida' }
    $o = [Convert]::ToInt32($hex.Substring(0, 2), 16)
    if ($o -band 1) { return 'Multidifusion' }
    if ($o -band 2) { return 'Aleatoria o local' }
    return 'Global (de fabrica)'
}
$indice = (Get-NetIPConfiguration |
    Where-Object { $_.IPv4DefaultGateway -and $_.NetAdapter.Status -eq 'Up' } |
    Select-Object -First 1).InterfaceIndex
Get-NetNeighbor -AddressFamily IPv4 -InterfaceIndex $indice |
    Where-Object { $_.State -in 'Reachable', 'Stale', 'Delay', 'Probe' } |
    Select-Object IPAddress, LinkLayerAddress, State,
        @{ n = 'TipoMAC'; e = { Get-TipoMac $_.LinkLayerAddress } } |
    Format-Table -AutoSize
