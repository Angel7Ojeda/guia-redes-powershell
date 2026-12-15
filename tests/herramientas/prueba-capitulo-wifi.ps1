$ErrorActionPreference = 'Stop'
$fallos = 0
function Prueba($n, $ok) { if ($ok) { "OK    $n" } else { $script:fallos++; "FALLO $n" } }
$dir = Split-Path $PSCommandPath
$scripts = Resolve-Path (Join-Path $dir '..\..\scripts')

# --- netsh, Start-Process y Start-Sleep simulados (salida en español y en inglés)
$global:idioma = 'es'
function global:Start-Process { }
function global:Start-Sleep { }
function global:netsh {
    $a = $args -join ' '
    if ($a -eq 'wlan show interfaces') {
        if ($idioma -eq 'es') { @('    Nombre                 : Wi-Fi', '    Canal                  : 36', '    Señal                  : 84%', '    Velocidad de recepción (Mbps) : 960') }
        else { @('    Name                   : Wi-Fi', '    Channel                : 36', '    Signal                 : 84%') }
    } elseif ($a -eq 'wlan show networks mode=bssid') {
        if ($idioma -eq 'es') {
@'
Nombre de interfaz : Wi-Fi
SSID 1 : Casa
    Autenticación           : WPA2-Personal
    BSSID 1                 : aa:bb:cc:dd:ee:01
         Señal             : 90%
         Tipo de radio      : 802.11ax
         Banda              : 5 GHz
         Canal              : 36
         Uso del canal      : 40 (15 %)
    BSSID 2                 : aa:bb:cc:dd:ee:02
         Señal             : 70%
         Banda              : 2,4 GHz
         Canal              : 6
SSID 2 : Vecino
    BSSID 1                 : 11:22:33:44:55:66
         Señal             : 40%
         Banda              : 2,4 GHz
         Canal              : 6
SSID 3 : Otro
    BSSID 1                 : 11:22:33:44:55:77
         Señal             : 30%
         Banda              : 2,4 GHz
         Canal              : 11
'@ -split "`n"
        } else {
@'
SSID 1 : Home
    BSSID 1                 : aa:bb:cc:dd:ee:01
         Signal             : 90%
         Band               : 6 GHz
         Channel            : 5
         Channel Utilization: 12 (4 %)
'@ -split "`n"
        }
    } elseif ($a -eq 'wlan export profile') {
        $p1 = '<?xml version="1.0"?><WLANProfile xmlns="http://www.microsoft.com/networking/WLAN/profile/v1"><name>Cafe Libre</name><SSIDConfig><SSID><name>Cafe Libre</name></SSID></SSIDConfig><connectionType>ESS</connectionType><connectionMode>auto</connectionMode><MSM><security><authEncryption><authentication>open</authentication><encryption>none</encryption><useOneX>false</useOneX></authEncryption></security></MSM></WLANProfile>'
        $p2 = '<?xml version="1.0"?><WLANProfile xmlns="http://www.microsoft.com/networking/WLAN/profile/v1"><name>Casa</name><SSIDConfig><SSID><name>Casa</name></SSID></SSIDConfig><connectionType>ESS</connectionType><connectionMode>auto</connectionMode><MSM><security><authEncryption><authentication>WPA3SAE</authentication><encryption>AES</encryption><useOneX>false</useOneX></authEncryption></security></MSM></WLANProfile>'
        $p3 = '<?xml version="1.0"?><WLANProfile xmlns="http://www.microsoft.com/networking/WLAN/profile/v1"><name>Viejo</name><SSIDConfig><SSID><name>Viejo</name></SSID></SSIDConfig><connectionMode>manual</connectionMode><MSM><security><authEncryption><authentication>WPAPSK</authentication><encryption>TKIP</encryption><useOneX>false</useOneX></authEncryption></security></MSM></WLANProfile>'
        $p4 = '<?xml version="1.0"?><WLANProfile xmlns="http://www.microsoft.com/networking/WLAN/profile/v1"><name>LegacyTKIP</name><SSIDConfig><SSID><name>LegacyTKIP</name></SSID></SSIDConfig><connectionMode>auto</connectionMode><MSM><security><authEncryption><authentication>WPA2PSK</authentication><encryption>TKIP</encryption><useOneX>false</useOneX></authEncryption></security></MSM></WLANProfile>'
        Set-Content -Path 'Wi-Fi-Cafe Libre.xml' -Value $p1
        Set-Content -Path 'Wi-Fi-Casa.xml' -Value $p2
        Set-Content -Path 'Wi-Fi-Viejo.xml' -Value $p3
        Set-Content -Path 'Wi-Fi-LegacyTKIP.xml' -Value $p4
        'exportado'
    } elseif ($a -like 'wlan set profileparameter*') {
        $global:llamadas += , $args
    }
}
$env:TEMP = [IO.Path]::GetTempPath()

# --- dBm (respaldo desde porcentaje cuando no hay línea Rssi)
$s = ($(. (Join-Path $scripts 'senal-wifi-dbm.ps1')) | Out-String)
Prueba 'dBm es: 84% -> -58 dBm' ($s -match 'Senal 84 % = aprox. -58 dBm')
$idioma = 'en'
$s = ($(. (Join-Path $scripts 'senal-wifi-dbm.ps1')) | Out-String)
Prueba 'dBm en' ($s -match 'aprox. -58 dBm')

# --- canales
$idioma = 'es'
. (Join-Path $scripts 'canales-wifi.ps1') | Out-Null
Prueba 'es: 4 BSSID' ($redes.Count -eq 4)
$c6 = $redes | Where-Object { $_.Canal -eq 6 }
Prueba 'es: canal 6 con 2 AP' (@($c6).Count -eq 2)
Prueba 'es: banda 2,4 GHz' ($c6[0].Banda -eq '2,4 GHz')
Prueba 'es: senal no pisada por uso del canal' (($redes | Where-Object BSSID -eq 'aa:bb:cc:dd:ee:01').Senal -eq 90)
$t = $(. (Join-Path $scripts 'canales-wifi.ps1')) | Out-String -Width 200
Prueba 'es: tabla con "2,4 GHz, 6"' ($t -match '2,4 GHz, 6\s+2\s+70')
$idioma = 'en'
. (Join-Path $scripts 'canales-wifi.ps1') | Out-Null
Prueba 'en: 6 GHz canal 5 senal 90' ($redes.Count -eq 1 -and $redes[0].Canal -eq 5 -and $redes[0].Banda -eq '6 GHz' -and $redes[0].Senal -eq 90)

# --- auditoría de perfiles (incluye WPA2PSK + TKIP como obsoleto)
$t = $(. (Join-Path $scripts 'auditoria-perfiles-wifi.ps1')) | Out-String -Width 200
Prueba 'auditoria: Cafe Libre ALTO abierta' ($t -match 'Cafe Libre\s+open\s+none\s+auto\s+ALTO: abierta y automatica')
Prueba 'auditoria: Viejo ALTO obsoleta' ($t -match 'Viejo\s+WPAPSK\s+TKIP\s+manual\s+ALTO: seguridad obsoleta')
Prueba 'auditoria: WPA2PSK+TKIP ALTO obsoleta' ($t -match 'LegacyTKIP\s+WPA2PSK\s+TKIP\s+auto\s+ALTO: seguridad obsoleta')
Prueba 'auditoria: Casa Correcta' ($t -match 'Casa\s+WPA3SAE\s+AES\s+auto\s+Correcta')
Prueba 'auditoria: limpia carpeta' (-not (Test-Path $carpeta))

# --- paso a manual
$global:llamadas = @()
$t = $(. (Join-Path $scripts 'perfiles-abiertos-manual.ps1')) | Out-String
Prueba 'manual: solo Cafe Libre' ($llamadas.Count -eq 1 -and ($llamadas[0] -join ' ') -eq 'wlan set profileparameter name=Cafe Libre connectionmode=manual')
Prueba 'manual: limpia carpeta' (-not (Test-Path $carpeta))

# --- mediana (bufferbloat) con Ping simulado
$codigo = Get-Content (Join-Path $scripts 'prueba-bufferbloat.ps1') -Raw
$funcion = [regex]::Match($codigo, '(?s)function Get-LatenciaMediana.*?\n\}').Value
$global:serie = [System.Collections.Queue]::new()
$p = [pscustomobject]@{}
$p | Add-Member ScriptMethod Send { param($d, $t) $v = $serie.Dequeue(); [pscustomobject]@{ Status = $(if ($v -lt 0) { 'TimedOut' } else { 'Success' }); RoundtripTime = $v } }
. ([scriptblock]::Create($funcion))
@(30, 10, 20, -1, 40) | ForEach-Object { $serie.Enqueue($_) }
Prueba 'mediana con un fallo' ((Get-LatenciaMediana 5) -eq 20)
@(5, 7, 9, 11) | ForEach-Object { $serie.Enqueue($_) }
Prueba 'mediana par' ((Get-LatenciaMediana 4) -eq 7)
"Fallos: $fallos"
if ($fallos) { exit 1 }
