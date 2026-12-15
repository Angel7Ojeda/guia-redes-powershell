# Paso 1: guardar la lista de referencia
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 5.3)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

$base = Join-Path $env:USERPROFILE 'vecinos-referencia.csv'
Get-NetNeighbor -AddressFamily IPv4 -State Reachable, Stale |
    Select-Object IPAddress, LinkLayerAddress |
    Export-Csv -Path $base -NoTypeInformation -Encoding UTF8
