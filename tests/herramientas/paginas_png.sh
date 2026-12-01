#!/bin/sh
# Renderiza páginas del PDF compilado a PNG y las agrupa en hojas de 4 (2x2)
# para revisarlas. Uso, desde la raíz:  sh tests/herramientas/paginas_png.sh 5 6 11 ...
cd "$(dirname "$0")/../.." || exit 9
rm -rf build/png && mkdir -p build/png
for p in "$@"; do
    pdftoppm -r 70 -png -f "$p" -l "$p" build/guia-redes-powershell.pdf "build/png/p$(printf %02d "$p")"
done
python3 - <<'EOF'
import glob
from PIL import Image
fs = sorted(glob.glob('build/png/p*.png'))
for k in range(0, len(fs), 4):
    imgs = [Image.open(f) for f in fs[k:k + 4]]
    w, h = imgs[0].size
    hoja = Image.new('RGB', (w * 2, h * 2), 'white')
    for i, im in enumerate(imgs):
        hoja.paste(im, ((i % 2) * w, (i // 2) * h))
    hoja.save(f'build/png/hoja{k // 4 + 1:02d}.png')
print(len(fs), 'paginas;', (len(fs) + 3) // 4, 'hojas')
EOF
