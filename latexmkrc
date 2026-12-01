# Configuración de latexmk para compilar la guía (adaptada de
# herramientas/latexmkrc-del-repositorio). latexmk la lee automáticamente
# cuando se ejecuta desde la raíz de esta carpeta:  latexmk
$pdf_mode = 1;                 # pdfLaTeX, como indica la primera línea del .tex
$out_dir = 'build';            # todo lo generado va a build/, que Git ignora
$warnings_as_errors = 1;       # una referencia o cita sin resolver hace fallar la compilación
$pdflatex = 'pdflatex -interaction=nonstopmode -halt-on-error -file-line-error %O %S';
@default_files = ('guia-redes-powershell.tex');
