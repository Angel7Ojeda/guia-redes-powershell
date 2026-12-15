# Listar todas las redes Wi-Fi guardadas con su clave
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 8.5)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

$carpeta = Join-Path $env:TEMP ('wifi-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $carpeta | Out-Null
try {
    Push-Location -Path $carpeta
    try {
        netsh wlan export profile key=clear | Out-Null
    } finally { Pop-Location }
    Get-ChildItem -Path $carpeta -Filter '*.xml' | ForEach-Object {
        $x = New-Object System.Xml.XmlDocument
        $x.Load($_.FullName)
        $s = $x.WLANProfile.MSM.security
        [pscustomobject]@{
            Red = $x.WLANProfile.SSIDConfig.SSID.name
            Autenticacion = $s.authEncryption.authentication
            Clave = $s.sharedKey.keyMaterial
        }
    } | Format-Table -AutoSize
} finally {
    Remove-Item -Path $carpeta -Recurse -Force -ErrorAction Ignore
}
