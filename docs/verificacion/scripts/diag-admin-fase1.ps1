# Diagnostico de solo lectura para la fase de administrador (fase 1).
# Comprueba si Get-NetAdapterPowerManagement (bloque 95) funciona elevado,
# en Windows PowerShell 5.1 y, si existe, en PowerShell 7.
# No cambia nada. Escribe resultados/diag-admin-fase1.json con estados
# y booleanos (sin nombres de adaptador, IP ni MAC).
$ErrorActionPreference = 'Continue'
$raiz = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$salida = Join-Path $raiz 'docs\verificacion\resultados'
New-Item -ItemType Directory -Force -Path $salida | Out-Null
$prueba = @'
$e = (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$wifi = (Get-NetAdapter -Physical | Where-Object { $_.PhysicalMediaType -match '802\.11' } | Select-Object -First 1).Name
$r = [ordered]@{ Version = $PSVersionTable.PSVersion.ToString(); Elevado = $e; HayWifi = [bool]$wifi }
try { $pm = Get-NetAdapterPowerManagement -Name $wifi -ErrorAction Stop; $r.PowerManagement = 'OK'; $r.Propiedades = @($pm.PSObject.Properties).Count }
catch { $r.PowerManagement = $_.Exception.Message.Trim(); $r.Id = $_.FullyQualifiedErrorId }
try { $ap = Get-NetAdapterAdvancedProperty -Name $wifi -ErrorAction Stop; $r.AdvancedProperty = "OK ($(@($ap).Count))" }
catch { $r.AdvancedProperty = $_.Exception.Message.Trim() }
$r | ConvertTo-Json -Compress
'@
$f = Join-Path $env:TEMP 'diag-admin-fase1-prueba.ps1'
[IO.File]::WriteAllText($f, $prueba, (New-Object Text.UTF8Encoding $true))
$res = @()
$res += (& "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File $f) | ConvertFrom-Json
$pw = Get-Command pwsh -ErrorAction Ignore | Select-Object -First 1
if ($pw) { $res += (& $pw.Source -NoProfile -ExecutionPolicy Bypass -File $f) | ConvertFrom-Json }
Remove-Item $f -ErrorAction Ignore
$res | ConvertTo-Json | Set-Content -Path (Join-Path $salida 'diag-admin-fase1.json') -Encoding UTF8
$res | Format-Table Version, Elevado, PowerManagement, AdvancedProperty -AutoSize
Write-Host "Guardado en $(Join-Path $salida 'diag-admin-fase1.json')" -ForegroundColor Cyan
