"""Genera pruebas-guia-red.ps1: banco de pruebas autónomo para Windows.

Extrae los bloques PowerShell de la guía, aplica sustituciones mínimas
(rutas temporales, IP de la puerta de enlace en lugar de los ejemplos,
direcciones de documentación 192.0.2.x / 198.51.100.x para firewall y rutas)
y los incrusta en base64 en un script PowerShell 5.1 que los ejecuta uno a
uno en procesos hijos, con tiempo límite, en Windows PowerShell 5.1 y en
PowerShell 7 si está instalado.
"""
import base64, json, re, sys

TEX, SALIDA = sys.argv[1], sys.argv[2]
def leer(ruta):
    src = open(ruta, encoding='utf-8').read().split('\n')
    bloques = {}
    n = 0; i = 0
    while i < len(src):
        m = re.match(r'\s*\\begin\{lstlisting\}(\[(.*?)\])?\s*$', src[i])
        if m:
            opts = m.group(2) or ''
            j = i + 1; body = []
            while not src[j].startswith('\\end{lstlisting}'):
                body.append(src[j]); j += 1
            if not opts:
                n += 1
                req = [l for l in src[max(0, i-3):i] if '\\requiere' in l]
                r_ = req[-1] if req else ''
                priv = 'A' if '\\admin' in r_ else 'U'
                desc = re.sub(r'^.*?\\requiere\{\\\w+\}\{', '', r_.strip())[:-1]
                bloques[n] = dict(linea=i + 1, priv=priv, desc=desc, code='\n'.join(body))
            i = j
        i += 1
    return bloques

VIEJO = sys.argv[3]
bloques = leer(TEX)
viejos = leer(VIEJO)
assert len(viejos) == 86
por_desc = {}
for k, b in bloques.items():
    por_desc.setdefault(b['desc'], []).append(k)

def nuevo(num):
    """Número actual del bloque que en la versión 1.0 tenía el número num (o una descripción)."""
    d = num if isinstance(num, str) else viejos[num]['desc']
    ks = por_desc.get(d, [])
    assert len(ks) == 1, (num, d, ks)
    return ks[0]


DOCS = "[Environment]::GetFolderPath('MyDocuments')"
USERP = "Join-Path $env:USERPROFILE"

def t(num, sufijo='', subs=(), quitar=(), solo=None, check=None, prep=None,
      timeout=120, motores='ambos', esperado='ok', nota='', lento=False):
    num = nuevo(num)
    b = bloques[num]
    code = b['code']
    lineas = code.split('\n')
    if solo is not None:
        lineas = [lineas[k] for k in solo]
    lineas = [l for l in lineas if not any(q in l for q in quitar)]
    code = '\n'.join(lineas)
    for a, z in subs:
        assert a in code, (num, a)
        code = code.replace(a, z)
    return dict(Id=f'B{num:03d}{sufijo}', Linea=b['linea'], Priv=b['priv'],
                Desc=b['desc'], Codigo=base64.b64encode(code.encode()).decode(),
                Check=check or '', Prep=prep or '', Timeout=timeout,
                Motores=motores, Esperado=esperado, Nota=nota, Lento=lento)

def extra(ident, desc, code, check='', timeout=60, motores='ambos', nota=''):
    return dict(Id=ident, Linea=0, Priv='-', Desc=desc,
                Codigo=base64.b64encode(code.encode()).decode(), Check=check,
                Prep='', Timeout=timeout, Motores=motores, Esperado='ok', Nota=nota)

def omit(num, motivo):
    num = nuevo(num)
    b = bloques[num]
    return dict(Id=f'B{num:03d}', Linea=b['linea'], Priv=b['priv'], Desc=b['desc'],
                Omitido=motivo)

CHK75 = """$__x = @(Get-ChildItem -Path $carpeta -Filter '*.xml' -ErrorAction Ignore | ForEach-Object { $d = New-Object Xml.XmlDocument; $d.Load($_.FullName); $d })
$__k = @($__x | Where-Object { $_.WLANProfile.MSM.security.sharedKey.protected -eq 'false' }).Count
Remove-Item -Path $carpeta -Recurse -Force -ErrorAction Ignore
"perfiles=$($__x.Count) claves_en_claro=$__k\""""
RX0 = "$__rx0 = (Get-NetAdapterStatistics | Measure-Object ReceivedBytes -Sum).Sum"
RXMB = "(((Get-NetAdapterStatistics | Measure-Object ReceivedBytes -Sum).Sum - $__rx0) / 1MB)"
GW = "'__GW__'"
IP_RE = r"'(\d{1,3}\.){3}\d{1,3}'"

usuario = [
    t(1, check="$__txt -match '\\d'"),
    omit(2, 'Abre una ventana elevada (requiere aceptar UAC); se prueba en la fase de administrador'),
    t(3, check="$__txt -match 'True|False'"),
    t(4),
    t(5, subs=[(DOCS, "'__TMP__\\clip'")], quitar=['notepad'],
      prep="New-Item -ItemType Directory -Force -Path '__TMP__\\clip' | Out-Null",
      check='Test-Path $ruta', nota='Ruta cambiada a una carpeta temporal; sin abrir el Bloc de notas'),
    t(6, quitar=['Set-ExecutionPolicy'], nota='Solo Get-ExecutionPolicy: no se cambia la politica permanente'),
    t(7),
    t(8, subs=[(DOCS, "'__TMP__\\inv'")], timeout=200, check="$LASTEXITCODE -eq 0",
      nota='Ejecuta el inventario completo desde una carpeta temporal'),
    t(9, subs=[('"$env:USERPROFILE\\Downloads\\script.ps1"', "'__TMP__\\script.ps1'")],
      prep="Set-Content -Path '__TMP__\\script.ps1' -Value '1'; Set-Content -Path '__TMP__\\script.ps1' -Stream Zone.Identifier -Value \"[ZoneTransfer]`r`nZoneId=3\"",
      check="-not (Get-Item -Path '__TMP__\\script.ps1' -Stream Zone.Identifier -ErrorAction Ignore)"),
    t(10, subs=[(DOCS, "'__TMP__\\inv'")], timeout=200, check="Test-Path (Join-Path '__TMP__' 'inventario-red.csv')"),
    t(11, check=f"$__txt -match {IP_RE}"),
    t(12, check="$__txt -match '(\\d{1,3}\\.){3}\\d{1,3}' -and $__txt -match 'MAC'"),
    t(13, check=f"$__txt -match {IP_RE}"),
    t(14),
    t(15, check=f"$__txt -match {IP_RE}"),
    t(16, check=f"$__txt -match {IP_RE}"),
    t(17, check=f"$__txt -match {IP_RE}"),
    t(18, check=f"$__txt -match {IP_RE}"),
    t(19, check='$gw -match "\\d"', nota='Version con -Quiet y ping'),
    t(20), t(21), t(22), t(23),
    t(24, subs=[("'Ethernet'", "'__IF__'"), ("'10.10.0.0/16'", "'198.51.100.0/24'"), ("'192.168.1.254'", GW)],
      esperado='denegado', nota='Prueba sin elevar: debe fallar por permisos'),
    t(25, check=f"$__txt -match {IP_RE}"),
    omit(26, 'Cambia los servidores DNS del equipo; no se ejecuta para no alterar su configuracion'),
    t(27, check="$__txt -match 'Private|Public|Domain'"),
    omit(28, 'Cambia el perfil de red; no se ejecuta'),
    omit(29, 'Corta la conexion durante la renovacion DHCP; no se ejecuta'),
    t(30, check=f"$__txt -match {IP_RE}"),
    t(31, esperado='denegado', nota='Prueba sin elevar: debe fallar por permisos'),
    t(32, check='$todas.Count -ge 2', timeout=150),
    t(33, subs=[(USERP + " 'vecinos-referencia.csv'", "Join-Path '__TMP__' 'vecinos-referencia.csv'")],
      check='@(Import-Csv -Path $base).Count -ge 1'),
    t(34, subs=[(USERP + " 'vecinos-referencia.csv'", "Join-Path '__TMP__' 'vecinos-referencia.csv'")]),
    t(35, subs=[("'192.168.1.20'", GW)], nota='IP de ejemplo sustituida por la puerta de enlace'),
    t(36, timeout=240),
    t(37), t(38, subs=[("'192.168.1.20'", GW)], check="$__txt -match '([0-9A-F]{2}-){5}[0-9A-F]{2}'"),
    t(39, check="$__txt -match 'Cisco'"),
    t(40, subs=[(USERP + " 'oui.csv'", "Join-Path '__TMP__' 'oui.csv'")], timeout=200,
      check='(Get-Item -Path $oui).Length -gt 1MB'),
    t(41, subs=[("(Join-Path $env:USERPROFILE 'oui.csv')", "(Join-Path '__TMP__' 'oui.csv')")],
      check="$tabla.Count -gt 10000 -and $__txt -match 'Cisco'"),
    t(42), t(43),
    t(44, subs=[("'192.168.1.20'", GW)], timeout=60),
    t(45, subs=[("'192.168.1.20'", GW)]),
    t(46, quitar=['Start-Process'], check='$gw -match "\\d"', nota='Sin abrir el navegador'),
    t(47),
    omit(48, 'Instala software (cliente OpenSSH); se comprueba su presencia en el bloque 47'),
    omit(49, 'Sesion SSH interactiva con credenciales del router'),
    omit(50, 'Sesion SSH interactiva con credenciales del router'),
    omit(51, 'Requiere un router OpenWrt con acceso SSH'),
    t(52, subs=[("'192.168.1.50'", "'192.0.2.50'")], esperado='denegado',
      nota='Prueba sin elevar con IP de documentacion 192.0.2.50'),
    extra('LIMPIEZA-FW', 'Limpieza: reglas de prueba que hubieran quedado',
          "Remove-NetFirewallRule -Group 'Bloqueos LAN' -ErrorAction Ignore"),
    t('Comprobar la MAC de la puerta de enlace y buscar MAC duplicadas', check='$vecinos.Count -ge 1'),
    t('Comprobar el servidor DHCP, la puerta de enlace y los DNS recibidos', check="$__txt -match 'DHCPEnabled'"),
    t(55, check="$__txt -match 'Proceso'"), t(56), t(57, check="$__txt -match 'RpcSs|DcomLaunch|RPC'"),
    t(58), t(59), t(60),
    t(61, esperado='denegado', nota='Prueba sin elevar: netstat -b exige elevacion'),
    t(62, timeout=180, check="$__txt -match 'True'"),
    t(63, subs=[("'192.168.1.1'", GW)], timeout=300, lento=True,
      check="Test-PuertoTcp 'www.microsoft.com' 443"),
    t(64, timeout=720, motores='51', lento=True, nota='Incluye pathping (varios minutos)'),
    t(65, timeout=90, check='$tiempos.Count -ge 1'),
    t(66),
    t(68, check="$__txt -match 'wikipedia'"), t(69, check="$__txt -match ' ms'"),
    t(70),
    t('Vaciar la caché DNS con el cmdlet'),
    t('Vaciar la caché DNS con la utilidad clásica', esperado='denegado'),
    t(72, quitar=['Start-Process'], nota='Sin abrir el Bloc de notas elevado'),
    t(73),
    t(74),
    t(75, quitar=['Remove-Item'], check=CHK75,
      nota='Sin elevar: comprueba la exportacion de perfiles; la salida no se guarda y la comprobacion borra la carpeta'),
    t(77, quitar=['Start-Process'], esperado='denegado'),
    t(78), t(79, timeout=60, check="$__txt -match 'kbit'"),
    t(80, subs=[(USERP + " 'captura.etl'", "Join-Path '__TMP__' 'captura.etl'"), ('-i 192.168.1.20', '-i __GW__')],
      esperado='denegado', motores='51'),
    t(82), t(83, check="$__txt -match 'dns .*tcp .*tls'"),
    omit(84, 'Reinicia el adaptador y corta la conexion'),
    omit(85, 'Restablece la pila de red y exige reiniciar Windows'),
    omit(76, 'Borra un perfil Wi-Fi guardado'),
    omit(67, 'Cambia la metrica de la interfaz'),
    # --- Capítulo Wi-Fi
    t('Capacidades del adaptador Wi-Fi'),
    t('Estado del enlace Wi-Fi y señal en dBm', check="$__txt -match 'dBm'"),
    t('Puntos de acceso cercanos por banda y canal', check='$redes.Count -ge 1'),
    t('Velocidad de bajada y de subida (25 MB)', timeout=180,
      check="$__txt -match 'Bajada: [0-9.,]+ Mbit/s' -and $__txt -match 'Subida: [0-9.,]+ Mbit/s'"),
    t('Prueba de bufferbloat: latencia en reposo y durante cuatro descargas', timeout=180,
      prep=RX0, check='$reposo -gt 0 -and $bajo -gt 0 -and ' + RXMB + ' -gt 50',
      nota='Descarga hasta 400 MB; comprueba que llegaron mas de 50 MB durante la prueba'),
    t('Consultar el ahorro de energía del adaptador Wi-Fi'),
    omit('Máximo rendimiento con corriente y con batería', 'Cambia el plan de energia; probar con restauracion y con permiso'),
    t('Desactivar y reactivar la búsqueda de redes en el adaptador Wi-Fi', esperado='denegado',
      nota='Sin elevar; si funcionara, la ultima linea lo deja como estaba'),
    t('Propiedades avanzadas del adaptador Wi-Fi'),
    omit('Opciones de energía del adaptador Wi-Fi', 'Requiere elevacion; se prueba en la fase de administrador'),
    t('Auditoría de seguridad de los perfiles Wi-Fi guardados', check='-not (Test-Path $carpeta)'),
    omit('Pasar a conexión manual todos los perfiles abiertos', 'Cambia perfiles Wi-Fi guardados; probar con permiso'),
    t('Estado de la aleatorización de MAC'),
    omit('MAC aleatoria nueva cada día para un perfil', 'Cambia un perfil Wi-Fi guardado; probar con permiso'),
    t('Ver, añadir y quitar un filtro de bloqueo', esperado='denegado',
      check="-not ((netsh wlan show filters) -match 'Red sospechosa')",
      nota='Sin elevar; añade y quita el filtro de prueba'),
    t(86, subs=[(USERP + " 'oui.csv'", "Join-Path '__TMP__' 'oui.csv'"),
                (USERP + " 'inventario-red.csv'", "Join-Path '__TMP__' 'inventario-red2.csv'")],
      timeout=200, check='@($resultado).Count -ge 2 -and (Test-Path $ArchivoCsv)'),
]

admin = [
    t(3, check="$__txt -match 'True'"),
    t(31),
    t(24, subs=[("'Ethernet'", "'__IF__'"), ("'10.10.0.0/16'", "'198.51.100.0/24'"), ("'192.168.1.254'", GW)],
      check="-not (Get-NetRoute -DestinationPrefix '198.51.100.0/24' -ErrorAction Ignore)",
      nota='Ruta de documentacion 198.51.100.0/24 por la puerta de enlace; se crea y se borra'),
    extra('PREP-FW', 'Preparacion: sin reglas de prueba previas',
          "Remove-NetFirewallRule -Group 'Bloqueos LAN' -ErrorAction Ignore"),
    t(52, subs=[("'192.168.1.50'", "'192.0.2.50'")],
      check="@(Get-NetFirewallRule -Group 'Bloqueos LAN').Count -eq 2"),
    t(53, check="$__txt -match '192\\.0\\.2\\.50'"),
    t(54, 'a', solo=[0], check="@(Get-NetFirewallRule -Group 'Bloqueos LAN' | Where-Object { $_.Enabled -eq 'False' }).Count -eq 2"),
    t(54, 'b', solo=[1], check="@(Get-NetFirewallRule -Group 'Bloqueos LAN' | Where-Object { $_.Enabled -eq 'True' }).Count -eq 2"),
    t(54, 'c', solo=[2], subs=[("'Bloqueo LAN 192.168.1.50'", "'Bloqueo LAN 192.0.2.50'")],
      check="-not (Get-NetFirewallRule -Group 'Bloqueos LAN' -ErrorAction Ignore)"),
    t(52, 'r', subs=[("'192.168.1.50'", "'192.0.2.50'")],
      check="@(Get-NetFirewallRule -Group 'Bloqueos LAN').Count -eq 2", nota='Se recrean para probar el borrado por grupo'),
    t(54, 'd', solo=[3], check="-not (Get-NetFirewallRule -Group 'Bloqueos LAN' -ErrorAction Ignore)"),
    t(61, timeout=180),
    t('Vaciar la caché DNS con la utilidad clásica'),
    t(75, quitar=['Remove-Item'], check=CHK75, nota='Elevado: claves_en_claro debe igualar a perfiles con clave. La salida no se guarda'),
    t(77, quitar=['Start-Process'], check='Test-Path (Join-Path $carpeta "wlan-report-latest.html")'),
    t(80, subs=[(USERP + " 'captura.etl'", "Join-Path '__TMP__' 'captura.etl'"), ('-i 192.168.1.20', '-i __GW__')],
      motores='51'),
    extra('TRAFICO', 'Trafico hacia la puerta de enlace durante la captura',
          "Test-Connection -ComputerName '__GW__' -Count 4 | Out-Null", motores='51'),
    t(81, subs=[(USERP + " 'captura.etl'", "Join-Path '__TMP__' 'captura.etl'"),
                (USERP + " 'captura.pcapng'", "Join-Path '__TMP__' 'captura.pcapng'")],
      motores='51', check='(Get-Item -Path $pcap).Length -gt 0'),
    t('Desactivar y reactivar la búsqueda de redes en el adaptador Wi-Fi',
      nota='Desactiva y reactiva en el acto; la conexion se mantiene'),
    t('Ver, añadir y quitar un filtro de bloqueo',
      check="-not ((netsh wlan show filters) -match 'Red sospechosa')"),
    t('Opciones de energía del adaptador Wi-Fi', check="$__txt.Trim().Length -gt 0"),
    t(2,subs=[('-Verb RunAs', "-Verb RunAs -ArgumentList '-NoProfile -Command exit' -Wait")],
      motores='51', nota='Abre y cierra al instante una consola elevada'),
]

inv = bloques[nuevo(86)]['code']
for a, z in [(USERP + " 'oui.csv'", "Join-Path '__TMP__' 'oui.csv'"),
             (USERP + " 'inventario-red.csv'", "Join-Path '__TMP__' 'inventario-red.csv'")]:
    assert a in inv; inv = inv.replace(a, z)
json.dump(dict(Usuario=usuario, Admin=admin, Inventario=base64.b64encode(inv.encode()).decode()), open(SALIDA, 'w', encoding='utf-8'), ensure_ascii=True)
print(len(usuario), 'pruebas de usuario;', len(admin), 'de administrador')
