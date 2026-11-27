#!/usr/bin/env bash
# =============================================================================
# Hipótese 1.1: para a mesma imagem e o mesmo número de pontos, um K maior
# chega à "imagem resultado" em menos iterações?
#
# O que o script faz:
#   1. Compila (make)
#   2. Gera UM conjunto inicial de pontos e o reutiliza para todos os K (-l).
#      Assim a única diferença entre as execuções é o K. (Com -I 0 ou -I 1 cada
#      execução sortearia um ponto de partida diferente.)
#   3. Roda o algoritmo para cada K, um K por vez, gravando com -R o estado exato
#      das iterações que aparecem no vídeo (gravar não altera o resultado).
#   4. Monta um GIF com os K lado a lado, em linhas de COLUNAS painéis; cada
#      quadro mostra todos os K na mesma iteração.
#   5. Gera tabelas (CSV) de convergência e imprime um resumo.
#
# Uso, a partir da raiz do repositório (branch topic/k-multi):
#   bash scripts/hipotese_1_1.sh
# Qualquer parâmetro da configuração pode ser trocado na chamada, por exemplo:
#   N=2000 KS="1 2 3 5" bash scripts/hipotese_1_1.sh
#
# Saída em results/h11/ (ignorada pelo git):
#   hipotese_1_1.gif     vídeo lado a lado
#   resumo.txt           tabela-resumo (a mesma impressa no final)
#   K<k>_passos.csv      por iteração: maior deslocamento de um ponto (px), etc.
#   K<k>_distancia.csv   por quadro gravado: distância média de cada ponto até a
#                        posição final dele (px) e % de pontos a mais de 0,5 px
#   K<k>_final.png/.txt  resultado final de cada K
#   K<k>.log             saída completa do programa
#   frames/K<k>/         um .png por iteração gravada (os .txt são apagados depois
#                        das medidas, porque ocupam ~400 KB cada)
# =============================================================================
set -euo pipefail

# -----------------------------------------------------------------------------
# Configuração (tudo fixo, exceto o K)
# -----------------------------------------------------------------------------
IMG=${IMG:-data/images/cafe.pgm}   # imagem de entrada (PGM P2)
N=${N:-10000}                      # número de pontos
ITERACOES=${ITERACOES:-500}        # número de iterações
KS=${KS:-"1 2 3 7 11 19"}          # valores de K, na ordem em que aparecem no vídeo
INIT=${INIT:-0}                    # ponto de partida: 0 aleatório, 1 aleatório ponderado
                                   # (padrão do artigo), 2 método 2048 (determinístico)
MULTITHREAD=${MULTITHREAD:-0}      # 0 = serial (o algoritmo do artigo)
                                   # 1 = modo paralelo (-P), com todos os núcleos.
                                   #     Atenção: o -P muda o algoritmo (todos os pontos
                                   #     andam ao mesmo tempo), não só a velocidade.
OPCOES=${OPCOES:-}                 # opções extras, iguais para todos os K (ex.: "-e")
DURACAO_MAX=${DURACAO_MAX:-30}     # duração máxima do GIF, em segundos. As iterações
                                   # são divididas igualmente entre os segundos, com
                                   # no máximo 1 s por quadro
FPS_MAX=${FPS_MAX:-20}             # limite de quadros por segundo; acima disso, o vídeo
                                   # mostra uma iteração a cada PASSO (ver abaixo)
COLUNAS=${COLUNAS:-3}              # painéis por linha no vídeo
SAIDA=${SAIDA:-results/h11}

# -----------------------------------------------------------------------------
# Ambiente
# -----------------------------------------------------------------------------
# No Windows (Git Bash), usa o MSYS2 UCRT64: compilador, cairo e ImageMagick.
# Só a pasta ucrt64/bin: pôr também C:\msys64\usr\bin no PATH do Git Bash troca
# sed/sort/ls pelos do MSYS2, e eles recebem argumentos corrompidos.
# Atenção: no Windows, "convert" é uma ferramenta do sistema que converte discos,
# não o ImageMagick! Por isso o script prefere "magick" (ImageMagick 7).
if [ -d /c/msys64/ucrt64/bin ]; then export PATH="/c/msys64/ucrt64/bin:$PATH"; fi
if command -v magick >/dev/null 2>&1; then IM=magick; else IM=convert; fi
BIN=./build/agbn-serial

if [ ! -f "$IMG" ]; then
    echo "Erro: imagem $IMG não encontrada. Você está na branch topic/k-multi?" >&2
    exit 1
fi

# Compila o programa, se preciso
if command -v make >/dev/null 2>&1; then
    make --no-print-directory build/agbn-serial
else
    # Git Bash no Windows: usa o mingw32-make do UCRT64. Ele não reconhece o ".exe"
    # e recompilaria sempre, então só compila se o executável faltar ou estiver velho.
    compilar=0
    [ -e "$BIN.exe" ] || compilar=1
    for f in src/* Makefile; do if [ "$f" -nt "$BIN.exe" ]; then compilar=1; fi; done
    if (( compilar )); then mingw32-make --no-print-directory build/agbn-serial; fi
fi

# O executável precisa das opções -K e -R (o código original, na main, não tem)
uso=$("$BIN" 2>&1 || true)
case "$uso" in
    *"-K <k>"*"-R <n>"*) ;;
    *) echo "Erro: $BIN não tem as opções -K e -R. Compile o código atual da branch topic/k-multi." >&2
       exit 1 ;;
esac

PARALELO=""
MODO="desativado (serial)"
if [ "$MULTITHREAD" = 1 ]; then PARALELO="-P"; MODO="ativado (-P)"; fi

# Lado maior da imagem: o programa salva as coordenadas em [0,1] relativas a ele
NPIX=$(head -c 1000 "$IMG" | sed 's/#.*//' | tr -s ' \t\r\n' '\n' \
       | awk 'NF { t[++n] = $1 } END { print (t[2] + 0 > t[3] + 0 ? t[2] : t[3]) }')

# -----------------------------------------------------------------------------
# Quadros do vídeo: iterações 0, PASSO, 2·PASSO, ... e a última. PASSO = 1 (todas
# as iterações) sempre que couber em DURACAO_MAX segundos a até FPS_MAX quadros
# por segundo. O tempo é dividido igualmente entre os quadros; o GIF só aceita
# centésimos de segundo inteiros, então o total pode ficar um pouco abaixo.
# -----------------------------------------------------------------------------
MAXQ=$(( DURACAO_MAX * FPS_MAX ))
PASSO=$(( (ITERACOES + MAXQ - 2) / (MAXQ - 1) ))     # arredondado para cima
if (( PASSO < 1 )); then PASSO=1; fi
QUADROS_VIDEO=$(seq 0 "$PASSO" "$ITERACOES")
if (( ITERACOES % PASSO != 0 )); then QUADROS_VIDEO="$QUADROS_VIDEO $ITERACOES"; fi
NQ=$(echo $QUADROS_VIDEO | wc -w)
ATRASO=$(( 100 * DURACAO_MAX / NQ ))                 # centésimos de segundo por quadro
if (( ATRASO > 100 )); then ATRASO=100; fi           # no máximo 1 s por quadro

rm -rf "$SAIDA/frames" "$SAIDA/video"
mkdir -p "$SAIDA/video"

# -----------------------------------------------------------------------------
# 1. Ponto de partida comum (0 iterações = só a inicialização)
# -----------------------------------------------------------------------------
echo ">> Gerando o conjunto inicial ($N pontos, -I $INIT)"
"$BIN" -I "$INIT" -F 0 "$IMG" "$N" 0 "$SAIDA/inicial.txt" 2> "$SAIDA/inicial.log"

# -----------------------------------------------------------------------------
# 2. Uma execução por K, todas partindo de inicial.txt, um K por vez.
#    Logo depois de cada execução, calcula as medidas e apaga os .txt dos quadros.
# -----------------------------------------------------------------------------
declare -A IDX                                       # iterações com quadro gravado, por K
for K in $KS; do
    echo ">> Rodando K = $K ($ITERACOES iterações, multithreading $MODO, gravando a cada $PASSO)"
    d="$SAIDA/frames/K$K"
    mkdir -p "$d"
    "$BIN" -K "$K" $PARALELO $OPCOES -l "$SAIDA/inicial.txt" -o -R "$PASSO" -F 5 -f "$d/f_" \
        "$IMG" "$N" "$ITERACOES" "$SAIDA/K${K}_final.png" "$SAIDA/K${K}_final.txt" \
        2> "$SAIDA/K$K.log"

    # O estado final exato entra como quadro da última iteração (se ainda não estiver lá)
    printf -v ult 'f_%08d' "$ITERACOES"
    [ -e "$d/$ult.png" ] || cp "$SAIDA/K${K}_final.png" "$d/$ult.png"
    [ -e "$d/$ult.txt" ] || cp "$SAIDA/K${K}_final.txt" "$d/$ult.txt"
    IDX[$K]=$(ls "$d" | sed -n 's/^f_0*\([0-9][0-9]*\)\.png$/\1/p' | sort -n | tr '\n' ' ')

    # Por iteração; "iteracao" = estado depois de i iterações (igual aos quadros)
    tr '\r' '\n' < "$SAIDA/K$K.log" \
    | sed -n 's/^Itrtn \([0-9]*\): stepMax = \([^,]*\), #clamped = *\([0-9]*\), gradLenAvg\/Max = \([^/]*\)\/\([^,]*\).*/\1,\2,\3,\4,\5/p' \
    | awk -F, 'BEGIN { print "iteracao,passo_max_px,pontos_limitados,grad_medio,grad_max" }
               { printf "%d,%s,%s,%s,%s\n", $1 + 1, $2, $3, $4, $5 }' > "$SAIDA/K${K}_passos.csv"

    # Distância de cada ponto até a posição final dele, em cada quadro gravado
    {
        echo "iteracao,dist_media_px,pct_acima_0.5px"
        for i in ${IDX[$K]}; do
            printf -v f '%s/f_%08d.txt' "$d" "$i"
            awk -v n="$NPIX" -v it="$i" '
                NR == FNR { if (FNR > 1) { fx[FNR] = $1; fy[FNR] = $2 }; next }
                FNR > 1   { dx = ($1 - fx[FNR]) * n; dy = ($2 - fy[FNR]) * n
                            d = sqrt(dx * dx + dy * dy); s += d; if (d > 0.5) c++; m++ }
                END       { printf "%d,%.4f,%.2f\n", it, s / m, 100 * c / m }' \
                "$SAIDA/K${K}_final.txt" "$f"
        done
    } > "$SAIDA/K${K}_distancia.csv"
    rm -f "$d"/f_*.txt
done

# -----------------------------------------------------------------------------
# 3. Vídeo
# -----------------------------------------------------------------------------
# Quadro do K $1 na iteração $2: o gravado naquela iteração (exato). Se faltar
# (execução interrompida, por exemplo), usa o último anterior.
quadro_ate() {
    local f melhor=0 i
    printf -v f '%s/frames/K%s/f_%08d.png' "$SAIDA" "$1" "$2"
    if [ -e "$f" ]; then printf '%s' "$f"; return; fi
    for i in ${IDX[$1]}; do
        if (( i <= $2 )); then melhor=$i; else break; fi
    done
    printf '%s/frames/K%s/f_%08d.png' "$SAIDA" "$1" "$melhor"
}

# Monta o quadro da iteração $1 no arquivo $2: painéis em linhas de COLUNAS
compor() {
    local it=$1 saida=$2 n=0 K args=( '(' )
    for K in $KS; do
        if (( n > 0 && n % COLUNAS == 0 )); then args+=( +append ')' '(' ); fi
        args+=( '(' "$(quadro_ate "$K" "$it")" -background white -gravity north
                -splice 0x34 -pointsize 22 -fill black -annotate +0+6 "K = $K"
                -bordercolor white -border 6 ')' )
        n=$((n + 1))
    done
    args+=( +append ')' )
    $IM "${args[@]}" -background white -gravity center -append +repage \
        -gravity north -splice 0x40 -pointsize 26 -fill black \
        -annotate +0+8 "Iteração $it de $ITERACOES" "$saida"
}

# Confere se todos os quadros do vídeo são estados exatos (gravados naquela iteração)
exatos=0
for it in $QUADROS_VIDEO; do
    ok=1
    for K in $KS; do
        printf -v f '%s/frames/K%s/f_%08d.png' "$SAIDA" "$K" "$it"
        if [ ! -e "$f" ]; then ok=0; fi
    done
    exatos=$((exatos + ok))
done

# Os quadros são montados em paralelo (só a montagem do vídeo; as execuções do
# algoritmo acima já terminaram e rodaram uma de cada vez)
echo ">> Montando o vídeo ($NQ quadros)"
JOBS=$(nproc 2>/dev/null || echo 4)
q=0
for it in $QUADROS_VIDEO; do
    printf -v saida_q '%s/video/q_%05d.png' "$SAIDA" "$q"
    compor "$it" "$saida_q" &
    if (( $(jobs -rp | wc -l) >= JOBS )); then wait -n; fi
    q=$((q + 1))
done
wait
$IM -delay "$ATRASO" -loop 0 "$SAIDA"/video/q_*.png -layers Optimize "$SAIDA/hipotese_1_1.gif"

# -----------------------------------------------------------------------------
# 4. Resumo
# -----------------------------------------------------------------------------
# Primeira iteração (entre os quadros gravados) com distância média até o final < $2 px.
# (O passo máximo de K<k>_passos.csv não entra no resumo: ele é o maior passo entre
# todos os pontos, então um único ponto oscilando decide o valor.)
dist_abaixo() {
    awk -F, -v t="$2" 'NR > 1 && $2 < t { print $1; achou = 1; exit }
                       END { if (!achou) print "-" }' "$SAIDA/K${1}_distancia.csv"
}
{
    echo "Imagem $IMG, $N pontos, $ITERACOES iterações, -I $INIT, multithreading $MODO, opções extras: '${OPCOES}'"
    echo
    echo "Iteração em que a distância média dos pontos até a posição final (iteração $ITERACOES) fica abaixo de:"
    echo "('-' = não chegou lá)"
    printf '%4s | %9s | %8s | %8s | %8s\n' K "tempo (s)" "< 2 px" "< 1 px" "< 0,5 px"
    for K in $KS; do
        t=$(grep -o 'Total time = [0-9.]*' "$SAIDA/K$K.log" | grep -o '[0-9.]*$')
        printf '%4s | %9.1f | %8s | %8s | %8s\n' "$K" "$t" \
            "$(dist_abaixo "$K" 2)" "$(dist_abaixo "$K" 1)" "$(dist_abaixo "$K" 0.5)"
    done
    echo
    echo "(o tempo inclui a gravação de um quadro .png e .txt a cada $PASSO iteração(ões))"
} | tee "$SAIDA/resumo.txt"
echo
awk -v q="$q" -v a="$ATRASO" -v s="$SAIDA" -v e="$exatos" -v p="$PASSO" \
    'BEGIN { printf "Vídeo: %s/hipotese_1_1.gif (%d quadros, uma iteração a cada %d, %.2f s por quadro, %.1f s no total)\n", s, q, p, a / 100, q * a / 100
             printf "Quadros com o estado exato da iteração indicada: %d de %d\n", e, q }'
