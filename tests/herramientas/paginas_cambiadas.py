"""Lista las páginas del PDF que contienen cada texto indicado.

Uso:  python3 tests/herramientas/paginas_cambiadas.py build/guia-redes-powershell.pdf "texto 1" "texto 2" ...
"""
import subprocess, sys
pdf = sys.argv[1]
texto = subprocess.run(['pdftotext', '-layout', '-enc', 'UTF-8', pdf, '-'], capture_output=True,
                       text=True, encoding='utf-8').stdout
paginas = texto.split('\f')
todas = set()
for buscado in sys.argv[2:]:
    p = [i + 1 for i, t in enumerate(paginas) if buscado in t]
    todas.update(p)
    print(f'{buscado[:45]:<45} -> {p}')
print('PAGINAS', ' '.join(str(x) for x in sorted(todas)))
