#!/usr/bin/env bash
# =============================================================================
# Verifica, nas duas imagens, se:
#   1. com K = 1, nossa versão dá o mesmo resultado do programa original;
#   2. o modo -P dá o mesmo resultado com 1 thread e com várias.
# Os arquivos com as posições finais dos pontos precisam ser idênticos.
# Leva cerca de um minuto.
#
# Uso:
#   bash testes/verificar.sh                 # semente 2026
#   SEMENTE=42 bash testes/verificar.sh      # outra semente
#
# Os arquivos ficam em saida/verificar/<imagem>/.
# =============================================================================
set -euo pipefail
cd "$(dirname "$0")/.."
if [ -d /c/msys64/ucrt64/bin ]; then export PATH="/c/msys64/ucrt64/bin:$PATH"; fi   # Windows (Git Bash)
if command -v make >/dev/null 2>&1; then make --no-print-directory; else mingw32-make --no-print-directory; fi

SEMENTE=${SEMENTE:-2026}
PONTOS=10000
ITERACOES=100
THREADS=$(nproc)
if (( THREADS < 2 )); then THREADS=2; fi
falhas=0

rodar() {                              # rodar <nome> <programa> [opções]
    local nome=$1 programa=$2
    shift 2
    "$programa" "$@" -l "$SAIDA/inicial.txt" -F 0 "$IMG" "$PONTOS" "$ITERACOES" "$SAIDA/$nome.txt" 2>/dev/null
}
comparar() {                           # comparar <descrição> <arquivo 1> <arquivo 2>
    if cmp -s "$SAIDA/$2.txt" "$SAIDA/$3.txt"; then
        echo "IDÊNTICO   $1"
    else
        echo "DIFERENTE  $1"
        falhas=$(( falhas + 1 ))
    fi
}

for imagem in cafe lena; do
    IMG=imagens/pgm/$imagem.pgm
    SAIDA=saida/verificar/$imagem
    mkdir -p "$SAIDA"
    ./build/proposto -s "$SEMENTE" -I 0 -F 0 "$IMG" "$PONTOS" 0 "$SAIDA/inicial.txt" 2>/dev/null

    rodar baseline ./build/baseline
    rodar K1_serial ./build/proposto -K 1
    comparar "$imagem: programa original e nossa versão com K = 1" baseline K1_serial
    for K in 1 19; do
        rodar "K${K}_P_1thread" ./build/proposto -K "$K" -n -P -J 1
        rodar "K${K}_P_${THREADS}threads" ./build/proposto -K "$K" -n -P -J "$THREADS"
        comparar "$imagem: -P com 1 e $THREADS threads, K = $K" "K${K}_P_1thread" "K${K}_P_${THREADS}threads"
    done
done

if (( falhas > 0 )); then echo "$falhas verificação(ões) com diferença."; exit 1; fi
echo "Todas as verificações passaram."
