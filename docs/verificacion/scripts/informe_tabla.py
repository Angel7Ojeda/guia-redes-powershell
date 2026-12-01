"""Genera la tabla por bloque de INFORME-VERIFICACION.md.

Uso:  python docs/verificacion/scripts/informe_tabla.py src/guia-redes-powershell.tex \
          docs/verificacion/resultados/fase6-banco-usuario.json \
          docs/verificacion/resultados/fase6-banco-admin.json > tabla.md

Cruza los bloques del .tex (número, descripción, etiqueta) con los estados del banco
de pruebas en 5.1 y 7 y con lo comprobado aparte en las fases 2, 3 y 6 (EXTRA).
"""
import json, re, sys

tex, fu, fa = sys.argv[1:4]
src = open(tex, encoding='utf-8').read().split('\n')
bloques = []
i = 0
while i < len(src):
    m = re.match(r'\s*\\begin\{lstlisting\}(\[(.*?)\])?\s*$', src[i])
    if m:
        j = i + 1
        while not src[j].startswith('\\end{lstlisting}'):
            j += 1
        if not (m.group(2) or ''):
            req = [l for l in src[max(0, i - 3):i] if '\\requiere' in l]
            r = req[-1] if req else ''
            d = re.sub(r'^.*?\\requiere\{\\\w+\}\{', '', r.strip())[:-1]
            bloques.append(dict(n=len(bloques) + 1, desc=d, etiq='Admin.' if '\\admin' in r else 'Usuario'))
        i = j
    i += 1

def cargar(f):
    d = json.load(open(f, encoding='utf-8-sig'))
    out = {}
    for r in d['Resultados']:
        num = int(re.match(r'B(\d+)', r['Id']).group(1)) if r['Id'].startswith('B') else None
        if num:
            out.setdefault((num, r.get('Motor') or '51'), []).append(r['Estado'])
    return out
U, A = cargar(fu), cargar(fa)
CORTO = {'OK': 'OK', 'DENEGADO (esperado)': 'denegado', 'OMITIDO': 'omitido', 'CON ERRORES': 'ERROR',
         'COMPROBACION FALLIDA': 'COMPROB. FALLIDA', 'FUNCIONO SIN ELEVAR': 'FUNCIONÓ SIN ELEVAR',
         'TIEMPO AGOTADO': 'TIEMPO AGOTADO', 'SIN RESULTADO': 'SIN RESULTADO', 'ERROR (no de permisos)': 'ERROR'}

def estado(num, motor):
    partes = []
    for nombre, tabla in (('U', U), ('A', A)):
        e = tabla.get((num, motor))
        if e:
            v = sorted(set(CORTO.get(x, x) for x in e))
            partes.append(f'{nombre}: {"/".join(v)}')
    return ' · '.join(partes) or '—'

# Comprobado aparte (fases 2, 3 y 6) o no comprobable: número -> (comprobado, 5.1, 7, resultado, evidencia)
EXTRA = {
    26: ('Admin.', 'U: denegado · A: OK', 'U: denegado · A: OK', '✔', 'F3: sin elevar «…recurso CIM»; elevado fija y restablece los DNS (huella igual)'),
    28: ('Admin.', 'U: denegado · A: OK', 'U: denegado · A: OK', '✔ corregido', 'F3/F6: Public→Private y restaurado; alias pasado a variable con marca'),
    29: ('Usuario', 'U: OK · A: OK', 'U: OK · A: OK', '✔ corregido', 'F3: release/renew sin elevar; conexión en 0,1 s, misma IP'),
    48: ('Admin.', 'estado: Installed', 'Dism: «Clase no registrada»', '✔ nota 7', 'F3: no se instaló (ya instalado); Get-WindowsCapability exige elevación'),
    49: ('—', '—', '—', 'no probado', 'El router no acepta SSH (puerto 22 cerrado)'),
    50: ('—', '—', '—', 'no probado', 'El router no acepta SSH (puerto 22 cerrado)'),
    51: ('—', '—', '—', 'no probado', 'Requiere un router OpenWrt con SSH'),
    53: ('Usuario', 'U: OK · A: OK', 'U: OK · A: OK', '✔ corregido', 'F6: el código literal listó sin elevar 52 reglas de un grupo de Windows; elevado, OK en el banco'),
    54: ('Admin.', 'A: OK', 'A: OK', '✔', 'Solo elevado; sin elevar, crear reglas (bloque 52) se deniega con «Acceso denegado»'),
    82: ('Admin.', 'U: denegado · A: OK', '—', '✔', 'F1: sin elevar, pktmon stop dio «Acceso denegado»; el banco solo lo ejecuta en 5.1'),
    96: ('Admin.', 'U: error · A: OK', 'U: error · A: OK', '✔ corregido', 'Bloque nuevo; sin elevar falla con «Uno de los dispositivos conectados al sistema no funciona» (F1, F6)'),
    67: ('Admin.', 'U: denegado · A: OK', 'U: denegado · A: OK', '✔ corregido', 'F3: la restauración dejaba la métrica en el almacén persistente; F6: versión con ActiveStore'),
    77: ('Usuario', 'U: OK', 'U: OK', '✔ corregido', 'F2: borró sin elevar un perfil ficticio de todos los usuarios (--%, nombre con espacio)'),
    85: ('Admin.', 'U: denegado · A: OK', 'U: denegado · A: OK', '✔', 'F3: «Acceso denegado» sin elevar; elevado reconecta en 8–10 s'),
    86: ('—', '—', '—', 'no ejecutado', 'Prohibido por las reglas; solo se comprobó que netsh lista los reset en su ayuda'),
    93: ('Usuario', 'U: OK · A: OK', 'U: OK · A: OK', '✔ corregido', 'F2/F3: powercfg cambia el valor sin elevar; restaurado (0/2)'),
    98: ('Usuario', 'U: OK', 'U: OK', '✔ corregido', 'F2: pasó a manual solo el perfil ficticio, sin elevar'),
    100: ('Usuario', 'U: OK', 'U: OK', '✔ corregido', 'F2: aleatorización diaria aplicada sin elevar al perfil ficticio'),
}
CORREGIDOS = {
    33: 'Nota sobre -NoTypeInformation en 7.7',
    40: 'Agente de usuario completo (418 con Mozilla/5.0)',
    41: 'Funciona tras corregir el 40',
    88: 'Línea Rssi; la fórmula era optimista hasta 17 dB',
    89: 'Banda anclada a su línea; abre la lista de redes',
    90: 'Subida con WebClient (curl.exe medía 12–50 frente a 191)',
    91: '99 MB por descarga (100 MB → 403, sin carga)',
    95: 'Separado del bloque de energía',
    96: 'Bloque nuevo; Get-NetAdapterPowerManagement exige elevación',
    97: 'Orden por riesgo; WEP; etiqueta para WPA3',
    102: 'Nota sobre -NoTypeInformation en 7.7',
}
print('| Nº | Descripción | Etiqueta | Comprobado | 5.1 | 7 | Resultado | Evidencia |')
print('|---:|---|---|---|---|---|---|---|')
for b in bloques:
    n = b['n']
    if n in EXTRA:
        comp, e51, e7, res, ev = EXTRA[n]
    else:
        e51, e7 = estado(n, '51'), estado(n, '7')
        todos = ' '.join([e51, e7])
        if 'U: OK' in todos or 'U: omitido' in todos and 'A:' not in todos:
            comp = 'Usuario'
        elif 'U: denegado' in todos and 'A: OK' in todos:
            comp = 'Admin.'
        elif 'A: OK' in todos:
            comp = 'Admin. (solo elevado)'
        else:
            comp = '?'
        malo = any(x in todos for x in ('ERROR', 'FALLIDA', 'FUNCIONÓ', 'AGOTADO', 'SIN RESULTADO'))
        res = '✘' if malo else ('✔ corregido' if n in CORREGIDOS else '✔')
        ev = CORREGIDOS.get(n, 'Banco de pruebas (fase 6)')
        if n == 2:
            comp, ev = 'Usuario', 'Abre una consola elevada; se probó en la fase de administrador (solo 5.1)'
        if n in (64, 81, 82):
            ev = 'El banco solo lo ejecuta en 5.1' + (' (pathping tarda minutos)' if n == 64 else ' (pktmon)')
    desc = b['desc'].replace('|', '/')
    print(f'| {n} | {desc} | {b["etiq"]} | {comp} | {e51} | {e7} | {res} | {ev} |')
