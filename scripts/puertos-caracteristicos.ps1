# Comprobación rápida de puertos característicos de un equipo
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 6.5)
# Privilegios: Consola normal (Usuario)
# Nota: revise los valores marcados con "# <-" antes de ejecutar este script.
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

$equipo = if ($args[0]) { $args[0] } else { '192.168.1.20' } # <- IP o argumento
$puertos = [ordered]@{
    22 = 'SSH'; 23 = 'Telnet'; 53 = 'DNS'; 80 = 'HTTP'; 443 = 'HTTPS'
    139 = 'NetBIOS'; 445 = 'SMB (Windows o NAS)'; 548 = 'AFP (Apple)'
    554 = 'RTSP (camara IP)'; 631 = 'IPP (impresora)'; 3389 = 'Escritorio remoto'
    5000 = 'UPnP o NAS'; 8008 = 'Chromecast o TV'; 8009 = 'Chromecast'
    8080 = 'HTTP alternativo'; 9100 = 'Impresion directa'; 62078 = 'iPhone o iPad'
}
$ensayos = @(foreach ($p in $puertos.GetEnumerator()) {
    $c = New-Object System.Net.Sockets.TcpClient
    [pscustomobject]@{
        Puerto = $p.Key; Desc = $p.Value; Cli = $c
        Tarea = $c.ConnectAsync($equipo, $p.Key)
    }
})
try {
    try {
        [void][Threading.Tasks.Task]::WaitAll(
            [Threading.Tasks.Task[]]@($ensayos.Tarea), 1000)
    } catch { }
    foreach ($e in $ensayos) {
        if ($e.Tarea.Status -eq 'RanToCompletion' -and $e.Cli.Connected) {
            '{0,-6} abierto {1}' -f $e.Puerto, $e.Desc
        }
    }
} finally {
    foreach ($e in $ensayos) { $e.Cli.Close() }
}
