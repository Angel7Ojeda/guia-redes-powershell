"""Reconstruye desde el PDF los bloques PowerShell de la guía (fase 4).

Uso:  python3 tests/herramientas/reconstruir_pdf.py src/guia-redes-powershell.tex build/guia-redes-powershell.pdf build/desde-pdf

Extrae el texto con `pdftotext -layout`, localiza en orden cada línea de cada
bloque ejecutable (lstlisting sin estilo) y recupera su sangría a partir de la
columna en la que aparece. Escribe:
  salida/bloques-pdf/bNNN_Lxxxx.ps1   bloques tal como salen del PDF (UTF-8 con BOM)
  salida/guia-desde-pdf.tex           el .tex con esos bloques en lugar de los originales
  salida/informe.json                 comparación línea a línea con el .tex
"""
import json, os, re, subprocess, sys

tex_path, pdf_path, out = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(os.path.join(out, 'bloques-pdf'), exist_ok=True)
src = open(tex_path, encoding='utf-8').read().split('\n')
txt = subprocess.run(['pdftotext', '-layout', '-enc', 'UTF-8', pdf_path, '-'],
                     capture_output=True, text=True, encoding='utf-8').stdout
pdf = []           # (pagina, linea)
pag = 1
for l in txt.split('\n'):
    while l.startswith('\f'):
        pag += 1; l = l[1:]
    pdf.append((pag, l.rstrip()))
norm = lambda s: re.sub(r'\s+', ' ', s).strip()

bloques = []
i = 0
while i < len(src):
    m = re.match(r'\s*\\begin\{lstlisting\}(\[(.*?)\])?\s*$', src[i])
    if m:
        j = i + 1; body = []
        while not src[j].startswith('\\end{lstlisting}'):
            body.append(src[j]); j += 1
        if not (m.group(2) or ''):
            bloques.append(dict(ini=i, fin=j, linea=i + 1, body=body))
        i = j
    i += 1

p = 0
informe = []
nuevo_src = list(src)
for n, b in enumerate(bloques, 1):
    rec = []           # (pagina, sangria_pdf, contenido, linea_tex) o None
    for k, l in enumerate(b['body']):
        if not l.strip():
            rec.append(('vacia', None)); continue
        ventana = 400 if not any(r and r[0] != 'vacia' for r in rec) else 12
        hallado = None
        for q in range(p, min(p + ventana, len(pdf))):
            if norm(pdf[q][1]) == norm(l):
                hallado = q; break
        if hallado is None:
            rec.append(('falta', l)); continue
        p = hallado + 1
        pg, pl = pdf[hallado]
        rec.append(('ok', (pg, len(pl) - len(pl.lstrip(' ')), pl.strip(), l)))
    # margen por página: la menor sangría de las líneas del bloque en esa página
    margen = {}
    for r in rec:
        if r[0] == 'ok':
            pg, s = r[1][0], r[1][1]
            margen[pg] = min(margen.get(pg, s), s)
    lineas_pdf, difs = [], []
    for k, r in enumerate(rec):
        tex_l = b['body'][k]
        if r[0] == 'vacia':
            lineas_pdf.append(''); continue
        if r[0] == 'falta':
            lineas_pdf.append('### FALTA EN EL PDF ###'); difs.append(dict(linea=k + 1, tipo='falta', tex=tex_l)); continue
        pg, s, cont, _ = r[1]
        sang_pdf = s - margen[pg]
        sang_tex = len(tex_l) - len(tex_l.lstrip(' '))
        reconstruida = ' ' * sang_pdf + cont
        lineas_pdf.append(reconstruida)
        if cont != tex_l.strip():
            difs.append(dict(linea=k + 1, tipo='contenido', tex=tex_l.strip(), pdf=cont))
        elif sang_pdf != sang_tex:
            difs.append(dict(linea=k + 1, tipo='sangria', tex=sang_tex, pdf=sang_pdf))
    paginas = sorted(margen)
    nombre = f'b{n:03d}_L{b["linea"]}.ps1'
    with open(os.path.join(out, 'bloques-pdf', nombre), 'w', encoding='utf-8-sig', newline='\r\n') as fh:
        fh.write('\n'.join(lineas_pdf) + '\n')
    nuevo_src[b['ini'] + 1:b['fin']] = [None] * (b['fin'] - b['ini'] - 1)
    nuevo_src[b['ini'] + 1] = '\n'.join(lineas_pdf)
    informe.append(dict(bloque=n, linea_tex=b['linea'], paginas=paginas,
                        identico=not difs, diferencias=difs))

open(os.path.join(out, 'guia-desde-pdf.tex'), 'w', encoding='utf-8').write(
    '\n'.join(x for x in nuevo_src if x is not None))
json.dump(informe, open(os.path.join(out, 'informe.json'), 'w', encoding='utf-8'),
          ensure_ascii=False, indent=1)
tipos = {}
for b in informe:
    for d in b['diferencias']:
        tipos[d['tipo']] = tipos.get(d['tipo'], 0) + 1
print(f'{len(informe)} bloques; idénticos: {sum(b["identico"] for b in informe)}; '
      f'partidos entre páginas: {sum(len(b["paginas"]) > 1 for b in informe)}; diferencias: {tipos}')
for b in informe:
    for d in b['diferencias']:
        print(f'  B{b["bloque"]:03d} (L{b["linea_tex"]}) línea {d["linea"]}: {d["tipo"]}: '
              f'tex={str(d.get("tex"))[:70]!r} pdf={str(d.get("pdf"))[:70]!r}')
