# Cargar la lista y consultar fabricantes (de una MAC o de todos los vecinos)
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 6.3)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

$tabla = @{}
Import-Csv -Path (Join-Path $env:USERPROFILE 'oui.csv') -Encoding UTF8 |
    ForEach-Object { $tabla[$_.Assignment] = $_.'Organization Name' }
function Get-Fabricante ([string]$Mac) {
    $hex = ($Mac -replace '[^0-9A-Fa-f]', '').ToUpper()
    if ($hex.Length -lt 6) { return $null }
    $tabla[$hex.Substring(0, 6)]
}
Get-Fabricante 'FC-FB-FB-01-FA-21'
$indice = (Get-NetIPConfiguration |
    Where-Object { $_.IPv4DefaultGateway -and $_.NetAdapter.Status -eq 'Up' } |
    Select-Object -First 1).InterfaceIndex
Get-NetNeighbor -AddressFamily IPv4 -InterfaceIndex $indice |
    Where-Object { $_.State -in 'Reachable', 'Stale', 'Delay', 'Probe' } |
    Select-Object IPAddress, LinkLayerAddress,
        @{ n = 'Fabricante'; e = { Get-Fabricante $_.LinkLayerAddress } } |
    Format-Table -AutoSize
