import re, sys, os
src = open(sys.argv[1], encoding='utf-8').read().split('\n')
out = sys.argv[2]
os.makedirs(out, exist_ok=True)
for f in os.listdir(out):
    os.remove(os.path.join(out, f))
n = 0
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
        if not opts:  # solo bloques PowerShell ejecutables
            n += 1
            name = os.path.join(out, f'b{n:03d}_L{i+1}.ps1')
            with open(name, 'w', encoding='utf-8-sig') as fh:
                fh.write('\n'.join(body) + '\n')
        i = j
    i += 1
print(n, 'bloques PowerShell extraídos')
