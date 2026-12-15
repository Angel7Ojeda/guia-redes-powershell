# Fase 2: etiquetas de privilegio de los bloques de perfiles Wi-Fi (95-99, 77)
# sobre un perfil abierto ficticio "PRUEBA GUIA". Se lanza en una consola de
# Administrador. Pasos:
#   1. Guarda una huella (hash) de todos los perfiles reales, sin claves.
#   2. Crea el perfil ficticio (abierto, conexion automatica, todos los usuarios).
#   3. Espera a que se ejecute la parte de usuario estandar (archivo testigo).
#   4. Ejecuta tal cual los bloques de administrador: pasar a manual los perfiles
#      abiertos, aleatorizacion diaria y borrado con --%.
#   5. Comprueba que el perfil ficticio ya no existe y que la huella de los
#      perfiles reales no ha cambiado.
# Resultado: resultados/privilegios-wifi-admin.json (sin nombres reales).
$ErrorActionPreference = 'Continue'
$elevado = (New-Object Security.Principal.WindowsPrincipal(
    [Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $elevado) { Write-Warning 'Ejecute este script en una consola de Administrador.'; return }
$raiz = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$dirRes = Join-Path $raiz 'docs\verificacion\resultados'
New-Item -ItemType Directory -Force -Path $dirRes | Out-Null
$testigo = Join-Path $dirRes 'privilegios-wifi-usuario.listo'
Remove-Item $testigo -ErrorAction Ignore
$nombre = 'PRUEBA GUIA'
$r = [ordered]@{ Fecha = (Get-Date).ToString('s'); Version = $PSVersionTable.PSVersion.ToString() }

function Get-Huella {
    # Hash de los perfiles reales (exportados SIN claves), excluido el ficticio
    $c = Join-Path $env:TEMP ('huella-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $c | Out-Null
    Push-Location -Path $c
    netsh wlan export profile | Out-Null
    Pop-Location
    $txt = Get-ChildItem -Path $c -Filter '*.xml' | ForEach-Object {
        $x = New-Object System.Xml.XmlDocument; $x.Load($_.FullName)
        if ($x.WLANProfile.name -ne $nombre) { $x.OuterXml }
    } | Sort-Object
    $n = @($txt).Count
    Remove-Item -Path $c -Recurse -Force
    $dirClave = Join-Path $env:LOCALAPPDATA 'guia-redes-powershell'
    $fClave = Join-Path $dirClave 'huella.key'
    if (-not (Test-Path $fClave)) {
        New-Item -ItemType Directory -Force -Path $dirClave | Out-Null
        $k = New-Object byte[] 32
        [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($k)
        [IO.File]::WriteAllBytes($fClave, $k)
    }
    $hmac = New-Object Security.Cryptography.HMACSHA256 (, [IO.File]::ReadAllBytes($fClave))
    $h = [BitConverter]::ToString($hmac.ComputeHash([Text.Encoding]::UTF8.GetBytes(($txt -join "`n")))).Replace('-', '')
    [pscustomobject]@{ Perfiles = $n; Hash = $h }
}
function Get-Ficticio {
    # Estado del perfil ficticio: existe, modo de conexion y aleatorizacion
    $c = Join-Path $env:TEMP ('fict-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $c | Out-Null
    Push-Location -Path $c
    netsh wlan export profile name="$nombre" | Out-Null
    Pop-Location
    $f = Get-ChildItem -Path $c -Filter '*.xml' | Select-Object -First 1
    $o = [ordered]@{ Existe = [bool]$f }
    if ($f) {
        $x = New-Object System.Xml.XmlDocument; $x.Load($f.FullName)
        $o.Conexion = $x.WLANProfile.connectionMode
        $o.Autenticacion = $x.WLANProfile.MSM.security.authEncryption.authentication
        $o.XmlAleatorizacion = if ($x.WLANProfile.MacRandomization) { $x.WLANProfile.MacRandomization.OuterXml -replace '<randomizationSeed>\d+</randomizationSeed>', '<randomizationSeed>N</randomizationSeed>' } else { $null }
    }
    Remove-Item -Path $c -Recurse -Force
    [pscustomobject]$o
}

# 1. Huella inicial y comprobacion de seguridad para el bloque 97
$r.HuellaAntes = Get-Huella
$c = Join-Path $env:TEMP ('abiertos-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $c | Out-Null
Push-Location -Path $c; netsh wlan export profile | Out-Null; Pop-Location
$r.RealesAbiertosAutomaticos = @(Get-ChildItem -Path $c -Filter '*.xml' | Where-Object {
    $x = New-Object System.Xml.XmlDocument; $x.Load($_.FullName)
    $x.WLANProfile.MSM.security.authEncryption.authentication -eq 'open' -and
    $x.WLANProfile.connectionMode -eq 'auto' -and $x.WLANProfile.name -ne $nombre }).Count
Remove-Item -Path $c -Recurse -Force
Write-Host "Perfiles reales: $($r.HuellaAntes.Perfiles). Abiertos y automaticos (reales): $($r.RealesAbiertosAutomaticos)"

# 2. Crear el perfil ficticio
$xml = @"
<?xml version="1.0"?>
<WLANProfile xmlns="http://www.microsoft.com/networking/WLAN/profile/v1">
    <name>$nombre</name>
    <SSIDConfig><SSID><name>$nombre</name></SSID></SSIDConfig>
    <connectionType>ESS</connectionType>
    <connectionMode>auto</connectionMode>
    <MSM><security><authEncryption>
        <authentication>open</authentication>
        <encryption>none</encryption>
        <useOneX>false</useOneX>
    </authEncryption></security></MSM>
</WLANProfile>
"@
$fx = Join-Path $env:TEMP 'prueba-guia-perfil.xml'
[IO.File]::WriteAllText($fx, $xml, (New-Object Text.UTF8Encoding $false))
$r.CrearSalida = (netsh wlan add profile filename="$fx" user=all) -join ' '
$r.CrearCodigo = $LASTEXITCODE
Remove-Item $fx
$r.FicticioCreado = Get-Ficticio
Write-Host "Perfil ficticio creado: $($r.FicticioCreado.Existe) (conexion $($r.FicticioCreado.Conexion))" -ForegroundColor Cyan
if (-not $r.FicticioCreado.Existe) { $r | ConvertTo-Json -Depth 5 | Set-Content (Join-Path $dirRes 'privilegios-wifi-admin.json') -Encoding UTF8; Write-Warning 'No se pudo crear el perfil.'; return }

# 3. Esperar a la parte de usuario estandar (maximo 15 minutos)
Write-Host 'Esperando a que se ejecute la parte de usuario estandar (no cierre esta ventana)...' -ForegroundColor Yellow
$limite = (Get-Date).AddMinutes(15)
while (-not (Test-Path $testigo) -and (Get-Date) -lt $limite) { Start-Sleep -Seconds 3 }
$r.ParteUsuarioCompletada = Test-Path $testigo
$r.FicticioTrasUsuario = Get-Ficticio
if ($r.FicticioTrasUsuario.Existe -and $r.FicticioTrasUsuario.Conexion -ne 'auto') {
    # si el usuario estandar pudo cambiarlo, se devuelve a automatico para probar el bloque 97
    netsh wlan set profileparameter name="$nombre" connectionmode=auto | Out-Null
}

# 4a. Bloque 97 tal cual (solo si el unico perfil abierto y automatico es el ficticio)
if ($r.RealesAbiertosAutomaticos -eq 0 -and $r.FicticioTrasUsuario.Existe) {
    $salida97 = & {
        $carpeta = Join-Path $env:TEMP ('perfiles-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $carpeta | Out-Null
        Push-Location -Path $carpeta
        netsh wlan export profile | Out-Null
        Pop-Location
        Get-ChildItem -Path $carpeta -Filter '*.xml' | ForEach-Object {
            $x = New-Object System.Xml.XmlDocument
            $x.Load($_.FullName)
            $p = $x.WLANProfile
            $aut = $p.MSM.security.authEncryption.authentication
            if ($aut -eq 'open' -and $p.connectionMode -eq 'auto') {
                "Pasando a manual: $($p.name)"
                netsh wlan set profileparameter name="$($p.name)" connectionmode=manual
            }
        }
        Remove-Item -Path $carpeta -Recurse -Force
    }
    $r.B097_LineasPasando = @($salida97 | Where-Object { $_ -like 'Pasando a manual:*' }).Count
    $r.B097_SoloFicticio = @($salida97 | Where-Object { $_ -like 'Pasando a manual:*' -and $_ -ne "Pasando a manual: $nombre" }).Count -eq 0
    $r.B097_MensajeNetsh = @($salida97 | Where-Object { $_ -and $_ -notlike 'Pasando a manual:*' }) -join ' '
    $r.B097_Despues = Get-Ficticio
} else { $r.B097 = 'NO EJECUTADO: hay perfiles reales abiertos y automaticos o falta el ficticio' }

# 4b. Bloque 99 con el perfil ficticio
$perfil = $nombre
$r.B099_Salida = (netsh wlan set profileparameter name="$perfil" randomization=daily) -join ' '
$r.B099_Codigo = $LASTEXITCODE
$r.B099_Despues = Get-Ficticio

# 4c. Bloque 77 (borrado con --%) con el nombre del perfil ficticio
$s77 = netsh --% wlan delete profile name="PRUEBA GUIA"
$r.B077_Codigo = $LASTEXITCODE
$r.B077_Salida = $s77 -join ' '
$r.FicticioFinal = Get-Ficticio

# 5. Huella final
$r.HuellaDespues = Get-Huella
$r.PerfilesRealesIntactos = $r.HuellaAntes.Hash -eq $r.HuellaDespues.Hash
Remove-Item $testigo -ErrorAction Ignore
$r | ConvertTo-Json -Depth 5 | Set-Content -Path (Join-Path $dirRes 'privilegios-wifi-admin.json') -Encoding UTF8
Write-Host "Perfil ficticio borrado: $(-not $r.FicticioFinal.Existe). Perfiles reales intactos: $($r.PerfilesRealesIntactos)" -ForegroundColor Cyan
Write-Host "Guardado en docs\verificacion\resultados\privilegios-wifi-admin.json" -ForegroundColor Cyan
