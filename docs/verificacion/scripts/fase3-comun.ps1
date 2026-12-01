# Funciones comunes de la fase 3 (se cargan con: . .\fase3-comun.ps1)
# Ejecutan lineas LITERALES de los bloques extraidos en bloques/ y describen el
# estado de la red solo con huellas, categorias y booleanos (nunca IP).
$script:Raiz = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$script:Wifi = Get-NetAdapter -Physical | Where-Object { $_.PhysicalMediaType -match '802\.11' } | Select-Object -First 1
$script:Grupo = '19cbb8fa-5279-450e-9fac-8a3d5fedd0c1'
$script:Ajuste = '12bbebe6-58d6-4636-95bb-3217ef867c1a'

function Get-Hash([string]$t) {
    # Huella HMAC-SHA256 con una clave aleatoria que solo existe en este equipo
    # (fuera del repositorio). Un hash simple de una IP se puede revertir por
    # fuerza bruta; con la clave, no. Las huellas solo sirven para comparar
    # estados en el mismo equipo y no deben publicarse.
    $dir = Join-Path $env:LOCALAPPDATA 'guia-redes-powershell'
    $f = Join-Path $dir 'huella.key'
    if (-not (Test-Path $f)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        $k = New-Object byte[] 32
        [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($k)
        [IO.File]::WriteAllBytes($f, $k)
    }
    $h = New-Object Security.Cryptography.HMACSHA256 (, [IO.File]::ReadAllBytes($f))
    [BitConverter]::ToString($h.ComputeHash([Text.Encoding]::UTF8.GetBytes($t))).Replace('-', '').Substring(0, 16)
}
function Test-Elevado {
    (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
}
function Get-Estado {
    $i = $script:Wifi.ifIndex
    $dns = (Get-DnsClientServerAddress -InterfaceIndex $i -AddressFamily IPv4 -ErrorAction Ignore).ServerAddresses
    $ipif = Get-NetIPInterface -InterfaceIndex $i -AddressFamily IPv4 -ErrorAction Ignore
    $ip = Get-NetIPAddress -InterfaceIndex $i -AddressFamily IPv4 -ErrorAction Ignore | Select-Object -First 1
    $h = @(powercfg /query SCHEME_CURRENT $script:Grupo $script:Ajuste | Select-String -Pattern '0x[0-9a-fA-F]{8}\s*$' |
        ForEach-Object { [Convert]::ToInt32(($_.Line -replace '.*0x', ''), 16) })
    [pscustomobject][ordered]@{
        DnsHuella = Get-Hash ($dns -join ',')
        DnsDePrueba = (($dns -join ',') -eq '1.1.1.1,9.9.9.9')
        Perfil = "$((Get-NetConnectionProfile -InterfaceIndex $i -ErrorAction Ignore).NetworkCategory)"
        Metrica = $ipif.InterfaceMetric
        MetricaAuto = "$($ipif.AutomaticMetric)"
        IPHuella = Get-Hash "$($ip.IPAddress)/$($ip.PrefixLength)"
        IPOrigen = "$($ip.PrefixOrigin)"
        PuertaHuella = Get-Hash ((Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction Ignore | Sort-Object RouteMetric | Select-Object -First 1).NextHop)
        Adaptador = "$((Get-NetAdapter -InterfaceIndex $i -ErrorAction Ignore).Status)"
        PowercfgAC = $h[-2]; PowercfgDC = $h[-1]
    }
}
function Compare-Estado($a, $b, [string[]]$campos) {
    @($campos | Where-Object { "$($a.$_)" -ne "$($b.$_)" })
}
function Invoke-Lineas([string]$patron, [int[]]$lineas, [hashtable]$cambios) {
    # Ejecuta las lineas indicadas (1 = primera) de un bloque extraido, con
    # sustituciones literales opcionales. Devuelve errores y si hubo denegacion.
    $f = Get-ChildItem (Join-Path $script:Raiz 'build\bloques') | Where-Object Name -match $patron | Select-Object -First 1
    $todas = [IO.File]::ReadAllLines($f.FullName)
    $codigo = ($lineas | ForEach-Object { $todas[$_ - 1] }) -join "`n"
    if ($cambios) { foreach ($k in $cambios.Keys) { $codigo = $codigo.Replace($k, $cambios[$k]) } }
    $global:LASTEXITCODE = 0
    $term = $null
    try { $sal = & ([scriptblock]::Create($codigo)) 2>&1 } catch { $term = $_ }
    $errs = @(@($sal) | Where-Object { $_ -is [Management.Automation.ErrorRecord] }) + @($term | Where-Object { $_ })
    $txt = (@($sal) | ForEach-Object { "$_" }) -join ' '
    $todo = $txt + ' ' + (($errs | ForEach-Object { "$_ $($_.CategoryInfo.Category) $($_.FullyQualifiedErrorId)" }) -join ' ')
    [pscustomobject][ordered]@{
        Bloque = $f.Name; Lineas = ($lineas -join ',')
        Errores = @($errs | ForEach-Object { $m = "$_".Trim(); if ($m.Length -gt 200) { $m.Substring(0, 200) } else { $m } })
        IdError = @($errs | ForEach-Object { $_.FullyQualifiedErrorId } | Select-Object -Unique)
        CodigoSalida = $global:LASTEXITCODE
        Denegado = $todo -match '(?i)acceso denegado|access is denied|elevaci|PermissionDenied|0x80070005|UnauthorizedAccess'
    }
}
function Wait-Conexion([int]$Segundos = 90) {
    # Espera a que el Wi-Fi este Up, con puerta de enlace y salida a Internet
    $t = [Diagnostics.Stopwatch]::StartNew()
    while ($t.Elapsed.TotalSeconds -lt $Segundos) {
        $up = (Get-NetAdapter -InterfaceIndex $script:Wifi.ifIndex -ErrorAction Ignore).Status -eq 'Up'
        $gw = [bool](Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction Ignore)
        if ($up -and $gw -and (Test-Connection -ComputerName 1.1.1.1 -Count 1 -Quiet)) { return [math]::Round($t.Elapsed.TotalSeconds, 1) }
        Start-Sleep -Seconds 2
    }
    return $null
}
