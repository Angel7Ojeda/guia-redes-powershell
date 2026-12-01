# Fase 3, ultimo paso (regla 6): bloques que cortan la conexion unos segundos.
#   B029 ipconfig /release + /renew      B085 Restart-NetAdapter
# Guarda el estado, ejecuta las lineas literales, espera a que vuelva la conexion
# (hasta 90 s), la recupera si hace falta (renew / Enable-NetAdapter) y compara
# el estado final con el inicial. Sin elevar comprueba la denegacion.
# Resultado: resultados/fase3-corte-<fase>-ps<v>.json
param([switch]$Hijo)
$ErrorActionPreference = 'Continue'
. (Join-Path $PSScriptRoot 'fase3-comun.ps1')
$elev = Test-Elevado
$fase = if ($elev) { 'admin' } else { 'usuario' }
$v = $PSVersionTable.PSVersion.Major
$sal = Join-Path $script:Raiz "docs\verificacion\resultados\fase3-corte-$fase-ps$v.json"
$r = [ordered]@{ Fecha = (Get-Date).ToString('s'); Version = $PSVersionTable.PSVersion.ToString(); Elevado = $elev }
function Save-Resultado { $r | ConvertTo-Json -Depth 6 | Set-Content -Path $sal -Encoding UTF8 }
$r.EstadoInicial = Get-Estado
$r.ConexionInicialSegundos = Wait-Conexion 10
Save-Resultado
$alias = $script:Wifi.Name

# --- B029: liberar (linea 1), comprobar, renovar (linea 2), esperar
$x = Invoke-Lineas '^b029_' 1
$tras = Get-Estado
$r.B029_Release = $x
$r.B029_SinDireccionTrasRelease = $tras.IPOrigen -ne 'Dhcp'
Save-Resultado
Start-Sleep -Seconds 3
$y = Invoke-Lineas '^b029_' 2
$r.B029_Renew = $y
$r.B029_SegundosHastaConexion = Wait-Conexion 90
if ($null -eq $r.B029_SegundosHastaConexion) {
    ipconfig /renew | Out-Null
    $r.B029_RecuperacionExtra = Wait-Conexion 60
}
$r.B029_Estado = Get-Estado
$r.B029_Cambios = Compare-Estado $r.EstadoInicial $r.B029_Estado 'IPHuella', 'PuertaHuella', 'DnsHuella', 'IPOrigen', 'Adaptador'
Save-Resultado
Start-Sleep -Seconds 5

# --- B085: reiniciar el adaptador Wi-Fi y esperar a que reconecte
$x = Invoke-Lineas '^b085_' 1 @{ "'Wi-Fi'" = "'$alias'" }
$r.B085 = $x
$r.B085_SegundosHastaConexion = Wait-Conexion 90
if ($null -eq $r.B085_SegundosHastaConexion) {
    if ((Get-NetAdapter -InterfaceIndex $script:Wifi.ifIndex).Status -eq 'Disabled') { Enable-NetAdapter -Name $alias -Confirm:$false }
    $r.B085_RecuperacionExtra = Wait-Conexion 90
}
$r.B085_Estado = Get-Estado
$r.B085_Cambios = Compare-Estado $r.EstadoInicial $r.B085_Estado 'IPHuella', 'PuertaHuella', 'DnsHuella', 'IPOrigen', 'Adaptador'

$r.EstadoFinal = Get-Estado
$r.TodoIgual = (Compare-Estado $r.EstadoInicial $r.EstadoFinal 'IPHuella', 'PuertaHuella', 'DnsHuella', 'IPOrigen', 'Adaptador', 'Perfil', 'Metrica').Count -eq 0
Save-Resultado
Write-Host "PS $v ($fase): conexion recuperada y estado igual = $($r.TodoIgual). Guardado en $sal" -ForegroundColor Cyan

if (-not $Hijo -and $v -lt 6) {
    $pw = Get-Command pwsh -ErrorAction Ignore | Select-Object -First 1
    if ($pw) { Start-Sleep -Seconds 5; & $pw.Source -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -Hijo }
}
