"""Genera o comprueba los scripts .ps1 descargables a partir de la guía.

Uso:
  python3 tests/herramientas/generar_scripts.py src/guia-redes-powershell.tex scripts
  python3 tests/herramientas/generar_scripts.py --check src/guia-redes-powershell.tex scripts
  python3 tests/herramientas/generar_scripts.py --zip dist/scripts.zip scripts

Cada script conserva literalmente el código del bloque correspondiente en
src/guia-redes-powershell.tex con una cabecera breve de contexto, guardado en
UTF-8 con BOM y finales de línea CRLF (compatible con Windows PowerShell 5.1
y PowerShell 7).
"""
import os
import re
import sys
import zipfile

CATALOGO = [
    ('ficha-interfaz-principal.ps1', '4.1', 'Ficha de la interfaz principal'),
    ('barrido-subred.ps1', '5.2', 'Barrido de la subred y lista de equipos activos (con o sin respuesta al ping)'),
    ('guardar-vecinos-referencia.ps1', '5.3', 'Paso 1: guardar la lista de referencia'),
    ('comparar-vecinos.ps1', '5.3', 'Paso 2 (más tarde): comparar con la situación actual'),
    ('nombres-vecinos.ps1', '6.1', 'Función Get-NombreEquipo y su aplicación a todos los vecinos'),
    ('consultar-mac-api.ps1', '6.3', 'Fabricante de una MAC mediante la API de macvendors'),
    ('descargar-oui.ps1', '6.3', 'Descargar la lista de prefijos del IEEE (una sola vez)'),
    ('fabricantes-vecinos.ps1', '6.3', 'Cargar la lista y consultar fabricantes (de una MAC o de todos los vecinos)'),
    ('clasificar-mac-vecinos.ps1', '6.4', 'Función Get-TipoMac y clasificación de los vecinos'),
    ('puertos-caracteristicos.ps1', '6.5', 'Comprobación rápida de puertos característicos de un equipo'),
    ('cabecera-web-equipo.ps1', '6.5', 'Cabecera Server y título de la página web de un equipo'),
    ('abrir-panel-router.ps1', '7.2', 'Detectar el panel del router y abrirlo en el navegador'),
    ('bloquear-equipo-lan.ps1', '7.4', 'Bloquear toda comunicación entre este PC y un equipo de la LAN'),
    ('listar-bloqueos-lan.ps1', '7.4', 'Listar las reglas de bloqueo con sus direcciones'),
    ('comprobar-arp-router.ps1', '7.5', 'Comprobar la MAC de la puerta de enlace y buscar MAC duplicadas'),
    ('comprobar-servidor-dhcp.ps1', '7.5', 'Comprobar el servidor DHCP, la puerta de enlace y los DNS recibidos'),
    ('probar-puerto-tcp.ps1', '8.2', 'Función Test-PuertoTcp con tiempo de espera configurable'),
    ('latencia-30-pings.ps1', '8.2', 'Latencia y pérdida de paquetes durante 30 pings'),
    ('comparar-dns.ps1', '8.4', 'Comparar el tiempo de respuesta de varios servidores DNS'),
    ('claves-wifi.ps1', '8.5', 'Listar todas las redes Wi-Fi guardadas con su clave'),
    ('velocidad-actual.ps1', '8.6', 'Velocidad actual de subida y bajada (muestra de 5 segundos)'),
    ('wake-on-lan.ps1', '8.8', 'Enviar un paquete mágico Wake-on-LAN'),
    ('senal-wifi-dbm.ps1', '9.2', 'Estado del enlace Wi-Fi y señal en dBm'),
    ('canales-wifi.ps1', '9.2', 'Puntos de acceso cercanos por banda y canal'),
    ('velocidad-internet.ps1', '9.3', 'Velocidad de bajada y de subida (25 MB)'),
    ('prueba-bufferbloat.ps1', '9.4', 'Prueba de bufferbloat: latencia en reposo y durante cuatro descargas'),
    ('auditoria-perfiles-wifi.ps1', '9.6', 'Auditoría de seguridad de los perfiles Wi-Fi guardados'),
    ('perfiles-abiertos-manual.ps1', '9.6', 'Pasar a conexión manual todos los perfiles abiertos'),
    ('inventario-red.ps1', 'Apéndice A', 'inventario-red.ps1'),
]


def leer_guia(ruta):
    with open(ruta, encoding='utf-8') as fh:
        texto = fh.read()
    mv = re.search(r'^\\newcommand\{\\versionguia\}\{([^}]+)\}', texto, re.M)
    assert mv, 'No se encontró \\versionguia en el archivo fuente.'
    version = mv.group(1)

    src = texto.split('\n')
    por_desc = {}
    i = 0
    while i < len(src):
        m = re.match(r'\s*\\begin\{lstlisting\}(\[(.*?)\])?\s*$', src[i])
        if m:
            opts = m.group(2) or ''
            j = i + 1
            body = []
            while not src[j].startswith('\\end{lstlisting}'):
                body.append(src[j])
                j += 1
            if not opts:
                req = [l for l in src[max(0, i - 3):i] if '\\requiere' in l]
                r_ = req[-1].strip() if req else ''
                priv = 'Admin.' if '\\admin' in r_ else 'Usuario'
                desc = re.sub(r'^.*?\\requiere\{\\\w+\}\{', '', r_)[:-1]
                por_desc.setdefault(desc, []).append(dict(priv=priv, code='\n'.join(body)))
            i = j
        i += 1
    return version, por_desc


def construir_scripts(ruta_tex):
    version, por_desc = leer_guia(ruta_tex)
    salida = {}
    for nombre, seccion, desc in CATALOGO:
        encontrados = por_desc.get(desc, [])
        assert len(encontrados) == 1, f'Coincidencia inesperada para {nombre!r} ({desc!r}): {len(encontrados)}'
        bloque = encontrados[0]
        priv_txt = 'Consola de Administrador' if bloque['priv'] == 'Admin.' else 'Consola normal (Usuario)'
        etq_sec = seccion if seccion.startswith('Apéndice') else f'sección {seccion}'
        cab = [
            f'# {desc}',
            f'# Guía técnica de comandos de red en Windows PowerShell (v{version}, {etq_sec})',
            f'# Privilegios: {priv_txt}',
        ]
        if '# <-' in bloque['code']:
            cab.append('# Nota: revise los valores marcados con "# <-" antes de ejecutar este script.')
        cab.append('# Compatible con Windows PowerShell 5.1 y PowerShell 7.')
        contenido = '\n'.join(cab) + '\n\n' + bloque['code'] + '\n'
        contenido_crlf = contenido.replace('\r\n', '\n').replace('\n', '\r\n')
        salida[nombre] = contenido_crlf.encode('utf-8-sig')
    return salida


def crear_zip(carpeta_scripts, ruta_zip):
    archivos = sorted(
        f for f in os.listdir(carpeta_scripts)
        if f.endswith('.ps1') or f == 'README.md'
    )
    with zipfile.ZipFile(ruta_zip, 'w', compression=zipfile.ZIP_DEFLATED) as zf:
        for nombre in archivos:
            ruta = os.path.join(carpeta_scripts, nombre)
            zf.write(ruta, arcname=os.path.join('scripts', nombre))
    print(f'{len(archivos)} archivos empaquetados en {ruta_zip}')


def main():
    args = sys.argv[1:]
    if len(args) == 3 and args[0] == '--zip':
        crear_zip(args[2], args[1])
        return

    comprobar = False
    if args and args[0] == '--check':
        comprobar = True
        args = args[1:]
    if len(args) != 2:
        sys.exit('Uso: generar_scripts.py [--check] <guia.tex> <carpeta_scripts> | --zip <salida.zip> <carpeta_scripts>')

    ruta_tex, carpeta = args
    esperados = construir_scripts(ruta_tex)

    if comprobar:
        if not os.path.isdir(carpeta):
            sys.exit(f'Falta la carpeta {carpeta}: ejecute "make scripts".')
        errores = []
        actuales = {f for f in os.listdir(carpeta) if f.endswith('.ps1')}
        for extra in sorted(actuales - set(esperados)):
            errores.append(f'archivo sobrante: {extra}')
        for nombre, datos in sorted(esperados.items()):
            ruta = os.path.join(carpeta, nombre)
            if not os.path.isfile(ruta):
                errores.append(f'falta: {nombre}')
            else:
                with open(ruta, 'rb') as fh:
                    if fh.read() != datos:
                        errores.append(f'desactualizado: {nombre}')
        if errores:
            for e in errores:
                print(' ', e)
            sys.exit(1)
        print(f'{len(esperados)} scripts en {carpeta} coinciden con la guía')
        return

    os.makedirs(carpeta, exist_ok=True)
    for f in os.listdir(carpeta):
        if f.endswith('.ps1') and f not in esperados:
            os.remove(os.path.join(carpeta, f))
    for nombre, datos in esperados.items():
        with open(os.path.join(carpeta, nombre), 'wb') as fh:
            fh.write(datos)
    print(f'{len(esperados)} scripts escritos en {carpeta}')


if __name__ == '__main__':
    main()
