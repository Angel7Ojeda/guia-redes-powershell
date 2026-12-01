# Diagnostico de solo lectura del capitulo Wi-Fi (fase 2): bloques 88, 89 y 96.
# Aplica la logica de cada bloque a la salida real de netsh y la compara con
# un analisis independiente. Solo informa de recuentos, titulos de campo
# (sin sus valores) y de la senal, banda y canal del enlace propio.
# Nunca muestra SSID, BSSID, MAC, IP ni claves.
param([string]$Json)
$r = [ordered]@{ Version = $PSVersionTable.PSVersion.ToString(); Idioma = (Get-UICulture).Name }

function Get-Titulo([string]$l) {
    if ($l -match '^\s*([^:]+?)\s*:') {
        $t = $Matches[1]
        $t = $t -replace '\b\d+\b', 'N'   # "SSID 3" -> "SSID N"
        if ($t -match '([0-9a-f]{2}:){2}') { return $null }
        return $t
    }
}

# ---------- B088: estado del enlace y conversion a dBm
$info = netsh wlan show interfaces
$r.B088_Titulos = @($info | ForEach-Object { Get-Titulo $_ } | Where-Object { $_ } | Select-Object -Unique)
$m = $info | Select-String -Pattern '(\d{1,3})\s*%' | Select-Object -First 1
$r.B088_LineaPorcentaje = if ($m) { Get-Titulo $m.Line } else { $null }
$q = if ($m) { [int]$m.Matches[0].Groups[1].Value } else { $null }
$r.B088_Porcentaje = $q
$r.B088_dBmFormula = if ($null -ne $q) { -100 + $q / 2 } else { $null }
$rssi = $info | Where-Object { $_ -match '^\s*Rssi\s*:\s*(-?\d+)' } | Select-Object -First 1
$r.B088_RssiNetsh = if ($rssi -and $rssi -match ':\s*(-?\d+)') { [int]$Matches[1] } else { $null }
foreach ($campo in 'Banda|Band', 'Canal|Channel', 'Tipo de radio|Radio type') {
    $l = $info | Where-Object { $_ -match "^\s*($campo)\s*:" } | Select-Object -First 1
    $r["B088_$(($campo -split '\|')[0])"] = if ($l) { ($l -split ':', 2)[1].Trim() } else { $null }
}

# ---------- B089: puntos de acceso por banda y canal (logica identica al bloque)
$salida = netsh wlan show networks mode=bssid
$r.B089_LineasSalida = @($salida).Count
$r.B089_AvisoUbicacion = [bool]($salida -match '(?i)ubicaci|location')
$redes = @()
$ap = $null
$origen = @{}
foreach ($l in $salida) {
    if ($l -match '([0-9a-f]{2}:){5}[0-9a-f]{2}') {
        $ap = [pscustomobject]@{ BSSID = $Matches[0]; Senal = $null
            Banda = $null; Canal = $null }
        $redes += $ap
    } elseif ($ap -and $null -eq $ap.Senal -and $l -match '(\d{1,3})\s*%') {
        $ap.Senal = [int]$Matches[1]; $origen['Senal:' + (Get-Titulo $l)]++
    } elseif ($ap -and $l -match '(\d+(?:[.,]\d+)?)\s*GHz') {
        $ap.Banda = $Matches[1] + ' GHz'; $origen['Banda:' + (Get-Titulo $l)]++
    } elseif ($ap -and $l -match '^\s*(Canal|Channel)\s*:\s*(\d+)\s*$') {
        $ap.Canal = [int]$Matches[2]; $origen['Canal:' + (Get-Titulo $l)]++
    }
}
# Analisis independiente: contar lineas por su titulo
$tit = @($salida | ForEach-Object { Get-Titulo $_ } | Where-Object { $_ })
$r.B089_Titulos = @($tit | Select-Object -Unique)
$r.B089_LineasBSSID = @($salida | Where-Object { $_ -match '^\s*BSSID\s+\d+\s*:' }).Count
$r.B089_LineasSenal = @($tit | Where-Object { $_ -match '^(Se.al|Signal)$' }).Count
$r.B089_LineasBanda = @($tit | Where-Object { $_ -match '^(Banda|Band)$' }).Count
$r.B089_LineasCanal = @($tit | Where-Object { $_ -match '^(Canal|Channel)$' }).Count
$r.B089_LineasConPorcentaje = @($salida | Where-Object { $_ -match '\d\s*%' }).Count
$r.B089_LineasConGHz = @($salida | Where-Object { $_ -match 'GHz' }).Count
$r.B089_APs = $redes.Count
$r.B089_APsConSenal = @($redes | Where-Object { $null -ne $_.Senal }).Count
$r.B089_APsConBanda = @($redes | Where-Object { $_.Banda }).Count
$r.B089_APsConCanal = @($redes | Where-Object { $_.Canal }).Count
$r.B089_OrigenCampos = $origen
$r.B089_Bandas = @($redes | Group-Object Banda | ForEach-Object { "$($_.Name)=$($_.Count)" })
$r.B089_CanalesCoherentes = @($redes | Where-Object {
    ($_.Banda -match '^2[.,]4' -and $_.Canal -ge 1 -and $_.Canal -le 14) -or
    ($_.Banda -match '^5 ' -and $_.Canal -ge 32 -and $_.Canal -le 177) -or
    ($_.Banda -match '^6 ' -and $_.Canal -ge 1 -and $_.Canal -le 233) }).Count
$r.B089_SenalEnRango = @($redes | Where-Object { $_.Senal -ge 0 -and $_.Senal -le 100 }).Count
$r.B089_Grupos = @($redes | Where-Object { $_.Canal } | Group-Object Banda, Canal).Count
# Clave para el lector: el porcentaje que se toma es el de la linea Senal?
$r.B089_PrimerPorcentajeEsSenal = ($origen.Keys | Where-Object { $_ -like 'Senal:*' } | ForEach-Object { $_ -match '^Senal:(Se.al|Signal)$' }) -notcontains $false

# ---------- B096: auditoria de perfiles (logica identica) frente a clasificacion independiente
$carpeta = Join-Path $env:TEMP ('perfiles-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $carpeta | Out-Null
Push-Location -Path $carpeta
netsh wlan export profile | Out-Null
Pop-Location
$filas = Get-ChildItem -Path $carpeta -Filter '*.xml' | ForEach-Object {
    $x = New-Object System.Xml.XmlDocument
    $x.Load($_.FullName)
    $p = $x.WLANProfile
    $aut = $p.MSM.security.authEncryption.authentication
    $riesgo = ''
    if ($aut -eq 'open' -and $p.connectionMode -eq 'auto') {
        $riesgo = 'ALTO: abierta y automatica'
    } elseif ($aut -match '^(shared|WPA|WPAPSK)$') {
        $riesgo = 'ALTO: seguridad obsoleta'
    } elseif ($aut -eq 'open') {
        $riesgo = 'Medio: abierta'
    } elseif ($aut -eq 'WPA2PSK') {
        $riesgo = 'Bajo: pase a WPA3 si el router lo admite'
    }
    [pscustomobject]@{
        Seguridad = $aut
        Cifrado = $p.MSM.security.authEncryption.encryption
        Conexion = $p.connectionMode
        Riesgo = $riesgo
        ClaveProtegida = $p.MSM.security.sharedKey.protected
        TieneClave = [bool]$p.MSM.security.sharedKey
    }
}
Remove-Item -Path $carpeta -Recurse -Force
$r.B096_Perfiles = @($filas).Count
$r.B096_Combinaciones = @($filas | Group-Object Seguridad, Cifrado, Conexion, Riesgo |
    ForEach-Object { "$($_.Name) => $($_.Count)" })
$r.B096_ClavesEnClaroEnExport = @($filas | Where-Object { $_.TieneClave -and $_.ClaveProtegida -ne 'true' }).Count
$r.B096_WEPmalClasificados = @($filas | Where-Object { $_.Cifrado -eq 'WEP' -and $_.Riesgo -notmatch 'obsoleta' }).Count
$r.B096_SinClasificar = @($filas | Where-Object { -not $_.Riesgo } | Group-Object Seguridad | ForEach-Object { "$($_.Name)=$($_.Count)" })

$texto = $r | ConvertTo-Json -Depth 4
if ($Json) { $texto | Set-Content -Path $Json -Encoding UTF8 }
$texto
