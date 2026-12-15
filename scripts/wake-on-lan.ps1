# Enviar un paquete mágico Wake-on-LAN
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 8.8)
# Privilegios: Consola normal (Usuario)
# Nota: revise los valores marcados con "# <-" antes de ejecutar este script.
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

$mac = '00-11-22-33-44-55' # <- MAC del equipo que quiere encender
$bytes = $mac -split '[:-]' | ForEach-Object { [Convert]::ToByte($_, 16) }
$paquete = [byte[]]((,0xFF * 6) + ($bytes * 16))
$udp = New-Object System.Net.Sockets.UdpClient
$udp.EnableBroadcast = $true
[void]$udp.Send($paquete, $paquete.Length, '255.255.255.255', 9)
$udp.Close()
