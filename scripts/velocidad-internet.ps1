# Velocidad de bajada y de subida (25 MB)
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 9.3)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$abajo = 'https://speed.cloudflare.com/__down?bytes=25000000'
$bps = curl.exe -s -o NUL -w '%{speed_download}' $abajo
'Bajada: {0:N1} Mbit/s' -f ([double]$bps * 8 / 1e6)
$arriba = 'https://speed.cloudflare.com/__up'
$web = New-Object System.Net.WebClient
[void]$web.UploadData($arriba, 'POST', (New-Object byte[] 2000000)) # calentamiento
$datos = New-Object byte[] 25000000
$t = [Diagnostics.Stopwatch]::StartNew()
[void]$web.UploadData($arriba, 'POST', $datos)
$t.Stop()
'Subida: {0:N1} Mbit/s' -f ($datos.Length * 8 / 1e6 / $t.Elapsed.TotalSeconds)
