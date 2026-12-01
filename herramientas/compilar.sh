#!/bin/sh
# Compila la guía desde cero con latexmk (en WSL/Ubuntu) y resume el registro.
# Uso, desde la raíz:  sh herramientas/compilar.sh
cd "$(dirname "$0")/.." || exit 9
rm -rf build
latexmk > build.log 2>&1
echo "LATEXMK_EXIT=$?"
mkdir -p build && mv build.log build/latexmk.out
L=build/guia-redes-powershell.log
echo "OVERFULL=$(grep -c 'Overfull' $L)"
echo "UNDERFULL=$(grep -c 'Underfull' $L)"
echo "UNDEFINED=$(grep -ciE 'undefined (reference|citation)|There were undefined' $L)"
echo "WARNINGS=$(grep -c 'Warning' $L)"
echo "NOT_EMBEDDED=$(pdffonts build/guia-redes-powershell.pdf | awk 'NR>2 && $5!="yes"' | wc -l)"
pdfinfo build/guia-redes-powershell.pdf | grep Pages
grep -n 'Overfull\|Underfull' $L | head -20
