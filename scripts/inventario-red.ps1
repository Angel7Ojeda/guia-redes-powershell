# inventario-red.ps1
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, Apéndice A)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

# =====================================================================
# inventario-red.ps1 - Inventario de los equipos de la red local
# Windows PowerShell 5.1 o PowerShell 7 en Windows. Usuario estándar.
# Resultado: tabla en pantalla y archivo CSV en la carpeta del usuario.
# =====================================================================

# --- Configuración
$EsperaMs = 700 # espera por ping, en milisegundos
$ArchivoOui = Join-Path $env:USERPROFILE 'oui.csv' # opcional
$ArchivoCsv = Join-Path $env:USERPROFILE 'inventario-red.csv'

# --- Función auxiliar: tipo de dirección MAC
function Get-TipoMac ([string]$Mac) {
    $hex = $Mac -replace '[^0-9A-Fa-f]', ''
    if ($hex.Length -lt 2 -or $hex -match '^0+$') { return 'Desconocida' }
    $o = [Convert]::ToInt32($hex.Substring(0, 2), 16)
    if ($o -band 1) { return 'Multidifusion' }
    if ($o -band 2) { return 'Aleatoria o local' }
    return 'Global (de fabrica)'
}

# --- 1. Interfaz principal y subred
$cfg = Get-NetIPConfiguration |
    Where-Object { $_.IPv4DefaultGateway -and $_.NetAdapter.Status -eq 'Up' } |
    Select-Object -First 1
if (-not $cfg) { throw 'No hay ninguna interfaz conectada con puerta de enlace.' }
$dir = $cfg.IPv4Address | Select-Object -First 1
$gw = ($cfg.IPv4DefaultGateway | Select-Object -First 1).NextHop
$prefijo = [int]$dir.PrefixLength
if ($prefijo -gt 30) { throw "Prefijo /$prefijo sin subred que explorar." }
$b = ([IPAddress]$dir.IPAddress).GetAddressBytes()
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
Write-Host "Explorando $hosts direcciones en $($cfg.InterfaceAlias)..."

# --- 2. Dos pasadas de barrido asíncrono en lotes de 64
$ips = @(foreach ($i in 0..($hosts - 1)) {
    $x = [BitConverter]::GetBytes([uint32]($inicio + $i))
    [Array]::Reverse($x)
    [IPAddress]::new($x).IPAddressToString
})
$vivos = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($pasada in 1..2) {
    $pend = @($ips | Where-Object { -not $vivos.Contains($_) })
    for ($k = 0; $k -lt $pend.Count; $k += 64) {
        $lote = @($pend[$k..([math]::Min($k + 63, $pend.Count - 1))])
        $pings = @(foreach ($d in $lote) {
            New-Object System.Net.NetworkInformation.Ping
        })
        try {
            $tareas = @(for ($j = 0; $j -lt $lote.Count; $j++) {
                $pings[$j].SendPingAsync($lote[$j], $EsperaMs)
            })
            try {
                [Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]$tareas)
            } catch { }
            for ($j = 0; $j -lt $lote.Count; $j++) {
                $t = $tareas[$j]
                if ($t.Status -eq 'RanToCompletion' -and
                    $t.Result.Status -eq 'Success') {
                    [void]$vivos.Add($lote[$j])
                }
            }
        } finally {
            foreach ($p in $pings) { $p.Dispose() }
        }
    }
}

# --- 3. Caché de vecinos de la misma subred
Start-Sleep -Milliseconds 500
$enSubred = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($d in $ips) { [void]$enSubred.Add($d) }
$indice = $cfg.InterfaceIndex
$vecinos = @(Get-NetNeighbor -AddressFamily IPv4 -InterfaceIndex $indice |
    Where-Object {
        $_.State -in 'Reachable', 'Stale', 'Delay', 'Probe' -and
        $enSubred.Contains($_.IPAddress)
    })
$macs = @{}; $estados = @{}
foreach ($v in $vecinos) {
    $macs[$v.IPAddress] = $v.LinkLayerAddress
    $estados[$v.IPAddress] = $v.State.ToString()
}
$todas = @(@($vivos) + @($macs.Keys) | Sort-Object { [version]$_ } -Unique)

# --- 4. Nombres por resolución inversa (sistema + DNS del router)
$tareasDns = @{}
foreach ($ip in $todas) {
    $tareasDns[$ip] = [System.Net.Dns]::GetHostEntryAsync($ip)
}
$lista = [Threading.Tasks.Task[]]@($tareasDns.Values)
try { [void][Threading.Tasks.Task]::WaitAll($lista, 5000) } catch { }

# --- 5. Tabla de fabricantes (solo si existe oui.csv)
$tabla = @{}
if (Test-Path -Path $ArchivoOui) {
    Import-Csv -Path $ArchivoOui -Encoding UTF8 |
        ForEach-Object { $tabla[$_.Assignment] = $_.'Organization Name' }
}

# --- 6. Resultado
$resultado = foreach ($ip in $todas) {
    $mac = $macs[$ip]
    $estado = $estados[$ip]
    $nota = ''
    if ($ip -eq $dir.IPAddress) {
        $mac = $cfg.NetAdapter.MacAddress
        $estado = 'Local'
        $nota = 'Este equipo'
    }
    if ($ip -eq $gw) { $nota = 'Puerta de enlace' }
    $nombre = $null
    $t = $tareasDns[$ip]
    if ($t.Status -eq 'RanToCompletion' -and $t.Result.HostName -ne $ip) {
        $nombre = $t.Result.HostName
    } elseif ($gw) {
        $opc = @{
            Name = $ip; Type = 'PTR'; Server = $gw
            QuickTimeout = $true; ErrorAction = 'Ignore'
        }
        $ptr = Resolve-DnsName @opc |
            Where-Object Type -eq 'PTR' | Select-Object -First 1
        if ($ptr) { $nombre = $ptr.NameHost }
    }
    $fabricante = $null
    $hex = if ($mac) { $mac -replace '[^0-9A-Fa-f]', '' } else { '' }
    if ($hex.Length -ge 6 -and $tabla.Count) {
        $fabricante = $tabla[$hex.Substring(0, 6).ToUpper()]
    }
    [pscustomobject]@{
        IP = $ip
        MAC = $mac
        EstadoARP = $estado
        TipoMAC = Get-TipoMac $mac
        Fabricante = $fabricante
        Nombre = $nombre
        Ping = $vivos.Contains($ip)
        Nota = $nota
    }
}
$resultado | Format-Table -AutoSize
$opcCsv = @{ Path = $ArchivoCsv; NoTypeInformation = $true; Encoding = 'UTF8' }
$resultado | Export-Csv @opcCsv -UseCulture
Write-Host "$(@($resultado).Count) equipos. Inventario guardado en $ArchivoCsv"
