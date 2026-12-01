# Fase 3 (solo lectura, elevado): estado de OpenSSH.Client y alternativas para
# PowerShell 7, donde Get-WindowsCapability falla con "Clase no registrada".
# Se ejecuta en 5.1 y se relanza en 7. Resultado: resultados/fase3-openssh-ps<v>.json
param([switch]$Hijo)
$v = $PSVersionTable.PSVersion.Major
$r = [ordered]@{ Version = $PSVersionTable.PSVersion.ToString()
    Elevado = (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) }
try { $c = Get-WindowsCapability -Online -Name 'OpenSSH.Client*' -ErrorAction Stop; $r.Directo = "$($c.Name) $($c.State)" }
catch { $r.Directo = "ERROR: $($_.Exception.Message.Trim()) [$($_.FullyQualifiedErrorId)]" }
$r.ModuloDism = (Get-Module Dism -ListAvailable | Select-Object -First 1 | ForEach-Object { "$($_.Version) $($_.ModuleBase)" })
if ($v -ge 6) {
    try {
        Import-Module Dism -UseWindowsPowerShell -ErrorAction Stop -WarningAction SilentlyContinue
        $c = Get-WindowsCapability -Online -Name 'OpenSSH.Client*' -ErrorAction Stop
        $r.ConUseWindowsPowerShell = "$($c.Name) $($c.State)"
    } catch { $r.ConUseWindowsPowerShell = "ERROR: $($_.Exception.Message.Trim())" }
}
$d = dism.exe /Online /Get-CapabilityInfo /CapabilityName:OpenSSH.Client~~~~0.0.1.0
$r.DismExe_Codigo = $LASTEXITCODE
$r.DismExe_Estado = ($d | Where-Object { $_ -match '^\s*(Estado|State)\s*:' } | Select-Object -First 1) -replace '^\s+', ''
$sal = Join-Path ((Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path) "docs\verificacion\resultados\fase3-openssh-ps$v.json"
$r | ConvertTo-Json | Set-Content -Path $sal -Encoding UTF8
$r | ConvertTo-Json
if (-not $Hijo -and $v -lt 6) {
    $pw = Get-Command pwsh -ErrorAction Ignore | Select-Object -First 1
    if ($pw) { & $pw.Source -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -Hijo }
}
