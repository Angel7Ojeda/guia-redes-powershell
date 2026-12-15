# Puntos de acceso cercanos por banda y canal
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 9.2)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

Start-Process 'ms-availablenetworks:' # lista de redes: fuerza una búsqueda
Start-Sleep -Seconds 8
$redes = @()
$ap = $null
foreach ($l in (netsh wlan show networks mode=bssid)) {
    if ($l -match '([0-9a-f]{2}:){5}[0-9a-f]{2}') {
        $ap = [pscustomobject]@{ BSSID = $Matches[0]; Senal = $null
            Banda = $null; Canal = $null }
        $redes += $ap
    } elseif ($ap -and $null -eq $ap.Senal -and $l -match '(\d{1,3})\s*%') {
        $ap.Senal = [int]$Matches[1]
    } elseif ($ap -and $l -match '^\s*\S+\s*:\s*(\d+(?:[.,]\d+)?)\s*GHz\s*$') {
        $ap.Banda = $Matches[1] + ' GHz'
    } elseif ($ap -and $l -match '^\s*(Canal|Channel)\s*:\s*(\d+)\s*$') {
        $ap.Canal = [int]$Matches[2]
    }
}
$redes | Where-Object { $_.Canal } |
    Group-Object Banda, Canal |
    Sort-Object Count -Descending |
    Select-Object @{ n = 'Banda, canal'; e = { $_.Name } },
        @{ n = 'Puntos de acceso'; e = { $_.Count } },
        @{ n = 'Senal max. %'; e = {
            ($_.Group | Measure-Object Senal -Maximum).Maximum } } |
    Format-Table -AutoSize
