# Fase 5 (2): repeticiones fiables y busqueda de cadenas de interfaz (solo lectura).
#  - Mensajes de ipconfig/ping decodificados con la pagina de codigos OEM de la consola.
#  - UTF-8 sin BOM: la salida del hijo se guarda en un archivo UTF-8 (sin pasar por la consola).
#  - Invoke-WebRequest sin -UseBasicParsing en 5.1 (aviso de seguridad de diciembre de 2025).
#  - "IEEE Registration Authority" en oui.csv.
#  - Cadenas en los recursos en espanol: permiso de ubicacion (netsh), aviso de pegado de
#    Windows Terminal y "Codificacion"/"UTF-8 con BOM" del Bloc de notas.
# Resultado: resultados/fase5-mensajes-2.json
$r = [ordered]@{}
$oem = [Text.Encoding]::GetEncoding([Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage)
function Invoke-Oem([string]$exe, [string]$args1) {
    $psi = New-Object Diagnostics.ProcessStartInfo $exe, $args1
    $psi.UseShellExecute = $false; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = $oem; $psi.StandardErrorEncoding = $oem; $psi.CreateNoWindow = $true
    $p = [Diagnostics.Process]::Start($psi); $o = $p.StandardOutput.ReadToEnd() + $p.StandardError.ReadToEnd(); $p.WaitForExit()
    ($o -split "`r?`n" | Where-Object { $_.Trim() }) -join ' | '
}
$r.PaginaOEM = $oem.CodePage
$r.IpconfigFlushdns = Invoke-Oem 'ipconfig.exe' '/flushdns'
$r.PingDF = (Invoke-Oem 'ping.exe' '-f -l 1473 -n 1 8.8.8.8') -split ' \| ' | Where-Object { $_ -match 'fragment' } | Select-Object -First 1
$r.NetstatB = Invoke-Oem 'netstat.exe' '-b -n'

$tmp = Join-Path $env:TEMP ('fase5b-' + [guid]::NewGuid().ToString('N')); New-Item -ItemType Directory -Path $tmp | Out-Null
$s = Join-Path $tmp 'tildes.ps1'; $f = Join-Path $tmp 'salida.txt'
[IO.File]::WriteAllText($s, "'canción' | Set-Content -Path '$f' -Encoding UTF8", (New-Object Text.UTF8Encoding $false))
& "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File $s
$r.UTF8SinBOM_PS51 = (Get-Content -Path $f -Encoding UTF8 -Raw).Trim()
$pw = Get-Command pwsh -ErrorAction Ignore | Select-Object -First 1
if ($pw) { & $pw.Source -NoProfile -ExecutionPolicy Bypass -File $s; $r.UTF8SinBOM_PS7 = (Get-Content -Path $f -Encoding UTF8 -Raw).Trim() }

$c = "try { Invoke-WebRequest -Uri 'https://www.wikipedia.org' -TimeoutSec 15 | Out-Null; 'sin aviso' } catch { `$_.Exception.Message }"
$r.IWRSinBasicParsing_PS51_NoInteractivo = ((& "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -Command $c 2>&1 | ForEach-Object { "$_" }) -join ' ') -replace '\s+', ' '

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$oui = Join-Path $tmp 'oui.csv'
try {
    Invoke-WebRequest -Uri 'https://standards-oui.ieee.org/oui/oui.csv' -OutFile $oui -UseBasicParsing -UserAgent 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36'
    $r.OUI_IEEERegistrationAuthority = @(Select-String -Path $oui -Pattern 'IEEE Registration Authority' -SimpleMatch).Count
} catch { $r.OUI_IEEERegistrationAuthority = "ERROR: $($_.Exception.Message)" }
Remove-Item -Path $tmp -Recurse -Force

function Find-Cadena([string[]]$archivos, [string]$patron) {
    foreach ($a in $archivos) {
        try { $b = [IO.File]::ReadAllBytes($a) } catch { continue }
        $t = [Text.Encoding]::Unicode.GetString($b)
        $m = [regex]::Matches($t, $patron)
        if ($m.Count) { return @($m | ForEach-Object { $_.Value } | Select-Object -Unique -First 3) | ForEach-Object { "$(Split-Path $a -Leaf): $_" } }
    }
    'no encontrada'
}
$mui = Get-ChildItem "$env:SystemRoot\System32\es-ES" -Filter '*.mui' -ErrorAction Ignore | Where-Object { $_.Name -match 'wlan|netsh|wifi|nwifi' } | ForEach-Object FullName
$r.MUI_Ubicacion = Find-Cadena $mui '[^\x00]{0,120}ubicaci[^\x00]{0,160}'
$r.MUI_Ubicacion_Ingles = Find-Cadena (Get-ChildItem "$env:SystemRoot\System32\en-US" -Filter '*.mui' -ErrorAction Ignore | Where-Object { $_.Name -match 'wlan|netsh' } | ForEach-Object FullName) '[^\x00]{0,40}location permission[^\x00]{0,80}'
$wt = Get-AppxPackage Microsoft.WindowsTerminal* -ErrorAction Ignore | Select-Object -First 1
$r.WindowsTerminal = if ($wt) { "$($wt.Version)" } else { 'no instalado' }
if ($wt) { $r.WT_AvisoPegar = Find-Cadena @(Get-ChildItem $wt.InstallLocation -Recurse -Filter '*.pri' -ErrorAction Ignore | ForEach-Object FullName) '[^\x00]{0,10}pegar texto que contiene[^\x00]{0,120}' }
$np = Get-AppxPackage Microsoft.WindowsNotepad -ErrorAction Ignore | Select-Object -First 1
$r.BlocDeNotas = if ($np) { "$($np.Version)" } else { 'no instalado' }
if ($np) {
    $pri = @(Get-ChildItem $np.InstallLocation -Recurse -Filter '*.pri' -ErrorAction Ignore | ForEach-Object FullName)
    $r.Notepad_UTF8BOM = Find-Cadena $pri 'UTF-8 con BOM'
    $r.Notepad_Codificacion = Find-Cadena $pri 'Codificaci[^\x00]{0,3}n[^\x00]{0,20}'
}
$r | ConvertTo-Json -Depth 3 | Set-Content -Path (Join-Path ((Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path) 'docs\verificacion\resultados\fase5-mensajes-2.json') -Encoding UTF8
$r | ConvertTo-Json -Depth 3
