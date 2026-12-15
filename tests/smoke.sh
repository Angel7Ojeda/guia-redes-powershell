#!/usr/bin/env bash
# Prueba de humo de la guía en Linux (make test). Comprueba el PDF compilado
# y los bloques de órdenes sin ejecutarlos, porque son de Windows PowerShell:
#   - compilación limpia: sin cajas desbordadas ni referencias sin resolver, y
#     con todas las fuentes incrustadas;
#   - reglas de los bloques (validar.py): indicador de privilegios, sin
#     tabuladores, sin sintaxis exclusiva de PowerShell 7, etc.;
#   - copiado desde el PDF: cada línea de código sale igual con pdftotext,
#     pdftotext -raw y pdfminer, y ninguna se parte con una marca de corte;
#   - el contenido de cada bloque reconstruido desde el PDF es idéntico al .tex;
#   - el banco de pruebas (tests/pruebas-guia-red.ps1) y los scripts de
#     scripts/ están al día con la guía.
# La sintaxis de los bloques en PowerShell 5.1 y 7 la comprueba tests/smoke.ps1
# en Windows; el banco completo se ejecuta en un equipo real (README.md).
set -u
cd "$(dirname "$0")/.."
SRC=src/guia-redes-powershell.tex
PDF=build/guia-redes-powershell.pdf
LOG=build/guia-redes-powershell.log
HERR=tests/herramientas
ok=0
fallos=0
pasa() { ok=$((ok + 1)); echo "  ok     $1"; }
falla() { fallos=$((fallos + 1)); echo "  FALLO  $1"; }

if [ ! -f "$PDF" ] || [ ! -f "$LOG" ]; then
    echo "Falta $PDF: compile antes la guía con 'make'." >&2
    exit 1
fi

echo "== Compilación"
n=$(grep -c 'Overfull' "$LOG")
if [ "$n" -eq 0 ]; then pasa "sin cajas desbordadas"; else falla "$n cajas desbordadas (Overfull) en $LOG"; fi
if grep -qiE 'undefined (reference|citation)|There were undefined' "$LOG"; then
    falla "hay referencias sin resolver"
else
    pasa "sin referencias sin resolver"
fi
n=$(pdffonts "$PDF" | awk 'NR > 2 && $5 != "yes"' | wc -l)
if [ "$n" -eq 0 ]; then pasa "todas las fuentes incrustadas"; else falla "$n fuentes sin incrustar"; fi

echo "== Reglas de los bloques (validar.py)"
salida=$(python3 "$HERR/validar.py" "$SRC")
echo "  $(echo "$salida" | head -n 1)"
# Las líneas de 81 a 84 caracteres caben en el ancho del PDF (lo confirma el
# copiado); a partir de 85 se partirían.
graves=$(echo "$salida" | tail -n +2 | grep -vE 'línea de 8[1-4] caracteres' || true)
if [ -z "$graves" ]; then
    pasa "sin avisos (indicador de privilegios, tabuladores, sintaxis de PowerShell 7, líneas largas...)"
else
    falla "avisos de validar.py:"
    echo "$graves" | sed 's/^/           /'
fi

echo "== Copiado desde el PDF (copiado.py)"
salida=$(python3 "$HERR/copiado.py" "$SRC" "$PDF")
while IFS= read -r linea; do
    case "$linea" in
        *"líneas idénticas"*)
            if echo "$linea" | awk -F'[ /;]+' '{ exit !($2 == $3 && $NF == 0) }'; then
                pasa "$linea"
            else
                falla "$linea"
            fi ;;
        *FALTA*) echo "           $linea" ;;
    esac
done <<< "$salida"

echo "== Bloques reconstruidos desde el PDF (reconstruir_pdf.py)"
rm -rf build/desde-pdf
python3 "$HERR/reconstruir_pdf.py" "$SRC" "$PDF" build/desde-pdf > build/reconstruccion.txt
resumen=$(python3 - <<'EOF'
import json
inf = json.load(open('build/desde-pdf/informe.json', encoding='utf-8'))
malos = [b['bloque'] for b in inf for d in b['diferencias'] if d['tipo'] in ('contenido', 'falta')]
print(len(inf), len(set(malos)), ' '.join(str(x) for x in sorted(set(malos))))
EOF
)
read -r total malos lista <<< "$resumen"
if [ "$malos" -eq 0 ]; then
    pasa "$total bloques con el mismo contenido que el .tex (la sangría puede variar en ±2 columnas)"
else
    falla "$malos bloques con contenido distinto en el PDF: $lista"
fi

echo "== Banco de pruebas al día"
python3 "$HERR/construir_banco.py" "$SRC" build/banco-control.ps1 > /dev/null
if cmp -s build/banco-control.ps1 tests/pruebas-guia-red.ps1; then
    pasa "tests/pruebas-guia-red.ps1 corresponde a la guía actual"
else
    falla "tests/pruebas-guia-red.ps1 no corresponde a la guía: ejecute 'make banco'"
fi

echo "== Scripts descargables al día"
if salida=$(python3 "$HERR/generar_scripts.py" --check "$SRC" scripts); then
    pasa "$salida"
else
    falla "scripts/ no corresponde a la guía: ejecute 'make scripts'"
    echo "$salida" | sed 's/^/           /'
fi

echo
echo "Comprobaciones superadas: $ok; fallidas: $fallos"
[ "$fallos" -eq 0 ]
