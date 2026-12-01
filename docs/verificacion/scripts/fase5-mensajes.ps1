# Fase 5: provoca de forma inocua los mensajes que la guia cita y guarda el texto
# exacto que muestra este Windows. Se ejecuta sin elevar, en 5.1 y en 7.
# No cambia la configuracion (la politica de ejecucion y TLS solo en el proceso).
# Resultado: resultados/fase5-mensajes-ps<v>.json (anonimizado)
$ErrorActionPreference = 'Continue'
$v = $PSVersionTable.PSVersion.Major
$tmp = Join-Path $env:TEMP ('fase5-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null
$ipLocal = @((Get-NetIPAddress -AddressFamily IPv4 -ErrorAction Ignore).IPAddress)
$gw = @((Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction Ignore).NextHop)
function Limpiar([string]$t) {
    if (-not $t) { return $t }
    foreach ($x in @($env:USERNAME, $env:COMPUTERNAME, $tmp) + $ipLocal + $gw) { if ($x) { $t = $t.Replace($x, '<X>') } }
    ($t -replace '\s+', ' ').Trim()
}
function Capturar([scriptblock]$sb) {
    try { $o = & $sb 2>&1; Limpiar ((@($o) | ForEach-Object { "$_" }) -join ' | ') } catch { Limpiar $_.Exception.Message }
}
$r = [ordered]@{ Version = $PSVersionTable.PSVersion.ToString(); Idioma = (Get-UICulture).Name }
$exe = if ($v -ge 6) { (Get-Process -Id $PID).Path } else { "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" }

# 1. Politica de ejecucion Restricted (solo en el proceso hijo)
$s = Join-Path $tmp 'prueba.ps1'; Set-Content -Path $s -Value "'hola'"
$r.PoliticaEjecucion = Limpiar ((& $exe -NoProfile -ExecutionPolicy Restricted -File $s 2>&1 | ForEach-Object { "$_" }) -join ' ')

# 2. else huerfano (lo que ocurre al pegar linea a linea)
$r.ElseHuerfano = Capturar { & ([scriptblock]::Create('else { 1 }')) }

# 3. TLS antiguo
$r.TLS = Capturar {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls
    Invoke-WebRequest -Uri 'https://www.wikipedia.org' -UseBasicParsing -TimeoutSec 15 | Out-Null; 'sin error'
}
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# 4. GetHostEntry de un nombre inexistente
$r.GetHostEntry = Capturar { [Net.Dns]::GetHostEntry('noexiste.invalid') }

# 5. TXT grande a traves del DNS del router y contra un servidor publico
$r.TXT_Router = Capturar { $x = Resolve-DnsName -Name microsoft.com -Type TXT -ErrorAction Stop; "sin error ($(@($x).Count) registros)" }
$r.TXT_1111 = Capturar { $x = Resolve-DnsName -Name microsoft.com -Type TXT -Server 1.1.1.1 -ErrorAction Stop; "sin error ($(@($x).Count) registros)" }

# 6. Acceso denegado sin elevar (ordenes que solo leen o fallan antes de cambiar nada)
$r.Denegado_ipconfigFlush = Capturar { ipconfig /flushdns }
$r.Denegado_netstatB = (Capturar { netstat -b -n }) -replace '^(.{0,200}).*', '$1'
$r.Denegado_NetFirewallRule = Capturar { New-NetFirewallRule -DisplayName 'prueba-guia-denegada' -RemoteAddress 192.0.2.50 -Action Block -ErrorAction Stop | Out-Null }
Remove-NetFirewallRule -DisplayName 'prueba-guia-denegada' -ErrorAction Ignore
$r.Denegado_Get_WindowsCapability = Capturar { Get-WindowsCapability -Online -Name 'OpenSSH.Client*' -ErrorAction Stop | Out-Null }

# 7. Titulos de netsh en espanol (sin valores)
$perf = netsh wlan show profiles
$r.Netsh_PerfilTodosUsuarios = @($perf | Where-Object { $_ -match 'Perfil de todos los usuarios' }).Count
$r.Netsh_AllUserProfile = @($perf | Where-Object { $_ -match 'All User Profile' }).Count
$actual = ((netsh wlan show interfaces | Where-Object { $_ -match '^\s*Perfil\s*:' } | Select-Object -First 1) -split ':', 2)[1]
if ($actual) {
    $det = netsh wlan show profile name="$($actual.Trim())" key=clear
    $r.Netsh_TituloClave = @($det | Where-Object { $_ -match '^\s*([^:]*clave[^:]*)\s*:' } | ForEach-Object { $Matches[1].Trim() })
    Remove-Variable det
}

# 8. 401 y ping con DF
$r.Http401 = Capturar { try { Invoke-WebRequest -Uri 'https://httpbin.org/status/401' -UseBasicParsing -TimeoutSec 15 | Out-Null; 'sin error' } catch { 'Sin respuesta web: ' + $_.Exception.Message } }
$r.PingDF = Capturar { ping -f -l 1473 -n 1 8.8.8.8 | Where-Object { $_ -match 'fragment' } }

# 9. UTF-8 sin BOM leido por 5.1
$s2 = Join-Path $tmp 'tildes.ps1'
[IO.File]::WriteAllText($s2, "'canción'", (New-Object Text.UTF8Encoding $false))
$r.UTF8SinBOM = Limpiar ((& $exe -NoProfile -ExecutionPolicy Bypass -File $s2 2>&1 | ForEach-Object { "$_" }) -join ' ')

# 10. Invoke-WebRequest sin -UseBasicParsing en una consola no interactiva
$r.IWRSinBasicParsing = Limpiar ((& $exe -NoProfile -NonInteractive -Command "Invoke-WebRequest -Uri 'https://www.example.com' | Out-Null; 'sin aviso'" 2>&1 | ForEach-Object { "$_" }) -join ' ')

Remove-Item -Path $tmp -Recurse -Force
$sal = Join-Path ((Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path) "docs\verificacion\resultados\fase5-mensajes-ps$v.json"
$r | ConvertTo-Json -Depth 3 | Set-Content -Path $sal -Encoding UTF8
$r | ConvertTo-Json -Depth 3
