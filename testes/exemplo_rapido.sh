#!/usr/bin/env bash
# =============================================================================
# Exemplo rápido: compila os dois programas e gera quatro pontilhados da mesma
# imagem, com os mesmos pontos iniciais. Leva menos de um minuto.
#
# Uso:
#   bash testes/exemplo_rapido.sh            # café
#   bash testes/exemplo_rapido.sh lena       # Lena
#
# As imagens ficam em saida/exemplo/<imagem>/.
# =============================================================================
set -euo pipefail
export LC_NUMERIC=C
cd "$(dirname "$0")/.."
if [ -d /c/msys64/ucrt64/bin ]; then export PATH="/c/msys64/ucrt64/bin:$PATH"; fi   # Windows (Git Bash)
if command -v make >/dev/null 2>&1; then make --no-print-directory; else mingw32-make --no-print-directory; fi

IMAGEM=${1:-cafe}
IMG=imagens/pgm/$IMAGEM.pgm
PONTOS=10000
ITERACOES=100
SAIDA=saida/exemplo/$IMAGEM
[ -f "$IMG" ] || { echo "Erro: $IMG não encontrada (use cafe ou lena)." >&2; exit 1; }
mkdir -p "$SAIDA"

# Largura e altura da imagem (as saídas têm o dobro do tamanho)
read -r LARG ALT < <(awk '{ sub(/#.*/, ""); for (i = 1; i <= NF; i++) { n++; if (n == 2) l = $i + 0; if (n == 3) { print l, $i + 0; exit } } }' "$IMG")

# Pontos iniciais usados nas quatro execuções (0 iterações só gera os pontos)
./build/proposto -s 2026 -I 0 -F 0 "$IMG" "$PONTOS" 0 "$SAIDA/inicial.txt" 2>/dev/null

rodar() {                              # rodar <nome> <programa> [opções]
    local nome=$1 programa=$2
    shift 2
    "$programa" "$@" -l "$SAIDA/inicial.txt" -o -F 0 -W $(( LARG * 2 )) -H $(( ALT * 2 )) \
        "$IMG" "$PONTOS" "$ITERACOES" "$SAIDA/$nome.png" 2> "$SAIDA/$nome.log"
    printf '%-16s %6.2f s   %s\n' "$nome" "$(grep -o 'Total time = [0-9.]*' "$SAIDA/$nome.log" | grep -o '[0-9.]*$')" "$SAIDA/$nome.png"
}
rodar baseline         ./build/baseline                  # programa original
rodar proposto_K7      ./build/proposto -K 7 -n          # 7 vizinhos, com normalização
rodar proposto_K1_P    ./build/proposto -K 1 -P          # regra original, com várias threads
rodar proposto_K19_P   ./build/proposto -K 19 -n -P      # 19 vizinhos, com várias threads
