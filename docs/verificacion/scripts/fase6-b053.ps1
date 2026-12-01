# Fase 6: el bloque 53 (listar reglas de bloqueo) sin elevar. Como el grupo
# 'Bloqueos LAN' solo existe tras el bloque 52 (Administrador), se ejecuta el
# codigo literal sobre un grupo de reglas que ya trae Windows. Solo lectura.
# Resultado: resultados/fase6-b053-ps<v>.json (recuentos, sin direcciones)
param([switch]$Hijo)
$raiz = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$v = $PSVersionTable.PSVersion.Major
$f = Get-ChildItem (Join-Path $raiz 'build\bloques') -Filter '*.ps1' | Where-Object { [IO.File]::ReadAllText($_.FullName).Contains('Remota = ($_ | Get-NetFirewallAddressFilter)') } | Select-Object -First 1
$grupo = (Get-NetFirewallRule | Where-Object { $_.Group } | Group-Object Group | Sort-Object Count | Select-Object -Last 1).Name
$codigo = [IO.File]::ReadAllText($f.FullName).Replace("'Bloqueos LAN'", "'$($grupo.Replace("'", "''"))'")
$r = [ordered]@{ Version = $PSVersionTable.PSVersion.ToString()
    Elevado = (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    Bloque = $f.Name; GrupoSustituido = [bool]$grupo }
$sal = & ([scriptblock]::Create($codigo)) 2>&1
$r.Errores = @($sal | Where-Object { $_ -is [Management.Automation.ErrorRecord] } | ForEach-Object { "$_" })
$txt = ($sal | Where-Object { $_ -isnot [Management.Automation.ErrorRecord] } | Out-String -Width 300)
$r.FilasDeReglas = @($txt -split "`r?`n" | Where-Object { $_ -match '\s(Inbound|Outbound)\s' }).Count
$r | ConvertTo-Json | Set-Content -Path (Join-Path $raiz "docs\verificacion\resultados\fase6-b053-ps$v.json") -Encoding UTF8
$r | ConvertTo-Json
if (-not $Hijo -and $v -lt 6) { & pwsh.exe -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -Hijo }
