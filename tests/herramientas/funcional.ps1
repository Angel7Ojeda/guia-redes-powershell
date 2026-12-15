# Pruebas de la lógica portable de la guía (sin cmdlets exclusivos de Windows)
$fallos = 0
function Prueba($nombre, $obtenido, $esperado) {
    if ("$obtenido" -ceq "$esperado") { "OK   $nombre" }
    else { $script:fallos++; "FALLO $nombre -> obtenido '$obtenido', esperado '$esperado'" }
}

# 1. Cálculo de subred (mismo código que la guía, con valores simulados)
function Subred([string]$ip, [int]$prefijo) {
    $b = ([IPAddress]$ip).GetAddressBytes()
    [Array]::Reverse($b)
    $num = [int64][BitConverter]::ToUInt32($b, 0)
    $mascara = [int64]([math]::Pow(2, 32) - [math]::Pow(2, 32 - $prefijo))
    $red = $num -band $mascara
    $total = [int64][math]::Pow(2, 32 - $prefijo) - 2
    $inicio = $red + 1
    if ($total -gt 1022) {
        $fin = $red + $total - 1021
        $inicio = [math]::Max($red + 1, [math]::Min($num - 511, $fin))
    }
    $hosts = [int][math]::Min($total, 1022)
    $ips = @(foreach ($i in 0..($hosts - 1)) {
        $x = [BitConverter]::GetBytes([uint32]($inicio + $i))
        [Array]::Reverse($x)
        [IPAddress]::new($x).IPAddressToString
    })
    , $ips
}
$a = Subred '192.168.1.37' 24
Prueba '/24 cantidad' $a.Count 254
Prueba '/24 primera' $a[0] '192.168.1.1'
Prueba '/24 última' $a[-1] '192.168.1.254'
$a = Subred '10.20.37.200' 22
Prueba '/22 cantidad' $a.Count 1022
Prueba '/22 primera' $a[0] '10.20.36.1'
Prueba '/22 última' $a[-1] '10.20.39.254'
$a = Subred '172.16.5.9' 16
Prueba '/16 limitado' $a.Count 1022
Prueba '/16 centrado incluye propia IP' ($a -contains '172.16.5.9') 'True'
$a = Subred '172.16.0.10' 16
Prueba '/16 inicio acotado' $a[0] '172.16.0.1'
$a = Subred '192.168.0.130' 25
Prueba '/25 rango' "$($a[0])..$($a[-1])" '192.168.0.129..192.168.0.254'
$a = Subred '255.255.255.1' 24
Prueba 'dirección alta (uint32)' $a[-1] '255.255.255.254'

# 2. Lotes de 64
$ips = (Subred '10.0.0.5' 22)
$lotes = 0; $total = 0
for ($k = 0; $k -lt $ips.Count; $k += 64) {
    $lote = @($ips[$k..([math]::Min($k + 63, $ips.Count - 1))])
    $lotes++; $total += $lote.Count
}
Prueba 'lotes /22' "$lotes/$total" '16/1022'

# 3. Ordenación y unión sin duplicados
$vivos = @('192.168.1.10', '192.168.1.9', '192.168.1.100')
$macs = @{ '192.168.1.9' = 'AA'; '192.168.1.2' = 'BB' }
$todas = @(@($vivos) + @($macs.Keys) | Sort-Object { [version]$_ } -Unique)
Prueba 'unión ordenada' ($todas -join ',') '192.168.1.2,192.168.1.9,192.168.1.10,192.168.1.100'

# 4. Tipo de MAC
function Get-TipoMac ([string]$Mac) {
    $hex = $Mac -replace '[^0-9A-Fa-f]', ''
    if ($hex.Length -lt 2 -or $hex -match '^0+$') { return 'Desconocida' }
    $o = [Convert]::ToInt32($hex.Substring(0, 2), 16)
    if ($o -band 1) { return 'Multidifusion' }
    if ($o -band 2) { return 'Aleatoria o local' }
    return 'Global (de fabrica)'
}
Prueba 'MAC fábrica' (Get-TipoMac 'FC-FB-FB-01-FA-21') 'Global (de fabrica)'
Prueba 'MAC aleatoria' (Get-TipoMac 'DA-A1-19-00-00-01') 'Aleatoria o local'
Prueba 'MAC aleatoria 6' (Get-TipoMac '36-00-00-00-00-01') 'Aleatoria o local'
Prueba 'multidifusión' (Get-TipoMac '01-00-5E-00-00-FB') 'Multidifusion'
Prueba 'difusión' (Get-TipoMac 'FF-FF-FF-FF-FF-FF') 'Multidifusion'
Prueba 'vacía' (Get-TipoMac '') 'Desconocida'
Prueba 'ceros' (Get-TipoMac '00-00-00-00-00-00') 'Desconocida'
Prueba 'corta/no hex' (Get-TipoMac 'Z') 'Desconocida'

# 5. Fabricante desde CSV con el formato del IEEE
$csv = Join-Path ([IO.Path]::GetTempPath()) 'oui-prueba.csv'
@'
Registry,Assignment,Organization Name,Organization Address
MA-L,FCFBFB,"Cisco Systems, Inc",170 West Tasman Drive San Jose CA US 95134
MA-L,002272,American Micro-Fuel Device Corp.,2181 Buchanan Loop Ferndale WA US 98248
'@ | Set-Content -Path $csv -Encoding UTF8
$tabla = @{}
Import-Csv -Path $csv -Encoding UTF8 |
    ForEach-Object { $tabla[$_.Assignment] = $_.'Organization Name' }
function Get-Fabricante ([string]$Mac) {
    $hex = ($Mac -replace '[^0-9A-Fa-f]', '').ToUpper()
    if ($hex.Length -lt 6) { return $null }
    $tabla[$hex.Substring(0, 6)]
}
Prueba 'OUI guiones' (Get-Fabricante 'FC-FB-FB-01-FA-21') 'Cisco Systems, Inc'
Prueba 'OUI dos puntos minúsc.' (Get-Fabricante 'fc:fb:fb:01:fa:21') 'Cisco Systems, Inc'
Prueba 'OUI sin coincidencia' (Get-Fabricante 'DA-A1-19-00-00-01') ''
Prueba 'OUI corta' (Get-Fabricante 'FC') ''

# 6. Paquete mágico Wake-on-LAN
$mac = '00-11-22-33-44-55'
$bytes = $mac -split '[:-]' | ForEach-Object { [Convert]::ToByte($_, 16) }
$paquete = [byte[]]((,0xFF * 6) + ($bytes * 16))
Prueba 'WoL longitud' $paquete.Length 102
Prueba 'WoL cabecera' (($paquete[0..5] | ForEach-Object { $_.ToString('X2') }) -join '') 'FFFFFFFFFFFF'
Prueba 'WoL final' (($paquete[96..101] | ForEach-Object { $_.ToString('X2') }) -join '') '001122334455'

# 7. Test-PuertoTcp contra un puerto local abierto y otro cerrado
function Test-PuertoTcp ([string]$Equipo, [int]$Puerto, [int]$Ms = 1000) {
    $c = New-Object System.Net.Sockets.TcpClient
    try {
        return ($c.ConnectAsync($Equipo, $Puerto).Wait($Ms) -and $c.Connected)
    } catch { return $false } finally { $c.Close() }
}
$l = [System.Net.Sockets.TcpListener]::new([IPAddress]::Loopback, 0)
$l.Start()
$p = $l.LocalEndpoint.Port
Prueba 'puerto abierto' (Test-PuertoTcp '127.0.0.1' $p 1000) 'True'
$l.Stop()
Prueba 'puerto cerrado' (Test-PuertoTcp '127.0.0.1' $p 1000) 'False'

# 8. Concesiones DHCP de OpenWrt a objetos
$linea = '1733000000 aa:bb:cc:dd:ee:ff 192.168.1.23 telefono 01:aa:bb:cc:dd:ee:ff'
$c = $linea -split ' '
$o = [pscustomobject]@{ MAC = $c[1]; IP = $c[2]; Nombre = $c[3] }
Prueba 'dhcp.leases' "$($o.MAC) $($o.IP) $($o.Nombre)" 'aa:bb:cc:dd:ee:ff 192.168.1.23 telefono'

# 9. MAC aleatoria propia (comparación con PermanentAddress sin guiones)
$ad = [pscustomobject]@{ MacAddress = 'DA-A1-19-00-00-01'; PermanentAddress = 'FCFBFB01FA21' }
$fija = $ad.PermanentAddress
Prueba 'MAC propia aleatoria' ([bool]$fija -and ($ad.MacAddress -replace '-') -ne $fija) 'True'
$ad = [pscustomobject]@{ MacAddress = 'FC-FB-FB-01-FA-21'; PermanentAddress = 'FCFBFB01FA21' }
$fija = $ad.PermanentAddress
Prueba 'MAC propia de fábrica' ([bool]$fija -and ($ad.MacAddress -replace '-') -ne $fija) 'False'

# 10. Ping asíncrono por lotes (loopback)
$lote = @('127.0.0.1', '127.0.0.2')
$tareas = @(foreach ($d in $lote) {
    (New-Object System.Net.NetworkInformation.Ping).SendPingAsync($d, 1000)
})
try { [Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]$tareas) } catch { }
$ok = 0
for ($j = 0; $j -lt $lote.Count; $j++) {
    $t = $tareas[$j]
    if ($t.Status -eq 'RanToCompletion' -and $t.Result.Status -eq 'Success') { $ok++ }
}
"INFO ping asíncrono en loopback: $ok de $($lote.Count) con éxito (estado tarea: $($tareas[0].Status))"

# 11. Formato de los mensajes
$m = [pscustomobject]@{ Minimum = 10; Average = 12.345; Maximum = 20 }
Prueba 'resumen ping' ('Perdidos: {0}/30 min {1} ms media {2:N1} ms max {3} ms' -f 2, $m.Minimum, $m.Average, $m.Maximum) ('Perdidos: 2/30 min 10 ms media {0:N1} ms max 20 ms' -f 12.345)

"Fallos: $fallos"
if ($fallos) { exit 1 }
