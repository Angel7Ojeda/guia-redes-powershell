# Fase 6 (elevado): bloques corregidos de metrica (B067, ahora solo en el almacen
# activo) y de perfil de red (B028, con variable). Lineas LITERALES de bloques/,
# con el alias del Wi-Fi en lugar de 'Ethernet'. Comprueba que el almacen
# persistente no cambia y restaura el perfil original. Se relanza en 7.
# Resultado: resultados/fase6-admin-ps<v>.json
param([switch]$Hijo)
$raiz = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$v = $PSVersionTable.PSVersion.Major
$elev = (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $elev) { Write-Warning 'Ejecute este script en una consola de Administrador.'; return }
$wifi = Get-NetAdapter -Physical | Where-Object { $_.PhysicalMediaType -match '802\.11' } | Select-Object -First 1
$alias = $wifi.Name
$clave = "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\$($wifi.InterfaceGuid)"
function Get-Bloque([string]$t) { Get-ChildItem (Join-Path $raiz 'build\bloques') -Filter '*.ps1' | Where-Object { [IO.File]::ReadAllText($_.FullName).Contains($t) } | Select-Object -First 1 }
function Invoke-Lineas($f, [int[]]$n, [hashtable]$cambios) {
    $l = [IO.File]::ReadAllLines($f.FullName)
    $c = ($n | ForEach-Object { $l[$_ - 1] }) -join "`n"
    foreach ($k in $cambios.Keys) { $c = $c.Replace($k, $cambios[$k]) }
    $e = @(); try { $s = & ([scriptblock]::Create($c)) 2>&1; $e = @($s | Where-Object { $_ -is [Management.Automation.ErrorRecord] } | ForEach-Object { "$_" }) } catch { $e += $_.Exception.Message }
    $e
}
function Get-Metrica {
    $o = [ordered]@{}
    foreach ($af in 'IPv4', 'IPv6') { foreach ($s in 'ActiveStore', 'PersistentStore') {
        $i = Get-NetIPInterface -InterfaceAlias $alias -AddressFamily $af -PolicyStore $s -ErrorAction Ignore
        $o["$af-$s"] = "m=$($i.InterfaceMetric) auto=$($i.AutomaticMetric)" } }
    $k = Get-ItemProperty $clave -ErrorAction Ignore
    $o.Registro = if ($null -ne $k.InterfaceMetric) { "$($k.InterfaceMetric)" } else { '-' }
    [pscustomobject]$o
}
$r = [ordered]@{ Version = $PSVersionTable.PSVersion.ToString(); Elevado = $elev }

# --- B067
$f = Get-Bloque 'Set-NetIPInterface @opc -InterfaceMetric 10'
$r.B067_Bloque = $f.Name
$a = Get-Metrica
$e1 = Invoke-Lineas $f 1, 2, 3 @{ "'Ethernet'" = "'$alias'" }
$m = Get-Metrica
$e2 = Invoke-Lineas $f 1, 2, 4 @{ "'Ethernet'" = "'$alias'" }
$d = Get-Metrica
$r.B067 = [ordered]@{ Antes = $a; TrasFijar = $m; TrasRestaurar = $d; Errores = @($e1) + @($e2)
    FijoEnActivo = $m.'IPv4-ActiveStore' -eq 'm=10 auto=Disabled'
    PersistenteSinCambios = ($a.'IPv4-PersistentStore' -eq $m.'IPv4-PersistentStore') -and ($a.'IPv4-PersistentStore' -eq $d.'IPv4-PersistentStore') -and ($a.'IPv6-PersistentStore' -eq $d.'IPv6-PersistentStore') -and ($a.Registro -eq $d.Registro)
    Restaurado = ($a.'IPv4-ActiveStore' -eq $d.'IPv4-ActiveStore') -and ($a.'IPv6-ActiveStore' -eq $d.'IPv6-ActiveStore') }
if (-not $r.B067.Restaurado) { Set-NetIPInterface -InterfaceAlias $alias -AutomaticMetric Enabled -PolicyStore ActiveStore -ErrorAction Ignore }

# --- B028
$f = Get-Bloque '-NetworkCategory Private'
$r.B028_Bloque = $f.Name
$p0 = "$((Get-NetConnectionProfile -InterfaceIndex $wifi.ifIndex).NetworkCategory)"
$e = Invoke-Lineas $f 1, 2 @{ "'Wi-Fi'" = "'$alias'" }
$p1 = "$((Get-NetConnectionProfile -InterfaceIndex $wifi.ifIndex).NetworkCategory)"
if ($p1 -ne $p0) { Set-NetConnectionProfile -InterfaceIndex $wifi.ifIndex -NetworkCategory $p0 }
$p2 = "$((Get-NetConnectionProfile -InterfaceIndex $wifi.ifIndex).NetworkCategory)"
$r.B028 = [ordered]@{ Antes = $p0; Tras = $p1; Final = $p2; Errores = $e; Restaurado = $p2 -eq $p0 }

$sal = Join-Path $raiz "docs\verificacion\resultados\fase6-admin-ps$v.json"
$r | ConvertTo-Json -Depth 4 | Set-Content -Path $sal -Encoding UTF8
Write-Host "PS $v : B067 persistente sin cambios = $($r.B067.PersistenteSinCambios), restaurado = $($r.B067.Restaurado); B028 restaurado = $($r.B028.Restaurado)" -ForegroundColor Cyan
if (-not $Hijo -and $v -lt 6) { $pw = Get-Command pwsh -ErrorAction Ignore | Select-Object -First 1; if ($pw) { & $pw.Source -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -Hijo } }
