# Descargar la lista de prefijos del IEEE (una sola vez)
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 6.3)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$oui = Join-Path $env:USERPROFILE 'oui.csv'
$url = 'https://standards-oui.ieee.org/oui/oui.csv'
$agente = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
    '(KHTML, like Gecko) Chrome/131.0 Safari/537.36' -join ' '
Invoke-WebRequest -Uri $url -OutFile $oui -UseBasicParsing -UserAgent $agente
