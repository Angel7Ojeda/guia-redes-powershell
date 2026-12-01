# Fase 3 (elevado): reproduce el bloque 67 con el alias del Wi-Fi y anota la
# metrica en el almacen activo y en el persistente despues de cada linea.
# Al final deja la interfaz en metrica automatica en ambos almacenes.
# Resultado: resultados/fase3-metrica-ps<v>.json
param([switch]$Hijo)
$alias = (Get-NetAdapter -Physical | Where-Object { $_.PhysicalMediaType -match '802\.11' } | Select-Object -First 1).Name
$guid = (Get-NetAdapter -Name $alias).InterfaceGuid
function Get-Almacenes([string]$momento) {
    $o = [ordered]@{ Momento = $momento }
    foreach ($s in 'ActiveStore', 'PersistentStore') {
        $i = Get-NetIPInterface -InterfaceAlias $alias -AddressFamily IPv4 -PolicyStore $s -ErrorAction Ignore
        $o[$s] = "metrica=$($i.InterfaceMetric) auto=$($i.AutomaticMetric)"
    }
    $k = Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\$guid" -ErrorAction Ignore
    $o.Registro = if ($null -ne $k.InterfaceMetric) { "$($k.InterfaceMetric)" } else { '(no existe)' }
    [pscustomobject]$o
}
$v = $PSVersionTable.PSVersion.Major
$r = @()
$r += Get-Almacenes 'antes'
Set-NetIPInterface -InterfaceAlias $alias -InterfaceMetric 10
$r += Get-Almacenes 'tras linea 1 (InterfaceMetric 10)'
Set-NetIPInterface -InterfaceAlias $alias -AutomaticMetric Enabled
$r += Get-Almacenes 'tras linea 2 (AutomaticMetric Enabled)'
Start-Sleep -Seconds 3
$r += Get-Almacenes '3 s despues'
# Limpieza explicita de ambos almacenes (por si la linea 2 no basto)
Set-NetIPInterface -InterfaceAlias $alias -AddressFamily IPv4 -AutomaticMetric Enabled -PolicyStore PersistentStore -ErrorAction Ignore
Set-NetIPInterface -InterfaceAlias $alias -AddressFamily IPv4 -AutomaticMetric Enabled -PolicyStore ActiveStore -ErrorAction Ignore
$r += Get-Almacenes 'tras limpieza explicita'
$sal = Join-Path ((Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path) "docs\verificacion\resultados\fase3-metrica-ps$v.json"
$r | ConvertTo-Json | Set-Content -Path $sal -Encoding UTF8
$r | Format-Table -AutoSize
if (-not $Hijo -and $v -lt 6) {
    $pw = Get-Command pwsh -ErrorAction Ignore | Select-Object -First 1
    if ($pw) { & $pw.Source -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -Hijo }
}
