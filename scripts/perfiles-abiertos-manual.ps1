# Pasar a conexión manual todos los perfiles abiertos
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 9.6)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

$carpeta = Join-Path $env:TEMP ('perfiles-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $carpeta | Out-Null
try {
    Push-Location -Path $carpeta
    try {
        netsh wlan export profile | Out-Null
    } finally { Pop-Location }
    Get-ChildItem -Path $carpeta -Filter '*.xml' | ForEach-Object {
        $x = New-Object System.Xml.XmlDocument
        $x.Load($_.FullName)
        $p = $x.WLANProfile
        $aut = $p.MSM.security.authEncryption.authentication
        if ($aut -eq 'open' -and $p.connectionMode -eq 'auto') {
            $n = $p.name
            "Pasando a manual: $n"
            netsh wlan set profileparameter name="$n" connectionmode=manual
        }
    }
} finally {
    Remove-Item -Path $carpeta -Recurse -Force -ErrorAction Ignore
}
