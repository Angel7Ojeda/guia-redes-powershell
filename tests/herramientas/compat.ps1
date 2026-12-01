param([string]$Carpeta, [string]$Modulo)
Import-Module $Modulo -Force
$perfiles = @(
    'win-48_x64_10.0.17763.0_5.1.17763.316_x64_4.0.30319.42000_framework'
    'win-4_x64_10.0.18362.0_7.0.0_x64_3.1.2_core'
)
$ajustes = @{
    Rules = @{
        PSUseCompatibleCommands = @{ Enable = $true; TargetProfiles = $perfiles }
        PSUseCompatibleSyntax = @{ Enable = $true; TargetVersions = @('5.1', '7.0') }
        PSUseCompatibleTypes = @{ Enable = $true; TargetProfiles = $perfiles }
    }
}
$reglas = 'PSUseCompatibleCommands', 'PSUseCompatibleSyntax', 'PSUseCompatibleTypes'
$total = 0
foreach ($f in Get-ChildItem -Path $Carpeta -Filter '*.ps1' | Sort-Object Name) {
    $r = Invoke-ScriptAnalyzer -Path $f.FullName -Settings $ajustes -IncludeRule $reglas
    foreach ($x in $r) {
        $total++
        '{0}:{1} [{2}] {3}' -f $f.Name, $x.Line, $x.RuleName, $x.Message
    }
}
"Avisos de compatibilidad: $total"
