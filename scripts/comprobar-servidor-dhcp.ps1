# Comprobar el servidor DHCP, la puerta de enlace y los DNS recibidos
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 7.5)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

$filtro = 'IPEnabled = True'
Get-CimInstance -ClassName Win32_NetworkAdapterConfiguration -Filter $filtro |
    Select-Object Description, DHCPEnabled, DHCPServer,
        @{ n = 'Puerta'; e = { $_.DefaultIPGateway -join ', ' } },
        @{ n = 'DNS'; e = { $_.DNSServerSearchOrder -join ', ' } } |
    Format-List
