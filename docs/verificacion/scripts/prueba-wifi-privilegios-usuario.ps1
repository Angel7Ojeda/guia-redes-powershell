# Fase 2, parte de usuario estandar. Se ejecuta en una consola normal mientras
# prueba-wifi-privilegios.ps1 espera en la consola de Administrador.
#  - Bloque 96: la auditoria clasifica el perfil ficticio como ALTO.
#  - Bloques 97, 99 y 77 sin elevar sobre el perfil ficticio (se espera denegacion).
#  - powercfg /setacvalueindex y /setdcvalueindex sin elevar: primero escribe el
#    MISMO valor que ya tiene (no cambia nada); con -CambioReal ademas cambia el
#    valor de bateria, lo comprueba y restaura el original.
# Resultado: resultados/privilegios-wifi-usuario.json; al final crea el testigo.
param([switch]$CambioReal)
$ErrorActionPreference = 'Continue'
$raiz = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$dirRes = Join-Path $raiz 'docs\verificacion\resultados'
$nombre = 'PRUEBA GUIA'
$r = [ordered]@{ Fecha = (Get-Date).ToString('s'); Version = $PSVersionTable.PSVersion.ToString()
    Elevado = (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) }
function Get-Modo {
    $c = Join-Path $env:TEMP ('fict-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $c | Out-Null
    Push-Location -Path $c; netsh wlan export profile name="$nombre" | Out-Null; Pop-Location
    $f = Get-ChildItem -Path $c -Filter '*.xml' | Select-Object -First 1
    $m = if ($f) { $x = New-Object System.Xml.XmlDocument; $x.Load($f.FullName); $x.WLANProfile.connectionMode } else { 'NO EXISTE' }
    Remove-Item -Path $c -Recurse -Force; $m
}
$r.ModoInicial = Get-Modo

# Bloque 96 (logica identica): clasificacion del perfil ficticio
$carpeta = Join-Path $env:TEMP ('perfiles-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $carpeta | Out-Null
Push-Location -Path $carpeta; netsh wlan export profile | Out-Null; Pop-Location
$r.B096_RiesgoFicticio = Get-ChildItem -Path $carpeta -Filter '*.xml' | ForEach-Object {
    $x = New-Object System.Xml.XmlDocument; $x.Load($_.FullName); $p = $x.WLANProfile
    $aut = $p.MSM.security.authEncryption.authentication
    if ($p.name -eq $nombre) {
        if ($aut -eq 'open' -and $p.connectionMode -eq 'auto') { 'ALTO: abierta y automatica' }
        elseif ($aut -match '^(shared|WPA|WPAPSK)$') { 'ALTO: seguridad obsoleta' }
        elseif ($aut -eq 'open') { 'Medio: abierta' }
        elseif ($aut -eq 'WPA2PSK') { 'Bajo: pase a WPA3 si el router lo admite' }
    }
}
Remove-Item -Path $carpeta -Recurse -Force

# Bloques de administrador ejecutados sin elevar
$r.B097_Salida = (netsh wlan set profileparameter name="$nombre" connectionmode=manual) -join ' '
$r.B097_Codigo = $LASTEXITCODE
$r.B097_ModoDespues = Get-Modo
if ($r.B097_ModoDespues -eq 'manual') { netsh wlan set profileparameter name="$nombre" connectionmode=auto | Out-Null; $r.B097_Revertido = Get-Modo }
$r.B099_Salida = (netsh wlan set profileparameter name="$nombre" randomization=daily) -join ' '
$r.B099_Codigo = $LASTEXITCODE
$s77 = netsh --% wlan delete profile name="PRUEBA GUIA"
$r.B077_Codigo = $LASTEXITCODE
$r.B077_Salida = $s77 -join ' '
$r.B077_ModoDespues = Get-Modo

# powercfg (bloque 93): valores actuales, escritura del mismo valor y, si se pide, cambio real
$grupo = '19cbb8fa-5279-450e-9fac-8a3d5fedd0c1'
$ajuste = '12bbebe6-58d6-4636-95bb-3217ef867c1a'
function Get-Indices {
    $h = @(powercfg /query SCHEME_CURRENT $grupo $ajuste | Select-String -Pattern '0x[0-9a-fA-F]{8}\s*$' |
        ForEach-Object { [Convert]::ToInt32(($_.Line -replace '.*0x', ''), 16) })
    # las dos ultimas lineas con valor son AC y DC (en ese orden)
    [pscustomobject]@{ AC = $h[-2]; DC = $h[-1] }
}
$ini = Get-Indices
$r.Powercfg_Inicial = $ini
$r.Powercfg_MismoAC = (powercfg /setacvalueindex SCHEME_CURRENT $grupo $ajuste $ini.AC) -join ' '
$r.Powercfg_MismoAC_Codigo = $LASTEXITCODE
$r.Powercfg_MismoDC = (powercfg /setdcvalueindex SCHEME_CURRENT $grupo $ajuste $ini.DC) -join ' '
$r.Powercfg_MismoDC_Codigo = $LASTEXITCODE
$r.Powercfg_TrasMismo = Get-Indices
if ($CambioReal) {
    $otro = if ($ini.DC -eq 0) { 1 } else { 0 }
    $r.Powercfg_CambioDC = (powercfg /setdcvalueindex SCHEME_CURRENT $grupo $ajuste $otro) -join ' '
    $r.Powercfg_CambioDC_Codigo = $LASTEXITCODE
    $r.Powercfg_TrasCambio = Get-Indices
    $r.Powercfg_CambioEfectivo = $r.Powercfg_TrasCambio.DC -eq $otro
    powercfg /setdcvalueindex SCHEME_CURRENT $grupo $ajuste $ini.DC | Out-Null
    $r.Powercfg_Restaurado = Get-Indices
}
$r.Powercfg_IgualQueAlInicio = ((Get-Indices).AC -eq $ini.AC) -and ((Get-Indices).DC -eq $ini.DC)

$r | ConvertTo-Json -Depth 4 | Set-Content -Path (Join-Path $dirRes 'privilegios-wifi-usuario.json') -Encoding UTF8
New-Item -ItemType File -Path (Join-Path $dirRes 'privilegios-wifi-usuario.listo') -Force | Out-Null
$r | ConvertTo-Json -Depth 4
