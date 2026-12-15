# Prueba de humo de la guía en Windows. Extrae los bloques PowerShell del .tex
# a build/bloques y comprueba, sin ejecutarlos:
#   - que cada bloque es sintácticamente válido en el intérprete que ejecuta
#     esta prueba (lánzela con powershell.exe para 5.1 y con pwsh.exe para 7);
#   - con PSScriptAnalyzer, si está instalado, que no usan órdenes, parámetros,
#     tipos ni sintaxis que falten en Windows PowerShell 5.1 o en PowerShell 7.
# Uso:  powershell.exe -NoProfile -ExecutionPolicy Bypass -File tests\smoke.ps1
#       pwsh.exe -NoProfile -File tests\smoke.ps1
# El banco completo (tests\pruebas-guia-red.ps1) ejecuta los bloques en un
# equipo real; véase README.md.
$ErrorActionPreference = 'Stop'
$raiz = Split-Path -Parent $PSScriptRoot
$src = Join-Path $raiz 'src\guia-redes-powershell.tex'
$dir = Join-Path $raiz 'build\bloques'
$fallos = 0
Write-Host "PowerShell $($PSVersionTable.PSVersion) ($($PSVersionTable.PSEdition))"

$python = Get-Command python, python3 -ErrorAction Ignore | Select-Object -First 1
if (-not $python) { Write-Error 'Hace falta Python 3 para extraer los bloques de la guía.' }
& $python.Source (Join-Path $PSScriptRoot 'herramientas\extraer.py') $src $dir
if ($LASTEXITCODE) { exit 1 }
$bloques = Get-ChildItem -Path $dir -Filter '*.ps1' | Sort-Object Name
$scriptsDir = Join-Path $raiz 'scripts'
$scripts = if (Test-Path $scriptsDir) { Get-ChildItem -Path $scriptsDir -Filter '*.ps1' | Sort-Object Name } else { @() }
$archivos = @($bloques) + @($scripts)

Write-Host '== Sintaxis'
$errores = 0
foreach ($f in $archivos) {
    $tok = $null; $err = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tok, [ref]$err)
    foreach ($e in $err) { $errores++; Write-Host ('  {0} línea {1}: {2}' -f $f.Name, $e.Extent.StartLineNumber, $e.Message) }
}
if ($errores) { $fallos++; Write-Host "  FALLO  $errores errores de sintaxis" }
else { Write-Host "  ok     $($bloques.Count) bloques y $($scripts.Count) scripts sin errores de sintaxis" }

Write-Host '== Compatibilidad entre Windows PowerShell 5.1 y PowerShell 7'
$psa = Get-Module -ListAvailable PSScriptAnalyzer | Sort-Object Version -Descending | Select-Object -First 1
if (-not $psa) {
    Write-Host '  aviso  PSScriptAnalyzer no está instalado; se omite (Install-Module PSScriptAnalyzer -Scope CurrentUser)'
} else {
    Import-Module $psa.Path
    $perfiles = @(
        'win-48_x64_10.0.17763.0_5.1.17763.316_x64_4.0.30319.42000_framework'
        'win-4_x64_10.0.18362.0_7.0.0_x64_3.1.2_core'
    )
    $ajustes = @{ Rules = @{
        PSUseCompatibleCommands = @{ Enable = $true; TargetProfiles = $perfiles }
        PSUseCompatibleSyntax = @{ Enable = $true; TargetVersions = @('5.1', '7.0') }
        PSUseCompatibleTypes = @{ Enable = $true; TargetProfiles = $perfiles }
    } }
    $reglas = 'PSUseCompatibleCommands', 'PSUseCompatibleSyntax', 'PSUseCompatibleTypes'
    # Control: una orden que no existe en PowerShell 7 debe detectarse; si no,
    # las reglas no se están aplicando y un cero no significaría nada.
    $control = Join-Path $raiz 'build\control-compat.ps1'
    Set-Content -Path $control -Value 'Get-WmiObject Win32_OperatingSystem' -Encoding UTF8
    $c = @(Invoke-ScriptAnalyzer -Path $control -Settings $ajustes -IncludeRule $reglas)
    Remove-Item $control
    if (-not $c.Count) { $fallos++; Write-Host '  FALLO  las reglas de compatibilidad no detectan el caso de control' }
    $avisos = foreach ($f in $archivos) {
        Invoke-ScriptAnalyzer -Path $f.FullName -Settings $ajustes -IncludeRule $reglas |
            ForEach-Object { '  {0}:{1} [{2}] {3}' -f $f.Name, $_.Line, $_.RuleName, $_.Message }
    }
    if ($avisos) { $fallos++; $avisos | Write-Host; Write-Host "  FALLO  $(@($avisos).Count) avisos de compatibilidad" }
    else { Write-Host "  ok     sin avisos de compatibilidad (PSScriptAnalyzer $($psa.Version); caso de control detectado)" }
}

Write-Host ''
if ($fallos) { Write-Host "Comprobaciones fallidas: $fallos"; exit 1 }
Write-Host 'Todas las comprobaciones superadas.'
