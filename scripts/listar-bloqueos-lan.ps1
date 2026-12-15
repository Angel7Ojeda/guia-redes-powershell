# Listar las reglas de bloqueo con sus direcciones
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 7.4)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

Get-NetFirewallRule -Group 'Bloqueos LAN' | ForEach-Object {
    [pscustomobject]@{
        Regla = $_.DisplayName
        Direccion = $_.Direction
        Activa = $_.Enabled
        Remota = ($_ | Get-NetFirewallAddressFilter).RemoteAddress -join ', '
    }
} | Format-Table -AutoSize
