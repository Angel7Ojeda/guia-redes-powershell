# Órdenes habituales del proyecto (ver README.md):
#   make           compila la guía en build/guia-redes-powershell.pdf
#   make test      comprueba el PDF y los bloques de la guía (tests/smoke.sh)
#   make banco     regenera el banco de pruebas tests/pruebas-guia-red.ps1
#   make clean     borra los archivos auxiliares de LaTeX (conserva el PDF)
#   make distclean borra la carpeta build/ completa

SRC := src/guia-redes-powershell.tex

.PHONY: all pdf test banco clean distclean

all: pdf

pdf:
	latexmk $(SRC)

test:
	bash tests/smoke.sh

banco:
	python3 tests/herramientas/construir_banco.py $(SRC) tests/pruebas-guia-red.ps1

clean:
	latexmk -c $(SRC)

distclean:
	rm -rf build
