# Barrido de la subred y lista de equipos activos (con o sin respuesta al ping)
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 5.2)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

# 1. Interfaz principal, su dirección y su prefijo
$cfg = Get-NetIPConfiguration |
    Where-Object { $_.IPv4DefaultGateway -and $_.NetAdapter.Status -eq 'Up' } |
    Select-Object -First 1
if (-not $cfg) { throw 'No hay interfaz conectada con puerta de enlace.' }
$dir = $cfg.IPv4Address | Select-Object -First 1
$prefijo = [int]$dir.PrefixLength
$indice = $cfg.InterfaceIndex
if ($prefijo -gt 30) { throw "Prefijo /$prefijo sin subred que explorar." }
# 2. Subred (en redes mayores a /22, ventana de 1022 IPs centrada en su PC)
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
$ips = @(foreach ($i in 0..($hosts - 1)) {
    $x = [BitConverter]::GetBytes([uint32]($inicio + $i))
    [Array]::Reverse($x)
    [IPAddress]::new($x).IPAddressToString
})
# 3. Dos pasadas de pings asíncronos en lotes de 64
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
                $pings[$j].SendPingAsync($lote[$j], 700)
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
# 4. Vecinos ARP de la misma subred y MAC del propio equipo
Start-Sleep -Milliseconds 500
$enSubred = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($d in $ips) { [void]$enSubred.Add($d) }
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
$macs[$dir.IPAddress] = $cfg.NetAdapter.MacAddress
$estados[$dir.IPAddress] = 'Local'
# 5. Resultado: unión ordenada con estado ARP
$todas = @(@($vivos) + @($macs.Keys) | Sort-Object { [version]$_ } -Unique)
$todas | ForEach-Object {
    [pscustomobject]@{
        IP = $_
        MAC = $macs[$_]
        EstadoARP = $estados[$_]
        RespondePing = $vivos.Contains($_)
    }
} | Format-Table -AutoSize
"$($todas.Count) direcciones activas en $($cfg.InterfaceAlias)"
