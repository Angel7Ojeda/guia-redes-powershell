import re, sys
src = open(sys.argv[1], encoding='utf-8').read().split('\n')
LIM = int(sys.argv[2]) if len(sys.argv) > 2 else 80
blocks = []; i = 0
while i < len(src):
    m = re.match(r'\s*\\begin\{lstlisting\}(\[(.*?)\])?\s*$', src[i])
    if m:
        opts = m.group(2) or ''
        j = i + 1; body = []
        while not src[j].startswith('\\end{lstlisting}'):
            body.append(src[j]); j += 1
        prev = [l.strip() for l in src[max(0,i-3):i] if l.strip()]
        blocks.append((i+1, opts, body, prev)); i = j
    i += 1
probs = []
def strip_code(line, state):
    # returns code without strings/comments; state carries open string type across lines
    out = []; k = 0
    while k < len(line):
        ch = line[k]
        if state == "'":
            if ch == "'" and k+1 < len(line) and line[k+1] == "'": k += 2; continue
            if ch in "'‘’": state = None
            k += 1; continue
        if state == '"':
            if ch == '`': k += 2; continue
            if ch == '"': state = None
            k += 1; continue
        if ch == '#': break
        if ch == "'": state = "'"; k += 1; continue
        if ch == '"': state = '"'; k += 1; continue
        out.append(ch); k += 1
    return ''.join(out), state
for ln, opts, body, prev in blocks:
    sty = 'sintaxis' if 'sintaxis' in opts else 'bash' if 'bash' in opts else 'salida' if 'salida' in opts else 'ps'
    if sty in ('ps', 'bash') and not any(p.startswith('\\requiere') for p in prev):
        probs.append((ln, 'sin indicador de privilegios'))
    for n, l in enumerate(body):
        if len(l) > LIM: probs.append((ln+n+1, f'línea de {len(l)} caracteres'))
        if '\t' in l: probs.append((ln+n+1, 'tabulador'))
    if sty != 'ps': continue
    state = None; depth = {'(':0,'{':0,'[':0}
    for n, l in enumerate(body):
        code, state = strip_code(l, state)
        if '`' in l: probs.append((ln+n+1, 'acento grave'))
        for ch in l:
            if ord(ch) > 127:
                cpos = l.find('#')
                if cpos < 0 or l.index(ch) < cpos or ch not in 'áéíóúñü¿¡':
                    probs.append((ln+n+1, f'no ASCII fuera de comentario: {ch!r}'))
        if re.match(r'\s*(else|elseif|catch|finally)\b', l): probs.append((ln+n+1, 'else/catch al inicio de línea'))
        for bad in ['??', '?.', ' && ', ' || ', '-Parallel', '-TimeoutSeconds']:
            if bad in code: probs.append((ln+n+1, f'sintaxis PS7: {bad}'))
        if re.search(r'\s\?\s', code): probs.append((ln+n+1, 'posible ternario'))
        for a, b in ['()', '{}', '[]']:
            depth[a] += code.count(a) - code.count(b)
        if l.rstrip().endswith('`'): probs.append((ln+n+1, 'continuación con acento grave'))
    if state: probs.append((ln, f'cadena sin cerrar {state}'))
    for k, v in depth.items():
        if v: probs.append((ln, f'desequilibrio {k}: {v}'))
print(f'{len(blocks)} bloques; {sum(1 for b in blocks if "sintaxis" not in b[1] and "salida" not in b[1])} ejecutables')
for p in probs: print(*p)
