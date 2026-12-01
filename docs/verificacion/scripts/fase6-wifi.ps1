# Fase 6: prueba los bloques Wi-Fi corregidos (extraidos a bloques/) sin mostrar
# su salida: solo recuentos, cifras de velocidad y comprobaciones booleanas.
# Se ejecuta sin elevar en 5.1 y se relanza en 7. Resultado: resultados/fase6-wifi-ps<v>.json
param([switch]$Hijo)
$raiz = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$v = $PSVersionTable.PSVersion.Major
function Get-Bloque([string]$texto) {
    Get-ChildItem (Join-Path $raiz 'build\bloques') -Filter '*.ps1' |
        Where-Object { [IO.File]::ReadAllText($_.FullName).Contains($texto) } | Select-Object -First 1
}
function Invoke-Bloque($f) {
    $errs = @(); $txt = ''
    try {
        $sal = & ([scriptblock]::Create([IO.File]::ReadAllText($f.FullName))) 2>&1
        $errs = @(@($sal) | Where-Object { $_ -is [Management.Automation.ErrorRecord] } | ForEach-Object { "$_".Trim() })
        $txt = (@($sal) | Where-Object { $_ -isnot [Management.Automation.ErrorRecord] } | Out-String -Width 300)
    } catch { $errs += $_.Exception.Message }
    [pscustomobject]@{ Archivo = $f.Name; Errores = $errs; Texto = $txt }
}
$r = [ordered]@{ Version = $PSVersionTable.PSVersion.ToString() }

$x = Invoke-Bloque (Get-Bloque "Rssi\s*:")
$r.B088 = [ordered]@{ Archivo = $x.Archivo; Errores = $x.Errores.Count
    LineaSenal = ([regex]::Match($x.Texto, 'Senal (medida: -\d+ dBm|\d+ % = aprox\. -?[\d.,]+ dBm)')).Value }

$x = Invoke-Bloque (Get-Bloque "ms-availablenetworks:")
$filas = @($x.Texto -split "`r?`n" | Where-Object { $_ -match 'GHz' })
$r.B089 = [ordered]@{ Archivo = $x.Archivo; Errores = $x.Errores.Count; Filas = $filas.Count
    Bandas = @($filas | ForEach-Object { if ($_ -match '^\s*([\d.,]+ GHz)') { $Matches[1] } } | Select-Object -Unique)
    BandasValidas = -not ($filas | Where-Object { $_ -notmatch '^\s*(2,4|5|6) GHz, \d+\s' }) }

$rx0 = (Get-NetAdapterStatistics | Measure-Object ReceivedBytes -Sum).Sum
$x = Invoke-Bloque (Get-Bloque "__up")
$r.B090 = [ordered]@{ Archivo = $x.Archivo; Errores = $x.Errores
    Bajada = ([regex]::Match($x.Texto, 'Bajada: [\d.,]+ Mbit/s')).Value
    Subida = ([regex]::Match($x.Texto, 'Subida: [\d.,]+ Mbit/s')).Value }

$rx0 = (Get-NetAdapterStatistics | Measure-Object ReceivedBytes -Sum).Sum
$x = Invoke-Bloque (Get-Bloque "bytes=99000000")
$r.B091 = [ordered]@{ Archivo = $x.Archivo; Errores = $x.Errores
    Resultado = ([regex]::Match($x.Texto, 'Reposo: .*')).Value.Trim()
    MBRecibidosDuranteLaPrueba = [math]::Round(((Get-NetAdapterStatistics | Measure-Object ReceivedBytes -Sum).Sum - $rx0) / 1MB) }
$r.CurlRestantes = @(Get-Process curl -ErrorAction Ignore).Count

$x = Invoke-Bloque (Get-Bloque "Get-NetAdapterAdvancedProperty -Name")
$r.B095_Avanzadas = [ordered]@{ Archivo = $x.Archivo; Errores = $x.Errores.Count; Lineas = @($x.Texto -split "`n" | Where-Object { $_.Trim() }).Count }
$x = Invoke-Bloque (Get-Bloque "Get-NetAdapterPowerManagement -Name")
$r.B095_Energia = [ordered]@{ Archivo = $x.Archivo; Errores = $x.Errores; Lineas = @($x.Texto -split "`n" | Where-Object { $_.Trim() }).Count }

$x = Invoke-Bloque (Get-Bloque "Sort-Object Nivel, Perfil")
$riesgos = @($x.Texto -split "`r?`n" | ForEach-Object { if ($_ -match '(ALTO: .+?|Medio: .+?|Bajo: .+?|Correcta)\s*$') { $Matches[1] } })
$orden = @{ 'ALTO' = 0; 'Medio' = 1; 'Bajo' = 2; 'Correcta' = 3 }
$niv = @($riesgos | ForEach-Object { $orden[($_ -split ':')[0]] })
$r.B096 = [ordered]@{ Archivo = $x.Archivo; Errores = $x.Errores.Count; Filas = $riesgos.Count
    Recuento = @(foreach ($k in 'ALTO', 'Medio', 'Bajo', 'Correcta') { "$k=$(@($riesgos | Where-Object { $_ -like "$k*" }).Count)" }) -join ', '
    PrimeraFila = if ($riesgos) { ($riesgos[0] -split ':')[0] } else { $null }
    OrdenCorrecto = (($niv | Sort-Object) -join ',') -eq ($niv -join ',')
    CarpetaBorrada = -not (Get-ChildItem $env:TEMP -Filter 'perfiles-*' -Directory -ErrorAction Ignore) }

$sal = Join-Path $raiz "docs\verificacion\resultados\fase6-wifi-ps$v.json"
$r | ConvertTo-Json -Depth 4 | Set-Content -Path $sal -Encoding UTF8
$r | ConvertTo-Json -Depth 4
if (-not $Hijo -and $v -lt 6) {
    $pw = Get-Command pwsh -ErrorAction Ignore | Select-Object -First 1
    if ($pw) { & $pw.Source -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -Hijo }
}
