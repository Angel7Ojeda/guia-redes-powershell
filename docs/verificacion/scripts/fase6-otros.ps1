# Fase 6: prueba sin elevar de B040 (descarga del IEEE con el agente completo)
# y de la nota sobre -NoTypeInformation. Se ejecuta en 5.1 y se relanza en 7.
# Resultado: resultados/fase6-otros-ps<v>.json
param([switch]$Hijo)
$raiz = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$v = $PSVersionTable.PSVersion.Major
$r = [ordered]@{ Version = $PSVersionTable.PSVersion.ToString() }
$f = Get-ChildItem (Join-Path $raiz 'build\bloques') -Filter '*.ps1' | Where-Object { [IO.File]::ReadAllText($_.FullName).Contains('Chrome/131.0') } | Select-Object -First 1
$tmp = Join-Path $env:TEMP ('f6-' + [guid]::NewGuid().ToString('N')); New-Item -ItemType Directory -Path $tmp | Out-Null
$codigo = [IO.File]::ReadAllText($f.FullName).Replace("Join-Path `$env:USERPROFILE 'oui.csv'", "Join-Path '$tmp' 'oui.csv'")
$r.B040_Bloque = $f.Name
$r.B040_RutaSustituida = $codigo.Contains($tmp)
try { & ([scriptblock]::Create($codigo)); $r.B040 = "OK $([math]::Round((Get-Item (Join-Path $tmp 'oui.csv')).Length / 1MB, 2)) MB" } catch { $r.B040 = "ERROR: $($_.Exception.Message)" }
# Export-Csv con y sin -NoTypeInformation: primera linea y avisos
$o = [pscustomobject]@{ A = 1 }
$c1 = Join-Path $tmp 'sin.csv'
$o | Export-Csv -Path $c1 -Encoding UTF8 -WarningAction SilentlyContinue
$r.SinNoType_PrimeraLinea = "$(Get-Content $c1 -TotalCount 1)"
$c2 = Join-Path $tmp 'con.csv'
$o | Export-Csv -Path $c2 -NoTypeInformation -Encoding UTF8 -WarningVariable avisos -WarningAction SilentlyContinue
$r.ConNoType_PrimeraLinea = "$(Get-Content $c2 -TotalCount 1)"
$r.ConNoType_Aviso = (@($avisos) | ForEach-Object { "$_" }) -join ' '
Remove-Item $tmp -Recurse -Force
$r | ConvertTo-Json | Set-Content -Path (Join-Path $raiz "docs\verificacion\resultados\fase6-otros-ps$v.json") -Encoding UTF8
$r | ConvertTo-Json
if (-not $Hijo -and $v -lt 6) { & pwsh.exe -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -Hijo }
