# Fase 5: provoca el aviso de permiso de ubicacion de netsh (Windows 11 24H2+).
# Deniega durante unos segundos el acceso a la ubicacion de las aplicaciones de
# escritorio del usuario actual (HKCU ... ConsentStore\location\NonPackaged),
# ejecuta netsh wlan show networks, restaura el valor original y lo verifica.
# Solo guarda el mensaje (sin nombres de redes). Resultado: resultados/fase5-ubicacion.json
$clave = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location\NonPackaged'
$oem = [Text.Encoding]::GetEncoding([Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage)
function Invoke-Netsh {
    $psi = New-Object Diagnostics.ProcessStartInfo 'netsh.exe', 'wlan show networks'
    $psi.UseShellExecute = $false; $psi.RedirectStandardOutput = $true; $psi.CreateNoWindow = $true
    $psi.StandardOutputEncoding = $oem
    $p = [Diagnostics.Process]::Start($psi); $o = $p.StandardOutput.ReadToEnd(); $p.WaitForExit()
    @($o -split "`r?`n" | Where-Object { $_.Trim() })
}
$r = [ordered]@{ Fecha = (Get-Date).ToString('s') }
$r.ClaveExiste = Test-Path $clave
$orig = (Get-ItemProperty -Path $clave -Name Value -ErrorAction Ignore).Value
$r.ValorOriginal = $orig
$antes = Invoke-Netsh
$r.AntesLineasSSID = @($antes | Where-Object { $_ -match '^\s*SSID\s+\d+\s*:' }).Count
try {
    if (-not $r.ClaveExiste) { New-Item -Path $clave -Force | Out-Null }
    Set-ItemProperty -Path $clave -Name Value -Value 'Deny'
    Start-Sleep -Seconds 1
    $durante = Invoke-Netsh
    $r.DuranteLineasSSID = @($durante | Where-Object { $_ -match '^\s*SSID\s+\d+\s*:' }).Count
    # solo las lineas que no son datos de redes
    $r.DuranteMensaje = @($durante | Where-Object { $_ -notmatch '^\s*(SSID|Tipo de red|Autenticaci|Cifrado|Nombre de interfaz|Hay \d+ redes)' } |
        ForEach-Object { $_.Trim() })
} finally {
    if ($null -ne $orig) { Set-ItemProperty -Path $clave -Name Value -Value $orig }
    elseif (-not $r.ClaveExiste) { Remove-Item -Path $clave -Force -ErrorAction Ignore }
    else { Remove-ItemProperty -Path $clave -Name Value -ErrorAction Ignore }
}
Start-Sleep -Seconds 1
$r.ValorFinal = (Get-ItemProperty -Path $clave -Name Value -ErrorAction Ignore).Value
$r.Restaurado = ("$($r.ValorFinal)" -eq "$orig") -and ((Test-Path $clave) -eq $r.ClaveExiste)
$r.DespuesLineasSSID = @(Invoke-Netsh | Where-Object { $_ -match '^\s*SSID\s+\d+\s*:' }).Count
$r | ConvertTo-Json -Depth 3 | Set-Content -Path (Join-Path ((Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path) 'docs\verificacion\resultados\fase5-ubicacion.json') -Encoding UTF8
$r | ConvertTo-Json -Depth 3
