# Fase 2: bloques 97, 99 y 77 de la guia, LITERALES (extraidos a bloques/), en una
# consola normal sobre el perfil ficticio "PRUEBA GUIA". Solo cambian las
# lineas marcadas "# <- " por el nombre del ficticio. Comprueba la huella de los
# perfiles reales antes y despues. Resultado: resultados/privilegios-wifi-bloques.json
$ErrorActionPreference = 'Continue'
$raiz = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$nombre = 'PRUEBA GUIA'
$r = [ordered]@{ Fecha = (Get-Date).ToString('s'); Version = $PSVersionTable.PSVersion.ToString()
    Elevado = (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) }
function Get-Perfiles {
    $c = Join-Path $env:TEMP ('h-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $c | Out-Null
    Push-Location -Path $c; netsh wlan export profile | Out-Null; Pop-Location
    $l = Get-ChildItem -Path $c -Filter '*.xml' | ForEach-Object { $x = New-Object System.Xml.XmlDocument; $x.Load($_.FullName); $x }
    Remove-Item -Path $c -Recurse -Force; $l
}
function Get-Huella {
    $t = (Get-Perfiles | Where-Object { $_.WLANProfile.name -ne $nombre } | ForEach-Object { $_.OuterXml } | Sort-Object) -join "`n"
    $s = [Security.Cryptography.SHA256]::Create()
    [BitConverter]::ToString($s.ComputeHash([Text.Encoding]::UTF8.GetBytes($t))).Replace('-', '')
}
function Get-Ficticio {
    $p = Get-Perfiles | Where-Object { $_.WLANProfile.name -eq $nombre } | Select-Object -First 1
    if (-not $p) { return 'NO EXISTE' }
    $m = $p.WLANProfile.MacRandomization
    "modo=$($p.WLANProfile.connectionMode); aleatorizacion=" + $(if ($m) { "enable=$($m.enableRandomization) seed=$([bool]$m.randomizationSeed)" } else { 'sin elemento' })
}
$h0 = Get-Huella
$r.RealesAbiertosAutomaticos = @(Get-Perfiles | Where-Object { $_.WLANProfile.name -ne $nombre -and $_.WLANProfile.connectionMode -eq 'auto' -and $_.WLANProfile.MSM.security.authEncryption.authentication -eq 'open' }).Count
if ($r.RealesAbiertosAutomaticos) { 'Hay perfiles reales abiertos y automaticos: no se ejecuta.'; return }

$xml = "<?xml version=`"1.0`"?><WLANProfile xmlns=`"http://www.microsoft.com/networking/WLAN/profile/v1`"><name>$nombre</name><SSIDConfig><SSID><name>$nombre</name></SSID></SSIDConfig><connectionType>ESS</connectionType><connectionMode>auto</connectionMode><MSM><security><authEncryption><authentication>open</authentication><encryption>none</encryption><useOneX>false</useOneX></authEncryption></security></MSM></WLANProfile>"
$fx = Join-Path $env:TEMP 'prueba-guia-perfil.xml'
[IO.File]::WriteAllText($fx, $xml, (New-Object Text.UTF8Encoding $false))
$r.CrearSinElevar = (netsh wlan add profile filename="$fx" user=all) -join ' '
$r.CrearCodigo = $LASTEXITCODE
Remove-Item $fx
$r.Inicial = Get-Ficticio
if ($r.Inicial -eq 'NO EXISTE') { $r | ConvertTo-Json; return }

function Invoke-Bloque([string]$patron, [hashtable]$cambios) {
    $f = Get-ChildItem (Join-Path $raiz 'build\bloques') | Where-Object Name -match $patron | Select-Object -First 1
    $codigo = [IO.File]::ReadAllText($f.FullName)
    foreach ($k in $cambios.Keys) { $codigo = $codigo.Replace($k, $cambios[$k]) }
    $sal = & ([scriptblock]::Create($codigo)) 2>&1
    [pscustomobject]@{ Archivo = $f.Name; Codigo = $LASTEXITCODE; Salida = (@($sal) | ForEach-Object { "$_" } | Where-Object { $_.Trim() }) -join ' | ' }
}
$b97 = Invoke-Bloque '^b097_' @{}
$r.B097 = $b97; $r.B097_Despues = Get-Ficticio
$b99 = Invoke-Bloque '^b099_' @{ "'Red del aeropuerto'" = "'$nombre'" }
$r.B099 = $b99; $r.B099_Despues = Get-Ficticio
$b77 = Invoke-Bloque '^b077_' @{ 'name="Red antigua"' = "name=`"$nombre`"" }
$r.B077 = $b77; $r.B077_Despues = Get-Ficticio
$r.PerfilesRealesIntactos = (Get-Huella) -eq $h0
$r | ConvertTo-Json -Depth 4 | Set-Content -Path (Join-Path $raiz 'docs\verificacion\resultados\privilegios-wifi-bloques.json') -Encoding UTF8
$r | ConvertTo-Json -Depth 4
