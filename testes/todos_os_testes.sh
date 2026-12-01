#!/usr/bin/env bash
# =============================================================================
# Testes finais: geram os tempos, as imagens e os GIFs do artigo e dos slides.
#
# Uso, a partir da raiz do repositório:
#   bash testes/todos_os_testes.sh            # todos os testes
#   bash testes/todos_os_testes.sh 1 3        # só os testes 1 e 3
#
# Testes:
#   1            Efeito de K: baseline e cada K, com as duas fórmulas
#                (teste1_media = média das distâncias; teste1_quadrados = -e)
#   2iteracoes   Hipótese 1: K > 1 com menos iterações que a baseline
#   2pontos      Hipótese 1: K > 1 com menos pontos que a baseline
#   3            Hipótese 2: K = 1 e K = K_MT, com e sem multithreading
#
# Qualquer parâmetro da configuração pode ser trocado na chamada, por exemplo:
#   IMG=imagens/pgm/lena.pgm bash testes/todos_os_testes.sh 1
# Rodar um teste de novo apaga o resultado anterior dele. Para guardar os dois (por
# exemplo, com outra semente ou sem a normalização), use outra pasta de saída:
#   SEMENTE=42 SAIDA=saida/semente_42 bash testes/todos_os_testes.sh
#   NORMALIZAR=0 SAIDA=saida/sem_normalizacao bash testes/todos_os_testes.sh 1
# Para refazer só as imagens e os GIFs (cores, tamanhos, tempos do GIF...), sem
# rodar o algoritmo de novo:
#   SO_MONTAR=1 FUNDO="#FFFFFF" bash testes/todos_os_testes.sh 1
#
# Como os testes são feitos:
#   - Baseline = programa original dos autores (build/baseline), sem mudanças.
#   - A semente gera UM arquivo de pontos iniciais, carregado por todos os
#     programas (-l). No teste com menos pontos, cada execução usa os primeiros
#     pontos desse mesmo arquivo.
#   - Os tempos são medidos sem gravar quadros, com uma execução de cada vez. Cada
#     configuração roda REPETICOES vezes, intercaladas com as outras. O resumo
#     mostra a mediana, o menor e o maior tempo.
#   - Os quadros dos GIFs são gravados em outra execução e mostram o estado exato
#     de cada iteração. O script para se alguma execução der um resultado diferente
#     da execução cronometrada.
#
# Saída em saida/<imagem>/<teste>/ (ignorada pelo git):
#   resumo.txt       tempos (mediana, mínimo, máximo) e comparações
#   tempos.csv       tempo de cada execução
#   *.gif            animação com os painéis lado a lado, no espaçamento do slide
#   final.png        imagens finais lado a lado, no mesmo espaçamento do GIF
#                    (testes 1 e 3; fundo transparente)
#   comparacao.png   (testes 2) todas as configurações, inclusive a baseline com as
#                    mesmas reduções, que serve de controle
#   imagens/         imagem final de cada configuração (fundo transparente)
#   dados/           pontos finais e log de cada configuração
#   quadros/, video/ arquivos intermediários dos GIFs (podem ser apagados)
# Em saida/<imagem>/: inicial*.txt (pontos iniciais) e ambiente.txt
# (parâmetros, semente, hardware e versões).
# =============================================================================
set -euo pipefail
export LC_NUMERIC=C                                  # números com ponto decimal
cd "$(dirname "$0")/.."                              # raiz do repositório

# -----------------------------------------------------------------------------
# Configuração dos testes
# -----------------------------------------------------------------------------
IMG=${IMG:-imagens/pgm/cafe.pgm}       # imagem de entrada (PGM P2)
SAIDA=${SAIDA:-saida}                  # pasta dos resultados
N=${N:-10000}                          # número de pontos da baseline
ITERACOES=${ITERACOES:-100}            # número de iterações da baseline
KS=${KS:-"2 7 19"}                     # valores de K (além da baseline, que é K = 1)
K_MT=${K_MT:-19}                       # K comparado com K = 1 no teste 3
SEMENTE=${SEMENTE:-2026}               # semente dos pontos iniciais (-I 0)
NORMALIZAR=${NORMALIZAR:-1}            # 1 = kernels na escala do K = 1 (-n); 0 = sem -n
PCT_ITERACOES=${PCT_ITERACOES:-"50 75 87 92"}     # teste 2iteracoes: % das iterações
PCT_PONTOS=${PCT_PONTOS:-"50 75 87.5 92"}         # teste 2pontos: % dos pontos
THREADS=${THREADS:-$(nproc)}           # threads do teste 3
REPETICOES=${REPETICOES:-3}            # execuções cronometradas de cada configuração

# -----------------------------------------------------------------------------
# Configuração das imagens e dos GIFs
# -----------------------------------------------------------------------------
ATRASO=${ATRASO:-20}                   # centésimos de segundo por iteração no GIF
ATRASO_PONTOS=${ATRASO_PONTOS:-10}     # idem, no teste 2pontos (a animação recomeça
                                       # a cada quantidade de pontos)
PAUSA=${PAUSA:-10}                     # segundos parados no resultado
LARGURA_CANVA=${LARGURA_CANVA:-295.6}  # largura de cada imagem no slide (1920 x 1080)
ESPACO_CANVA=${ESPACO_CANVA:-115}      # espaço entre as imagens no slide
FUNDO=${FUNDO:-"#E0E0E0"}              # cor de fundo do GIF (a mesma do slide)
COR_TEXTO=${COR_TEXTO:-"#1E2A4A"}      # cor dos rótulos (só os testes 2 têm rótulos)
TAM_TEXTO=${TAM_TEXTO:-24}             # tamanho dos rótulos
FONTE=${FONTE:-}                       # fonte dos rótulos; vazio = padrão do ImageMagick
ESCALA_PNG=${ESCALA_PNG:-3}            # tamanho das imagens finais em relação à entrada
SO_MONTAR=${SO_MONTAR:-0}              # 1 = refaz só imagens e GIFs de testes já rodados

# -----------------------------------------------------------------------------
# Ambiente
# -----------------------------------------------------------------------------
# No Windows (Git Bash), usa só a pasta ucrt64/bin do MSYS2. A usr/bin dele pode
# conflitar com o Git Bash.
if [ -d /c/msys64/ucrt64/bin ]; then export PATH="/c/msys64/ucrt64/bin:$PATH"; fi
if command -v magick >/dev/null 2>&1; then IM=magick; else IM=convert; fi
BASE=./build/baseline                  # programa original dos autores
BIN=./build/proposto                   # nossa versão
JOBS=$(nproc)                          # processos paralelos, só para desenhar e montar

erro() { echo "Erro: $*" >&2; exit 1; }
[ -f "$IMG" ] || erro "imagem $IMG não encontrada."

if command -v make >/dev/null 2>&1; then make --no-print-directory; else mingw32-make --no-print-directory; fi
uso=$("$BIN" 2>&1 || true)
case "$uso" in *"-R <n>"*" -n "*"-s <seed>"*) ;; *) erro "$BIN não tem as opções -R, -n e -s." ;; esac

NORM=""
if [ "$NORMALIZAR" = 1 ]; then NORM="-n"; fi
FONTE_ARGS=()
if [ -n "$FONTE" ]; then FONTE_ARGS=( -font "$FONTE" ); fi

# Largura e altura da imagem de entrada, e espaço entre painéis na mesma proporção do slide
read -r LARG ALT < <(head -c 1000 "$IMG" | sed 's/#.*//' | tr -s ' \t\r\n' '\n' \
                     | awk 'NF { t[++n] = $1 } END { print t[2], t[3] }')
ESPACO=$(awk -v l="$LARG" -v e="$ESPACO_CANVA" -v c="$LARGURA_CANVA" 'BEGIN { printf "%d", l * e / c + 0.5 }')
ALT_ROTULO=$(( TAM_TEXTO * 2 ))

RAIZ=$SAIDA/$(basename "$IMG" .pgm)
mkdir -p "$RAIZ"
PALETA=$RAIZ/paleta.png                # tons entre o preto, o texto e o fundo (GIFs menores)
$IM -size 1x24 gradient:"$FUNDO-black" -size 1x8 gradient:"$FUNDO-$COR_TEXTO" -append "$PALETA"

INICIAL=$RAIZ/inicial.txt
if [ "$SO_MONTAR" != 1 ]; then
    "$BIN" -s "$SEMENTE" -I 0 -F 0 "$IMG" "$N" 0 "$INICIAL" 2> "$RAIZ/inicial.log"
    {
        echo "Data: $(date '+%Y-%m-%d %H:%M')"
        echo "Commit: $(git rev-parse --short HEAD)$(git diff --quiet HEAD -- algoritmo_baseline algoritmo_proposto imagens testes Makefile || echo ' (com mudanças sem commit)')"
        echo "Imagem: $IMG (${LARG}x${ALT}); pontos: $N; iterações: $ITERACOES; K: 1 (baseline) $KS"
        echo "Pontos iniciais: -I 0, semente $SEMENTE; normalização dos kernels (-n): $NORMALIZAR"
        echo "Repetições: $REPETICOES; threads no teste 3: $THREADS"
        echo "Processador: $(grep -m1 'model name' /proc/cpuinfo | sed 's/.*: //') ($(nproc) threads)"
        echo "Sistema: $(uname -s -r)"
        echo "Compilador: $(g++ --version | head -1 | tr -d '\r')"
    } > "$RAIZ/ambiente.txt"
fi

# -----------------------------------------------------------------------------
# Configurações de um teste
# -----------------------------------------------------------------------------
declare -A C_PROG C_INI C_N C_IT C_OPC
iniciar_teste() {                      # iniciar_teste <pasta>
    D=$RAIZ/$1
    NOMES=()
    if [ "$SO_MONTAR" = 1 ]; then
        [ -f "$D/tempos.csv" ] || erro "o teste $1 ainda não foi rodado (tire o SO_MONTAR=1)."
        rm -rf "${D:?}/video" "${D:?}/imagens"
    else
        rm -rf "${D:?}"
    fi
    mkdir -p "$D/dados" "$D/quadros" "$D/video" "$D/imagens"
    echo; echo "=== $1"
}
config() {                             # config <nome> <programa> <pontos iniciais> <nº pontos> <iterações> [opções]
    local c=$1
    NOMES+=( "$c" ); C_PROG[$c]=$2; C_INI[$c]=$3; C_N[$c]=$4; C_IT[$c]=$5
    shift 5
    C_OPC[$c]="$*"
}

# Cronometra todas as configurações, sem gravar quadros, e guarda os pontos finais
medir() {
    if [ "$SO_MONTAR" = 1 ]; then return; fi
    local r c t
    echo "config,repeticao,tempo_s" > "$D/tempos.csv"
    for (( r = 1; r <= REPETICOES; r++ )); do
        echo ">> Medindo os tempos (repetição $r de $REPETICOES)"
        for c in "${NOMES[@]}"; do
            "${C_PROG[$c]}" ${C_OPC[$c]} -l "${C_INI[$c]}" -F 0 "$IMG" "${C_N[$c]}" "${C_IT[$c]}" \
                "$D/dados/$c.tmp.txt" 2> "$D/dados/$c.log"
            t=$(grep -o 'Total time = [0-9.]*' "$D/dados/$c.log" | grep -o '[0-9.]*$')
            echo "$c,$r,$t" >> "$D/tempos.csv"
            if (( r > 1 )); then
                cmp -s "$D/dados/$c.tmp.txt" "$D/dados/$c.txt" || erro "$c deu resultados diferentes entre as repetições."
            fi
            mv "$D/dados/$c.tmp.txt" "$D/dados/$c.txt"
        done
    done
}
mediana() {                            # mediana <config>
    awk -F, -v c="$1" 'NR > 1 && $1 == c { print $3 }' "$D/tempos.csv" | sort -n \
    | awk '{ v[NR] = $1 } END { printf "%.6f", (NR % 2 ? v[(NR + 1) / 2] : (v[NR / 2] + v[NR / 2 + 1]) / 2) }'
}

# Desenha um arquivo de pontos (0 iterações): desenhar <pontos.txt> <saida.png> <escala>
desenhar() {
    "$BIN" -K 1 -l "$1" -F 0 -W $(( LARG * $3 )) -H $(( ALT * $3 )) "$IMG" 1 0 "$2" 2>/dev/null
}
esperar_vaga() { while (( $(jobs -rp | wc -l) >= JOBS )); do wait -n || true; done; }

# Grava o estado exato de todas as iterações de uma configuração, em quadros/<config>/
gravar() {                             # gravar <config>
    if [ "$SO_MONTAR" = 1 ]; then return; fi
    local c=$1 d=$D/quadros/$1 t n
    echo ">> Gravando os quadros de $c"
    mkdir -p "$d"
    if [ "${C_PROG[$c]}" = "$BASE" ]; then
        # O programa dos autores só grava quando algum ponto anda mais de 1 pixel da
        # saída. Com uma saída enorme (-W/-H), isso vale para todas as iterações; como
        # só grava os pontos (-F 1), nenhuma imagem desse tamanho é criada.
        "$BASE" ${C_OPC[$c]} -l "${C_INI[$c]}" -W 1000000 -H 1000000 -F 1 -f "$d/f_" \
            "$IMG" "${C_N[$c]}" "${C_IT[$c]}" "$d/final.txt" 2> "$d/gravacao.log"
        for t in "$d"/f_*.txt; do
            desenhar "$t" "${t%.txt}.png" 1 &
            esperar_vaga
        done
        wait
    else
        "${C_PROG[$c]}" ${C_OPC[$c]} -l "${C_INI[$c]}" -R 1 -F 5 -W "$LARG" -H "$ALT" -f "$d/f_" \
            "$IMG" "${C_N[$c]}" "${C_IT[$c]}" "$d/final.txt" 2> "$d/gravacao.log"
    fi
    n=$(find "$d" -name 'f_*.png' -size +0 | wc -l)
    (( n == C_IT[$c] + 1 )) || erro "$c: $n quadros gravados, em vez de $(( C_IT[$c] + 1 ))."
    cmp -s "$d/final.txt" "$D/dados/$c.txt" || erro "$c: o resultado gravado é diferente do cronometrado."
}
quadro() { printf '%s/quadros/%s/f_%08d.png' "$D" "$1" "$2"; }       # quadro <config> <iteração>

# Desenha a imagem final de todas as configurações
desenhar_finais() {
    local c
    echo ">> Desenhando as imagens finais"
    for c in "${NOMES[@]}"; do
        desenhar "$D/dados/$c.txt" "$D/imagens/$c.png" "$ESCALA_PNG" &
        esperar_vaga
        desenhar "$D/dados/$c.txt" "$D/video/final_$c.png" 1 &
        esperar_vaga
    done
    wait
    for c in "${NOMES[@]}"; do
        if [ ! -s "$D/imagens/$c.png" ] || [ ! -s "$D/video/final_$c.png" ]; then erro "faltou desenhar $c."; fi
    done
}

# -----------------------------------------------------------------------------
# Montagem das imagens e dos GIFs
# -----------------------------------------------------------------------------
# Guarda em LADO os argumentos para juntar as imagens com <espaço> px entre elas
lado_a_lado() {                        # lado_a_lado <espaço> <imagem>...
    local espaco=$1 img
    shift
    LADO=( "$1" )
    shift
    for img in "$@"; do
        LADO+=( '(' "$img" -background none -gravity west -splice "${espaco}x0" ')' )
    done
    LADO+=( -background none +append +repage )
}

# Painéis sobre a cor de fundo, com rótulos opcionais ("rótulo 1|rótulo 2|...").
# Nos rótulos, "%%" vira "%".
compor() {                             # compor <saida> <rotulos> <imagem>...
    local saida=$1 rotulos=$2 lista=() i dx pos args=()
    shift 2
    lado_a_lado "$ESPACO" "$@"
    args=( "${LADO[@]}" -background "$FUNDO" -alpha remove -alpha off )
    if [ -n "$rotulos" ]; then
        args+=( -gravity north -splice "0x$ALT_ROTULO" "${FONTE_ARGS[@]}" -pointsize "$TAM_TEXTO" -fill "$COR_TEXTO" )
        IFS='|' read -r -a lista <<< "$rotulos"
        for i in "${!lista[@]}"; do    # posição em relação ao centro da figura
            dx=$(( (2 * i - $# + 1) * (LARG + ESPACO) / 2 ))
            printf -v pos '%+d+%d' "$dx" $(( TAM_TEXTO / 3 ))
            args+=( -annotate "$pos" "${lista[$i]}" )
        done
    fi
    $IM "${args[@]}" +dither -remap "$PALETA" "$saida"
}

# Imagens finais lado a lado, com fundo transparente e no espaçamento do GIF
faixa_final() {                        # faixa_final <config>...
    local c imgs=()
    for c in "$@"; do imgs+=( "$D/imagens/$c.png" ); done
    lado_a_lado $(( ESPACO * ESCALA_PNG )) "${imgs[@]}"
    $IM "${LADO[@]}" "$D/final.png"
}

# Monta um GIF com os quadros video/q_NNNNN.png. Cada trecho "a-b" mostra os quadros
# de a até b e fica parado em b por PAUSA segundos. Depois, confere todos os pixels
# de todos os quadros do GIF com os originais.
# Os nomes dos quadros são passados um a um: com um intervalo que não começa em 0
# ("q_%05d.png[51-74]"), o ImageMagick 7 repete uma única imagem no GIF. Os comandos
# rodam dentro de video/ para os nomes ficarem curtos (o Windows limita o tamanho
# do comando). "-layers Optimize" não é usado porque muda alguns tons de cinza.
montar_gif() {                         # montar_gif <saida> <atraso> <a-b>...
    local saida=$1 atraso=$2 trecho a b i n=0 nome ultimo animados args partes=() inicio=0 fim
    shift 2
    echo ">> Montando $saida"
    for trecho in "$@"; do
        quadros_do_trecho "$trecho"
        args=()
        if (( ${#animados[@]} > 0 )); then args+=( -delay "$atraso" "${animados[@]}" ); fi
        # A pausa são quadros de 1 s, mais compatíveis do que um único quadro longo
        args+=( -delay 100 '(' "$ultimo" -duplicate $(( PAUSA - 1 )) ')' )
        ( cd "$D/video" && $IM "${args[@]}" -loop 0 -layers OptimizeFrame -layers OptimizeTransparency "parte_$n.gif" )
        partes+=( "$D/video/parte_$n.gif" )
        n=$(( n + 1 ))
    done
    if (( n == 1 )); then mv "${partes[0]}" "$saida"; else $IM "${partes[@]}" -loop 0 "$saida"; fi

    echo ">> Conferindo $saida"
    for trecho in "$@"; do             # cada trecho começa com um quadro completo
        quadros_do_trecho "$trecho"
        fim=$(( inicio + ${#animados[@]} + PAUSA - 1 ))
        a=$(cd "$D/video" && $IM "${animados[@]}" '(' "$ultimo" -duplicate $(( PAUSA - 1 )) ')' \
            -alpha off -colorspace sRGB -depth 8 rgb:- | md5sum)
        b=$($IM "${saida}[$inicio-$fim]" -coalesce -alpha off -colorspace sRGB -depth 8 rgb:- | md5sum)
        [ "$a" = "$b" ] || erro "$saida: os quadros $inicio a $fim são diferentes dos originais."
        inicio=$(( fim + 1 ))
    done
    n=$($IM identify -format '.' "$saida" 2>/dev/null | wc -c || true)
    (( n == 0 || n == inicio )) || erro "$saida tem $n quadros, em vez de $inicio."
    echo "   $inicio quadros idênticos aos originais"
}
quadros_do_trecho() {                  # preenche animados e ultimo (variáveis de montar_gif)
    local i nome
    animados=()
    for (( i = ${1%-*}; i < ${1#*-}; i++ )); do
        printf -v nome 'q_%05d.png' "$i"
        animados+=( "$nome" )
    done
    printf -v ultimo 'q_%05d.png' "${1#*-}"
}
conferir_quadros() {                   # conferir_quadros <quantidade>
    local n
    n=$(find "$D/video" -name 'q_*.png' -size +0 | wc -l)
    (( n == $1 )) || erro "$n quadros montados, em vez de $1."
}

# Tabela com os tempos de todas as configurações: tabela <config de referência>
tabela() {
    local ref c
    ref=$(mediana "$1")
    printf '%-18s | %11s | %8s | %8s | %s\n' "configuracao" "mediana (s)" "min (s)" "max (s)" "tempo / $1"
    for c in "${NOMES[@]}"; do
        awk -F, -v c="$c" -v med="$(mediana "$c")" -v ref="$ref" '
            NR > 1 && $1 == c { if (min == "" || $3 < min) min = $3; if ($3 > max) max = $3 }
            END { printf "%-18s | %11.2f | %8.2f | %8.2f | %.2fx\n", c, med, min, max, med / ref }' "$D/tempos.csv"
    done
}
cabecalho() {
    echo "$1"
    echo "Imagem $IMG, $N pontos e $ITERACOES iterações na baseline, -I 0 com semente $SEMENTE, -n: $NORMALIZAR, $REPETICOES repetições"
    echo "Tempos do algoritmo, sem gravar quadros. Programa dos autores: baseline*. Demais: nossa versão."
    echo
}

# -----------------------------------------------------------------------------
# Teste 1: efeito de K
# -----------------------------------------------------------------------------
teste1() {                             # teste1 <media|quadrados>
    local formula=$1 e="" K it nomes=( baseline ) imgs c
    if [ "$formula" = quadrados ]; then e="-e"; fi
    iniciar_teste "teste1_$formula"
    config baseline "$BASE" "$INICIAL" "$N" "$ITERACOES"
    for K in $KS; do
        config "K$K" "$BIN" "$INICIAL" "$N" "$ITERACOES" -K "$K" $NORM $e
        nomes+=( "K$K" )
    done
    medir
    for c in "${nomes[@]}"; do gravar "$c"; done
    desenhar_finais
    faixa_final "${nomes[@]}"
    echo ">> Montando os quadros"
    for (( it = 0; it <= ITERACOES; it++ )); do
        imgs=()
        for c in "${nomes[@]}"; do imgs+=( "$(quadro "$c" "$it")" ); done
        compor "$(printf '%s/video/q_%05d.png' "$D" "$it")" "" "${imgs[@]}" &
        esperar_vaga
    done
    wait
    conferir_quadros $(( ITERACOES + 1 ))
    montar_gif "$D/teste1_$formula.gif" "$ATRASO" "0-$ITERACOES"
    { cabecalho "Teste 1: efeito de K (fórmula: $formula)"; tabela baseline; } | tee "$D/resumo.txt"
}

# -----------------------------------------------------------------------------
# Teste 2, iterações: baseline pronta e K > 1 parando em cada % das iterações
# -----------------------------------------------------------------------------
teste2iteracoes() {
    local p K it q a=0 its=() trechos=() imgs rot pct
    for p in $PCT_ITERACOES; do
        its+=( "$(awk -v n="$ITERACOES" -v p="$p" 'BEGIN { printf "%d", n * p / 100 + 0.5 }')" )
    done
    iniciar_teste teste2_iteracoes
    for it in "${its[@]}" "$ITERACOES"; do
        config "baseline_$it" "$BASE" "$INICIAL" "$N" "$it"
        for K in $KS; do config "K${K}_$it" "$BIN" "$INICIAL" "$N" "$it" -K "$K" $NORM; done
    done
    medir
    for K in $KS; do
        gravar "K${K}_$ITERACOES"
        if [ "$SO_MONTAR" != 1 ]; then # parar antes = o mesmo estado da execução completa
            for it in "${its[@]}"; do
                cmp -s "$(quadro "K${K}_$ITERACOES" "$it" | sed 's/png$/txt/')" "$D/dados/K${K}_$it.txt" \
                    || erro "K=$K: parar na iteração $it deu um estado diferente do da execução completa."
            done
        fi
    done
    desenhar_finais
    echo ">> Montando os quadros"
    for (( it = 0; it <= ${its[-1]}; it++ )); do
        imgs=( "$D/video/final_baseline_$ITERACOES.png" )
        rot="Baseline: $ITERACOES iterações"
        pct=$(awk -v i="$it" -v n="$ITERACOES" 'BEGIN { printf "%d", 100 * i / n + 0.5 }')
        for K in $KS; do
            imgs+=( "$(quadro "K${K}_$ITERACOES" "$it")" )
            rot+="|Iteração $it ($pct%%)"
        done
        compor "$(printf '%s/video/q_%05d.png' "$D" "$it")" "$rot" "${imgs[@]}" &
        esperar_vaga
    done
    wait
    conferir_quadros $(( ${its[-1]} + 1 ))
    for it in "${its[@]}"; do trechos+=( "$a-$it" ); a=$(( it + 1 )); done
    montar_gif "$D/teste2_iteracoes.gif" "$ATRASO" "${trechos[@]}"
    grade "iterações" "${its[@]}" "$ITERACOES"
    { cabecalho "Teste 2: menos iterações (nome = configuração_iterações)"; tabela "baseline_$ITERACOES"; } | tee "$D/resumo.txt"
}

# Grade com todas as configurações: uma linha por redução, com a baseline na 1ª coluna
grade() {                              # grade <unidade> <valor>...
    local unidade=$1 v K imgs rot linhas=()
    shift
    echo ">> Montando comparacao.png"
    for v in "$@"; do
        imgs=( "$D/video/final_baseline_$v.png" )
        rot="Baseline: $v $unidade"
        for K in $KS; do
            imgs+=( "$D/video/final_K${K}_$v.png" )
            rot+="|K = $K: $v $unidade"
        done
        compor "$D/video/linha_$v.png" "$rot" "${imgs[@]}"
        linhas+=( "$D/video/linha_$v.png" )
    done
    $IM "${linhas[@]}" -append +repage "$D/comparacao.png"
}

# -----------------------------------------------------------------------------
# Teste 2, pontos: baseline pronta e K > 1 com menos pontos, desde a iteração 0
# -----------------------------------------------------------------------------
teste2pontos() {
    local p K it v q=0 i ini pts=() pcts=() trechos=() imgs rot
    for p in $PCT_PONTOS; do
        pts+=( "$(awk -v n="$N" -v p="$p" 'BEGIN { printf "%d", n * p / 100 + 0.5 }')" )
        pcts+=( "$p" )
    done
    iniciar_teste teste2_pontos
    for v in "${pts[@]}" "$N"; do
        ini=$RAIZ/inicial_$v.txt       # os primeiros v pontos do arquivo inicial
        if [ "$SO_MONTAR" != 1 ]; then
            awk -v n="$v" 'NR == 1 { print n; next } NR <= n + 1' "$INICIAL" > "$ini"
        fi
        config "baseline_$v" "$BASE" "$ini" "$v" "$ITERACOES"
        for K in $KS; do config "K${K}_$v" "$BIN" "$ini" "$v" "$ITERACOES" -K "$K" $NORM; done
    done
    medir
    for v in "${pts[@]}"; do
        for K in $KS; do gravar "K${K}_$v"; done
    done
    desenhar_finais
    echo ">> Montando os quadros"
    for i in "${!pts[@]}"; do
        v=${pts[$i]}
        trechos+=( "$q-$(( q + ITERACOES ))" )
        for (( it = 0; it <= ITERACOES; it++ )); do
            imgs=( "$D/video/final_baseline_$N.png" )
            rot="Baseline: $N pontos"
            for K in $KS; do
                imgs+=( "$(quadro "K${K}_$v" "$it")" )
                rot+="|$v pontos (${pcts[$i]}%%)"
            done
            compor "$(printf '%s/video/q_%05d.png' "$D" "$q")" "$rot" "${imgs[@]}" &
            esperar_vaga
            q=$(( q + 1 ))
        done
    done
    wait
    conferir_quadros "$q"
    montar_gif "$D/teste2_pontos.gif" "$ATRASO_PONTOS" "${trechos[@]}"
    grade pontos "${pts[@]}" "$N"
    { cabecalho "Teste 2: menos pontos (nome = configuração_pontos)"; tabela "baseline_$N"; } | tee "$D/resumo.txt"
}

# -----------------------------------------------------------------------------
# Teste 3: multithreading
# -----------------------------------------------------------------------------
# O -P muda o algoritmo (todos os pontos andam ao mesmo tempo), não só o número de
# threads. Por isso, também mede o -P com 1 thread:
#   serial -> -P com 1 thread: efeito de mudar o algoritmo
#   -P com 1 thread -> -P com THREADS threads: efeito só das threads
teste3() {
    local K o it imgs c paineis
    iniciar_teste teste3
    config baseline "$BASE" "$INICIAL" "$N" "$ITERACOES"
    for K in 1 "$K_MT"; do
        o="-K $K $NORM"
        config "K${K}_serial" "$BIN" "$INICIAL" "$N" "$ITERACOES" $o
        config "K${K}_P_1thread" "$BIN" "$INICIAL" "$N" "$ITERACOES" $o -P -J 1
        config "K${K}_P_${THREADS}threads" "$BIN" "$INICIAL" "$N" "$ITERACOES" $o -P -J "$THREADS"
    done
    medir
    cmp -s "$D/dados/baseline.txt" "$D/dados/K1_serial.txt" || erro "K=1 serial é diferente da baseline."
    for K in 1 "$K_MT"; do
        cmp -s "$D/dados/K${K}_P_1thread.txt" "$D/dados/K${K}_P_${THREADS}threads.txt" \
            || erro "K=$K: o -P mudou com o número de threads."
    done
    paineis=( baseline "K1_P_${THREADS}threads" "K${K_MT}_serial" "K${K_MT}_P_${THREADS}threads" )
    for c in "${paineis[@]}"; do gravar "$c"; done
    desenhar_finais
    faixa_final "${paineis[@]}"
    echo ">> Montando os quadros"
    for (( it = 0; it <= ITERACOES; it++ )); do
        imgs=()
        for c in "${paineis[@]}"; do imgs+=( "$(quadro "$c" "$it")" ); done
        compor "$(printf '%s/video/q_%05d.png' "$D" "$it")" "" "${imgs[@]}" &
        esperar_vaga
    done
    wait
    conferir_quadros $(( ITERACOES + 1 ))
    montar_gif "$D/teste3.gif" "$ATRASO" "0-$ITERACOES"
    {
        cabecalho "Teste 3: multithreading"
        echo "Painéis do GIF e de final.png: ${paineis[*]}"
        echo
        tabela baseline
        echo
        echo "Quantas vezes mais rápido:"
        printf '%4s | %24s | %26s | %s\n' K "serial -> -P (1 thread)" "-P: 1 -> $THREADS threads" "total"
        for K in 1 "$K_MT"; do
            awk -v k="$K" -v s="$(mediana "K${K}_serial")" -v p1="$(mediana "K${K}_P_1thread")" \
                -v pn="$(mediana "K${K}_P_${THREADS}threads")" \
                'BEGIN { printf "%4s | %23.2fx | %25.2fx | %.2fx\n", k, s / p1, p1 / pn, s / pn }'
        done
        echo
        echo "Conferido: K=1 serial é idêntico à baseline, e o -P dá o mesmo resultado com 1 e $THREADS threads."
        for K in 1 "$K_MT"; do
            if cmp -s "$D/dados/K${K}_serial.txt" "$D/dados/K${K}_P_1thread.txt"; then o="idêntico ao"; else o="diferente do"; fi
            echo "K=$K: o resultado do -P é $o serial."
        done
    } | tee "$D/resumo.txt"
}

# -----------------------------------------------------------------------------
if (( $# == 0 )); then set -- 1 2iteracoes 2pontos 3; fi
for teste in "$@"; do
    case "$teste" in
        1) teste1 media; teste1 quadrados ;;
        2iteracoes) teste2iteracoes ;;
        2pontos) teste2pontos ;;
        3) teste3 ;;
        *) erro "teste desconhecido: $teste (use 1, 2iteracoes, 2pontos ou 3)." ;;
    esac
done
echo
echo "Pronto! Resultados em $RAIZ"
