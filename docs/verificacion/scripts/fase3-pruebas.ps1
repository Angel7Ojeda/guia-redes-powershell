# Fase 3: bloques que cambian la configuracion (sin corte de conexion).
# Cada prueba guarda el estado, ejecuta lineas LITERALES del bloque, comprueba
# el efecto, restaura el estado original y verifica que quedo igual.
#   B026 DNS fijos y restablecer   B028 perfil Private   B067 metrica (con 'Wi-Fi')
#   B093 powercfg                  (admin) estado de OpenSSH y ayuda de netsh reset
# Funciona sin elevar (comprueba la denegacion) y elevado. En 5.1 se relanza en
# PowerShell 7 si esta instalado. Resultado: resultados/fase3-pruebas-<fase>-ps<v>.json
param([switch]$Hijo)
$ErrorActionPreference = 'Continue'
. (Join-Path $PSScriptRoot 'fase3-comun.ps1')
$elev = Test-Elevado
$fase = if ($elev) { 'admin' } else { 'usuario' }
$r = [ordered]@{ Fecha = (Get-Date).ToString('s'); Version = $PSVersionTable.PSVersion.ToString(); Elevado = $elev }
$r.EstadoInicial = Get-Estado
$alias = $script:Wifi.Name

# --- B026: fijar DNS de prueba (lineas 1-3) y restablecer los automaticos (1,2,4)
$a = Get-Estado
$x = Invoke-Lineas '^b026_' 1, 2, 3 @{ "'Wi-Fi'" = "'$alias'" }
$m = Get-Estado
$y = Invoke-Lineas '^b026_' 1, 2, 4 @{ "'Wi-Fi'" = "'$alias'" }
$d = Get-Estado
$r.B026 = [ordered]@{ Fijar = $x; EfectoFijar = $m.DnsDePrueba; Restablecer = $y
    Restaurado = (Compare-Estado $a $d 'DnsHuella').Count -eq 0 }

# --- B028: marcar como privada y volver a la categoria original
$a = Get-Estado
$x = Invoke-Lineas '^b028_' 1 @{ "'Wi-Fi'" = "'$alias'" }
$m = Get-Estado
if ($m.Perfil -ne $a.Perfil) { Set-NetConnectionProfile -InterfaceIndex $script:Wifi.ifIndex -NetworkCategory $a.Perfil }
$d = Get-Estado
$r.B028 = [ordered]@{ PerfilAntes = $a.Perfil; Marcar = $x; PerfilTras = $m.Perfil
    Restaurado = (Compare-Estado $a $d 'Perfil').Count -eq 0 }

# --- B067: tal cual ('Ethernet' no existe en este equipo) y con el alias del Wi-Fi
$r.B067_Literal = Invoke-Lineas '^b067_' 1
$a = Get-Estado
$x = Invoke-Lineas '^b067_' 1 @{ "'Ethernet'" = "'$alias'" }
$m = Get-Estado
$y = Invoke-Lineas '^b067_' 2 @{ "'Ethernet'" = "'$alias'" }
$d = Get-Estado
$r.B067 = [ordered]@{ Fijar = $x; MetricaTras = $m.Metrica; AutoTras = $m.MetricaAuto; Restaurar = $y
    MetricaFinal = $d.Metrica; AutoFinal = $d.MetricaAuto
    Restaurado = (Compare-Estado $a $d 'Metrica', 'MetricaAuto').Count -eq 0 }
if ($d.MetricaAuto -ne $a.MetricaAuto) { Set-NetIPInterface -InterfaceIndex $script:Wifi.ifIndex -AddressFamily IPv4 -AutomaticMetric Enabled }

# --- B093: maximo rendimiento con corriente y bateria; despues se restauran los valores
$a = Get-Estado
$x = Invoke-Lineas '^b093_' 1, 2, 3, 4, 5
$m = Get-Estado
powercfg /setacvalueindex SCHEME_CURRENT $script:Grupo $script:Ajuste $a.PowercfgAC | Out-Null
powercfg /setdcvalueindex SCHEME_CURRENT $script:Grupo $script:Ajuste $a.PowercfgDC | Out-Null
powercfg /setactive SCHEME_CURRENT | Out-Null
$d = Get-Estado
$r.B093 = [ordered]@{ Ejecutar = $x; ACTras = $m.PowercfgAC; DCTras = $m.PowercfgDC
    Restaurado = (Compare-Estado $a $d 'PowercfgAC', 'PowercfgDC').Count -eq 0 }

# --- Solo lectura: OpenSSH y ayuda de los netsh de restablecimiento (nunca se ejecutan)
try {
    $c = Get-WindowsCapability -Online -Name 'OpenSSH.Client*' -ErrorAction Stop
    $r.OpenSSH = "$($c.Name) $($c.State)"
} catch { $r.OpenSSH = "ERROR: $($_.Exception.Message.Trim())" }
$r.NetshWinsockAyuda = @(netsh winsock help | Where-Object { $_ -match '^\s*reset\b' }).Count
$r.NetshIntIpAyuda = @(netsh interface ipv4 help | Where-Object { $_ -match '^\s*reset\b' }).Count + @(netsh int ip help | Where-Object { $_ -match '^\s*reset\b' }).Count

$r.EstadoFinal = Get-Estado
$r.TodoRestaurado = (Compare-Estado $r.EstadoInicial $r.EstadoFinal 'DnsHuella', 'Perfil', 'Metrica', 'MetricaAuto', 'PowercfgAC', 'PowercfgDC', 'IPHuella', 'PuertaHuella', 'Adaptador').Count -eq 0
$v = $PSVersionTable.PSVersion.Major
$sal = Join-Path $script:Raiz "docs\verificacion\resultados\fase3-pruebas-$fase-ps$v.json"
$r | ConvertTo-Json -Depth 6 | Set-Content -Path $sal -Encoding UTF8
Write-Host "PS $v ($fase): todo restaurado = $($r.TodoRestaurado). Guardado en $sal" -ForegroundColor Cyan

if (-not $Hijo -and $v -lt 6) {
    $pw = Get-Command pwsh -ErrorAction Ignore | Select-Object -First 1
    if ($pw) { & $pw.Source -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -Hijo }
}
