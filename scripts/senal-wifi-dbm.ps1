# Estado del enlace Wi-Fi y señal en dBm
# Guía técnica de comandos de red en Windows PowerShell (v1.2.0, sección 9.2)
# Privilegios: Consola normal (Usuario)
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

$info = netsh wlan show interfaces
$info
$rssi = $info | Select-String -Pattern '^\s*Rssi\s*:\s*(-\d+)' |
    Select-Object -First 1
$m = $info | Select-String -Pattern '(\d{1,3})\s*%' | Select-Object -First 1
if ($rssi) {
    'Senal medida: {0} dBm' -f $rssi.Matches[0].Groups[1].Value
} elseif ($m) {
    $q = [int]$m.Matches[0].Groups[1].Value
    'Senal {0} % = aprox. {1} dBm' -f $q, (-100 + $q / 2)
}
