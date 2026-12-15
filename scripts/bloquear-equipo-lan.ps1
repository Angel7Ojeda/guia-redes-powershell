# Bloquear toda comunicación entre este PC y un equipo de la LAN
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 7.4)
# Privilegios: Consola de Administrador
# Nota: revise los valores marcados con "# <-" antes de ejecutar este script.
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

Get-NetFirewallProfile | Format-Table Name, Enabled -AutoSize
$equipo = '192.168.1.50' # <- IP del equipo a bloquear
$regla = @{
    DisplayName = "Bloqueo LAN $equipo"
    RemoteAddress = $equipo
    Action = 'Block'
    Profile = 'Any'
    Group = 'Bloqueos LAN'
}
New-NetFirewallRule @regla -Direction Inbound | Out-Null
New-NetFirewallRule @regla -Direction Outbound | Out-Null
Get-NetFirewallRule -Group 'Bloqueos LAN' |
    Format-Table DisplayName, Direction, Action, Enabled -AutoSize
