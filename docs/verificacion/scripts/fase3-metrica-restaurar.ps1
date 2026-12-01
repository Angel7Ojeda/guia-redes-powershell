# Fase 3 (elevado): diagnostico y restauracion del resto que deja el bloque 67.
# 1. Anota los almacenes activo y persistente (IPv4 e IPv6) y el registro.
# 2. Reinicia el adaptador Wi-Fi (corte de unos 10 s) y anota que metrica carga.
# 3. Si queda InterfaceMetric=10 en el almacen persistente, lo elimina para volver
#    al estado inicial (sin metrica fija) y lo verifica tras otro reinicio.
# Resultado: resultados/fase3-metrica-restaurar.json
$alias = (Get-NetAdapter -Physical | Where-Object { $_.PhysicalMediaType -match '802\.11' } | Select-Object -First 1).Name
$guid = (Get-NetAdapter -Name $alias).InterfaceGuid
$clave = "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\$guid"
function Get-Foto([string]$momento) {
    $o = [ordered]@{ Momento = $momento }
    foreach ($af in 'IPv4', 'IPv6') { foreach ($s in 'ActiveStore', 'PersistentStore') {
        $i = Get-NetIPInterface -InterfaceAlias $alias -AddressFamily $af -PolicyStore $s -ErrorAction Ignore
        $o["$af-$s"] = "m=$($i.InterfaceMetric) auto=$($i.AutomaticMetric)" } }
    $k = Get-ItemProperty $clave -ErrorAction Ignore
    $o.RegistroIPv4 = if ($null -ne $k.InterfaceMetric) { "$($k.InterfaceMetric)" } else { '-' }
    $o.Internet = Test-Connection -ComputerName 1.1.1.1 -Count 1 -Quiet
    [pscustomobject]$o
}
function Restart-Wifi {
    Restart-NetAdapter -Name $alias
    $t = [Diagnostics.Stopwatch]::StartNew()
    while ($t.Elapsed.TotalSeconds -lt 90) {
        if ((Get-NetAdapter -Name $alias).Status -eq 'Up' -and (Test-Connection -ComputerName 1.1.1.1 -Count 1 -Quiet)) { break }
        Start-Sleep -Seconds 2
    }
    if ((Get-NetAdapter -Name $alias).Status -eq 'Disabled') { Enable-NetAdapter -Name $alias -Confirm:$false; Start-Sleep -Seconds 15 }
}
$r = @()
$r += Get-Foto 'inicio (resto del bloque 67)'
Restart-Wifi
$r += Get-Foto 'tras reiniciar el adaptador'
# Restauracion: quitar la metrica fija del almacen persistente
foreach ($af in 'IPv4', 'IPv6') {
    $p = Get-NetIPInterface -InterfaceAlias $alias -AddressFamily $af -PolicyStore PersistentStore -ErrorAction Ignore
    if ($p -and $p.InterfaceMetric -eq 10) {
        Set-NetIPInterface -InterfaceAlias $alias -AddressFamily $af -PolicyStore PersistentStore -AutomaticMetric Enabled -ErrorAction Ignore
    }
}
$k = Get-ItemProperty $clave -ErrorAction Ignore
if ($k.InterfaceMetric -eq 10) { Remove-ItemProperty -Path $clave -Name InterfaceMetric }
Set-NetIPInterface -InterfaceAlias $alias -AutomaticMetric Enabled -ErrorAction Ignore
$r += Get-Foto 'tras quitar la metrica fija'
Restart-Wifi
$r += Get-Foto 'tras el segundo reinicio (estado final)'
$r | ConvertTo-Json | Set-Content -Path (Join-Path ((Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path) 'docs\verificacion\resultados\fase3-metrica-restaurar.json') -Encoding UTF8
$r | Format-List
