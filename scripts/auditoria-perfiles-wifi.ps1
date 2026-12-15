# Auditoría de seguridad de los perfiles Wi-Fi guardados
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
        $cif = $p.MSM.security.authEncryption.encryption
        $nivel = 3
        $riesgo = 'Correcta'
        if ($aut -match '^(shared|WPA|WPAPSK)$' -or $cif -in 'WEP', 'TKIP') {
            $nivel = 0; $riesgo = 'ALTO: seguridad obsoleta'
        } elseif ($aut -eq 'open' -and $p.connectionMode -eq 'auto') {
            $nivel = 0; $riesgo = 'ALTO: abierta y automatica'
        } elseif ($aut -eq 'open') {
            $nivel = 1; $riesgo = 'Medio: abierta'
        } elseif ($aut -eq 'WPA2PSK') {
            $nivel = 2; $riesgo = 'Bajo: pase a WPA3 si el router lo admite'
        }
        [pscustomobject]@{
            Nivel = $nivel
            Perfil = $p.name
            Seguridad = $aut
            Cifrado = $cif
            Conexion = $p.connectionMode
            Riesgo = $riesgo
        }
    } | Sort-Object Nivel, Perfil |
        Format-Table Perfil, Seguridad, Cifrado, Conexion, Riesgo -AutoSize
} finally {
    Remove-Item -Path $carpeta -Recurse -Force -ErrorAction Ignore
}
