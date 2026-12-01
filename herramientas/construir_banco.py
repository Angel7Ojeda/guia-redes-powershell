"""Genera el banco de pruebas completo en un paso.

Uso:  python herramientas/construir_banco.py guia.tex salida.ps1

Ejecuta generar_banco.py sobre la guía indicada (con referencia/guia-v1.0-86-bloques.tex)
e incrusta el resultado en base64 en herramientas/plantilla.ps1 (marcador __BANCO__).
Guarda el script en UTF-8 con BOM y finales de línea CRLF, como exige PowerShell 5.1.
"""
import base64, os, subprocess, sys, tempfile

aqui = os.path.dirname(os.path.abspath(__file__))
raiz = os.path.dirname(aqui)
tex, salida = sys.argv[1], sys.argv[2]
with tempfile.TemporaryDirectory() as t:
    banco = os.path.join(t, 'banco.json')
    subprocess.run([sys.executable, os.path.join(aqui, 'generar_banco.py'), tex, banco,
                    os.path.join(raiz, 'referencia', 'guia-v1.0-86-bloques.tex')], check=True)
    datos = base64.b64encode(open(banco, 'rb').read()).decode()
plantilla = open(os.path.join(aqui, 'plantilla.ps1'), encoding='utf-8-sig').read()
assert plantilla.count('__BANCO__') == 1
texto = plantilla.replace('__BANCO__', datos).replace('\r\n', '\n').replace('\n', '\r\n')
with open(salida, 'w', encoding='utf-8-sig', newline='') as fh:
    fh.write(texto)
print('Banco escrito en', salida)
