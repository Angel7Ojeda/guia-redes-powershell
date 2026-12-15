# Paso 2 (más tarde): comparar con la situación actual
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 5.3)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

$base = Join-Path $env:USERPROFILE 'vecinos-referencia.csv'
$antes = Import-Csv -Path $base
$ahora = Get-NetNeighbor -AddressFamily IPv4 -State Reachable, Stale |
    Select-Object IPAddress, LinkLayerAddress
$cmp = @{ ReferenceObject = $antes; DifferenceObject = $ahora }
Compare-Object @cmp -Property LinkLayerAddress -PassThru |
    Select-Object IPAddress, LinkLayerAddress, @{ n = 'Cambio'; e = {
        if ($_.SideIndicator -eq '=>') { 'Nuevo' } else { 'Ausente' } } }
