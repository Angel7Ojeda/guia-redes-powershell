import re, sys, subprocess
from pdfminer.high_level import extract_text
tex, pdf = sys.argv[1], sys.argv[2]
src = open(tex, encoding='utf-8').read().split('\n')
norm = lambda s: re.sub(r'\s+', ' ', s).strip()
code = []; inb = False; sty = ''
for l in src:
    m = re.match(r'\s*\\begin\{lstlisting\}(\[(.*?)\])?', l)
    if m: inb = True; sty = m.group(2) or ''; continue
    if l.startswith('\\end{lstlisting}'): inb = False; continue
    if inb and l.strip() and 'sintaxis' not in sty and 'salida' not in sty: code.append(l)
outs = {
 'pdftotext': subprocess.run(['pdftotext', pdf, '-'], capture_output=True, text=True).stdout,
 'pdftotext-raw': subprocess.run(['pdftotext', '-raw', pdf, '-'], capture_output=True, text=True).stdout,
 'pdfminer': extract_text(pdf),
}
for name, txt in outs.items():
    lines = set(norm(x) for x in txt.split('\n'))
    falt = [l for l in code if norm(l) not in lines]
    print(f'{name}: {len(code)-len(falt)}/{len(code)} líneas idénticas; marcas de corte: {txt.count(",→")}')
    for l in falt[:6]: print('   FALTA:', l.strip()[:90])
