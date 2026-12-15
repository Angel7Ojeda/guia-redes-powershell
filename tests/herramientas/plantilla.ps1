# =====================================================================
# pruebas-guia-red.ps1 - Banco de pruebas de la guia de redes con PowerShell
#
# Ejecuta, uno por uno, los bloques de la guia en procesos separados de
# Windows PowerShell 5.1 y, si esta instalado, de PowerShell 7.
#  - No cambia la configuracion de red del equipo. Los bloques que la
#    cambian (DNS, perfil, metricas, DHCP, reinicios) no se ejecutan.
#  - El firewall y las rutas se prueban con direcciones de documentacion
#    (192.0.2.50 y 198.51.100.0/24) y se borran al terminar cada prueba.
#  - No guarda la salida de las ordenes (que puede contener IP, MAC, claves
#    Wi-Fi o la cache DNS): solo si hubo errores, cuantas lineas se
#    obtuvieron y si se cumplio una comprobacion. Sustituye su usuario,
#    nombre de equipo, IP local y puerta de enlace en los mensajes.
#
# Resultado: resultados-usuario.json y resultados-admin.json, junto a
# este script. Al final pregunta si desea ejecutar la fase de
# administrador (Windows pedira confirmacion). Con -Rapido omite los
# bloques mas lentos (pathping y barrido secuencial de 1024 puertos).
# =====================================================================
param([switch]$Admin, [switch]$Rapido)

$ErrorActionPreference = 'Continue'
$banco = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('__BANCO__')) | ConvertFrom-Json

function Texto64([string]$b) { [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($b)) }
function Guardar([string]$ruta, [string]$texto) {
    [IO.File]::WriteAllText($ruta, $texto, (New-Object Text.UTF8Encoding $true))
}

# --- Entorno
$yo = [Security.Principal.WindowsIdentity]::GetCurrent()
$elevado = (New-Object Security.Principal.WindowsPrincipal($yo)).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if ($Admin -and -not $elevado) { Write-Warning 'La fase de administrador necesita una consola elevada.'; return }
if (-not $Admin -and $elevado) {
    Write-Warning 'Esta consola es de Administrador. Para probar los bloques de usuario estandar, abra una consola normal.'
    Read-Host 'Pulse Intro para salir'; return
}
$fase = if ($Admin) { 'admin' } else { 'usuario' }
$carpetaScript = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }

$cfg = Get-NetIPConfiguration |
    Where-Object { $_.IPv4DefaultGateway -and $_.NetAdapter.Status -eq 'Up' } |
    Select-Object -First 1
if (-not $cfg) { Write-Warning 'No hay ninguna interfaz conectada con puerta de enlace.'; Read-Host 'Intro para salir'; return }
$gw = ($cfg.IPv4DefaultGateway | Select-Object -First 1).NextHop
$ipLocal = ($cfg.IPv4Address | Select-Object -First 1).IPAddress
$alias = $cfg.InterfaceAlias
$tmp = Join-Path $env:TEMP ('pruebas-guia-red-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $tmp, (Join-Path $tmp 'inv') -Force | Out-Null

function Tokens([string]$t) {
    $t.Replace('__GW__', $gw).Replace('__IF__', $alias).Replace('__TMP__', $tmp)
}
function Anonimo([string]$t) {
    if (-not $t) { return $t }
    foreach ($p in @(@($env:USERNAME, 'USUARIO'), @($env:COMPUTERNAME, 'EQUIPO'), @($ipLocal, 'IP_LOCAL'), @($gw, 'GW'), @($tmp, 'TMP'))) {
        if ($p[0]) { $t = [regex]::Replace($t, [regex]::Escape($p[0]), $p[1], 'IgnoreCase') }
    }
    $t
}

# Script ligero para B008 y B010 (prueban la invocacion de un .ps1 sin repetir
# el inventario completo 4 veces extra; el inventario real se prueba en su bloque)
Guardar (Join-Path $tmp 'inv\inventario-red.ps1') (Tokens "Set-Content -Path '__TMP__\inventario-red.csv' -Value 'IP' -Encoding UTF8`r`nexit 0`r`n")

# --- Proceso hijo que ejecuta un bloque y resume su resultado
$runner = @'
param([string]$Bloque, [string]$Json, [string]$Prep, [string]$Check)
$__r = [ordered]@{ Errores = @(); Terminante = $null; Lineas = 0; CodigoSalida = $null
    Comprobacion = $null; Denegado = $false; AvisoUbicacion = $false; Prep = $null; Version = $PSVersionTable.PSVersion.ToString() }
$rs = [runspacefactory]::CreateRunspace()
try { $rs.ApartmentState = 'STA'; $rs.ThreadOptions = 'ReuseThread' } catch { }
$rs.Open()
function Invocar([string]$codigo) {
    $ps = [powershell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript($codigo)
    $out = New-Object 'System.Management.Automation.PSDataCollection[psobject]'
    $term = $null
    try { [void]$ps.Invoke($null, $out) } catch {
        $ex = $_.Exception
        while ($ex.InnerException -and $ex -is [System.Management.Automation.MethodInvocationException]) { $ex = $ex.InnerException }
        $term = $ex.Message
        if ($ex -is [System.Management.Automation.IContainsErrorRecord]) { $term += ' [' + $ex.ErrorRecord.FullyQualifiedErrorId + ']' }
    }
    $info = @($ps.Streams.Information | ForEach-Object { "$($_.MessageData)" })
    [pscustomobject]@{ Salida = $out; Errores = @($ps.Streams.Error); Info = $info; Terminante = $term }
}
if ($Prep) { $x = Invocar ([IO.File]::ReadAllText($Prep)); if ($x.Terminante -or $x.Errores.Count) { $__r.Prep = "$($x.Terminante) $($x.Errores -join ' ')" } }
$res = Invocar ([IO.File]::ReadAllText($Bloque))
$__r.Terminante = $res.Terminante
$__r.CodigoSalida = $rs.SessionStateProxy.GetVariable('LASTEXITCODE')
$__txt = (($res.Salida | Out-String -Width 300) + "`n" + ($res.Info -join "`n"))
$__r.Lineas = @($__txt -split "`r?`n" | Where-Object { $_.Trim() }).Count
$__r.Errores = @($res.Errores | Select-Object -First 6 | ForEach-Object {
    $m = $_.ToString(); if ($m.Length -gt 400) { $m = $m.Substring(0, 400) }
    [ordered]@{ Mensaje = $m; Id = $_.FullyQualifiedErrorId; Categoria = "$($_.CategoryInfo.Category)" } })
$__todo = $__txt + ' ' + (($res.Errores | ForEach-Object { $_.ToString() + ' ' + $_.CategoryInfo.Category }) -join ' ') + ' ' + $__r.Terminante
$__r.Denegado = $__todo -match '(?i)elevaci|elevation|acceso denegado|access is denied|access denied|0x80070005|PermissionDenied|UnauthorizedAccess|privilegios|privileges'
$__r.AvisoUbicacion = $__todo -match '(?i)location permission|permiso de ubicaci'
if ($Check) {
    $rs.SessionStateProxy.SetVariable('__txt', $__txt)
    $c = Invocar ([IO.File]::ReadAllText($Check))
    if ($c.Terminante) { $__r.Comprobacion = 'error: ' + $c.Terminante }
    else {
        $v = @($c.Salida) | Select-Object -Last 1
        $__r.Comprobacion = if ($v -is [bool]) { $v } elseif ($v -is [string]) { $v } else { [bool]$v }
    }
}
$rs.Close()
$__r | ConvertTo-Json -Depth 5 | Set-Content -Path $Json -Encoding UTF8
'@
$rutaRunner = Join-Path $tmp 'runner.ps1'
Guardar $rutaRunner $runner

$motores = [ordered]@{ '51' = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe' }
$pwsh = Get-Command pwsh -ErrorAction Ignore | Select-Object -First 1
if ($pwsh) { $motores['7'] = $pwsh.Source }

function Ejecutar($exe, [string[]]$argumentos, [int]$segundos) {
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $exe
    $psi.Arguments = ($argumentos | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }) -join ' '
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $p = [Diagnostics.Process]::Start($psi)
    $o = $p.StandardOutput.ReadToEndAsync()
    $e = $p.StandardError.ReadToEndAsync()
    $fin = $p.WaitForExit($segundos * 1000)
    if (-not $fin) {
        try { & taskkill.exe /PID $p.Id /T /F 2>$null | Out-Null } catch { }
        try { if (-not $p.HasExited) { $p.Kill() } } catch { }
    } else {
        try { [void]$o.Wait(2000); [void]$e.Wait(2000) } catch { }
    }
    $errTxt = if ($fin -and $e.IsCompleted) { $e.Result } else { '' }
    [pscustomobject]@{ Fin = $fin; Codigo = $(if ($fin) { $p.ExitCode } else { $null })
        Stderr = $errTxt }
}

# --- Ejecucion
$lista = if ($Admin) { $banco.Admin } else { $banco.Usuario }
$resultados = New-Object Collections.ArrayList
$info = [ordered]@{
    Fase = $fase; Fecha = (Get-Date).ToString('s')
    Windows = (Get-CimInstance Win32_OperatingSystem | ForEach-Object { "$($_.Caption) $($_.Version)" })
    Idioma = (Get-UICulture).Name
    Motores = @($motores.Keys | ForEach-Object { $_ })
    TipoInterfaz = "$($cfg.NetAdapter.PhysicalMediaType)"
    Prefijo = ($cfg.IPv4Address | Select-Object -First 1).PrefixLength
    Resultados = $resultados
}
$salidaJson = Join-Path $carpetaScript "resultados-$fase.json"
$total = @($lista).Count * $motores.Count
$n = 0
Write-Host "Fase: $fase. Interfaz: $alias. Motores: $($motores.Keys -join ', '). Pruebas: $total" -ForegroundColor Cyan
foreach ($m in $motores.Keys) {
    foreach ($p in $lista) {
        $n++
        $base = [ordered]@{ Id = $p.Id; Motor = $m; Linea = $p.Linea; Priv = $p.Priv; Desc = $p.Desc }
        if ($p.Omitido) {
            if ($m -eq '51') { $base.Estado = 'OMITIDO'; $base.Motivo = $p.Omitido; [void]$resultados.Add($base) }
            continue
        }
        if ($Rapido -and $p.Lento) {
            if ($m -eq '51') { $base.Estado = 'OMITIDO'; $base.Motivo = 'Omitido con -Rapido'; [void]$resultados.Add($base) }
            continue
        }
        if ($p.Motores -ne 'ambos' -and $p.Motores -ne $m) { continue }
        $base.Esperado = $p.Esperado; $base.Nota = $p.Nota
        $id = "$($p.Id)-$m"
        $fBloque = Join-Path $tmp "$id.ps1"; Guardar $fBloque (Tokens (Texto64 $p.Codigo))
        $fJson = Join-Path $tmp "$id.json"
        $arg = @('-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', $rutaRunner, '-Bloque', $fBloque, '-Json', $fJson)
        if ($p.Prep) { $f = Join-Path $tmp "$id.prep.ps1"; Guardar $f (Tokens $p.Prep); $arg += @('-Prep', $f) }
        if ($p.Check) { $f = Join-Path $tmp "$id.check.ps1"; Guardar $f (Tokens $p.Check); $arg += @('-Check', $f) }
        Write-Host ('[{0,3}/{1}] {2,-14} PS {3}  {4}' -f $n, $total, $p.Id, $m, $p.Desc) -NoNewline
        $t0 = Get-Date
        $r = Ejecutar $motores[$m] $arg ([int]$p.Timeout)
        $base.Segundos = [math]::Round(((Get-Date) - $t0).TotalSeconds, 1)
        if (-not $r.Fin) {
            $base.Estado = 'TIEMPO AGOTADO'
        } elseif (Test-Path $fJson) {
            $d = Get-Content -Path $fJson -Raw | ConvertFrom-Json
            foreach ($e in @($d.Errores)) { if ($e) { $e.Mensaje = Anonimo $e.Mensaje } }
            $d.Terminante = Anonimo $d.Terminante
            if ($d.Prep) { $d.Prep = Anonimo $d.Prep }
            if ("$($d.Comprobacion)" -like 'error:*') { $d.Comprobacion = Anonimo "$($d.Comprobacion)" }
            $base.Detalle = $d
            $hayError = (@($d.Errores).Count -gt 0) -or $d.Terminante
            $base.Estado = if ($p.Esperado -eq 'denegado') {
                if ($d.Denegado) { 'DENEGADO (esperado)' } elseif ($hayError) { 'ERROR (no de permisos)' } else { 'FUNCIONO SIN ELEVAR' }
            } elseif ($hayError) { 'CON ERRORES' }
            elseif ($d.Comprobacion -eq $false -or "$($d.Comprobacion)" -like 'error:*') { 'COMPROBACION FALLIDA' }
            else { 'OK' }
        } else {
            $base.Estado = 'SIN RESULTADO'
            $base.Stderr = Anonimo ("$($r.Stderr)".Trim())
        }
        $color = switch -Wildcard ($base.Estado) { 'OK' { 'Green' } 'DENEGADO*' { 'Green' } default { 'Yellow' } }
        Write-Host ("  -> {0} ({1} s)" -f $base.Estado, $base.Segundos) -ForegroundColor $color
        [void]$resultados.Add($base)
        Guardar $salidaJson ($info | ConvertTo-Json -Depth 8)
    }
}

Remove-Item -Path $tmp -Recurse -Force -ErrorAction Ignore
Write-Host ''
$resultados | ForEach-Object { $_['Estado'] } | Group-Object | Sort-Object Name |
    ForEach-Object { Write-Host ('{0,5}  {1}' -f $_.Count, $_.Name) }
Write-Host "Resultados guardados en $salidaJson" -ForegroundColor Cyan

if (-not $Admin) {
    $r = Read-Host 'Ejecutar ahora la fase de administrador? Windows pedira confirmacion (S/N)'
    if ($r -match '^[sSyY]') {
        $arg = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Admin"
        if ($Rapido) { $arg += ' -Rapido' }
        try { Start-Process -FilePath $motores['51'] -Verb RunAs -ArgumentList $arg -Wait }
        catch { Write-Warning 'No se pudo abrir la consola elevada.' }
    }
    Write-Host 'Adjunte en el chat resultados-usuario.json y resultados-admin.json (estan en la misma carpeta que este script).' -ForegroundColor Cyan
    Read-Host 'Pulse Intro para cerrar'
} else {
    Read-Host 'Fase de administrador terminada. Pulse Intro para cerrar'
}
