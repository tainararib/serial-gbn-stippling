# Resultados

Resultados dos testes com 10.000 pontos, 100 iterações, pontos iniciais aleatórios (`-I 0`), semente 2026 e normalização (`-n`). Os tempos são a **mediana de três execuções, em segundos**, e não incluem a geração das imagens. A baseline é o programa original do artigo.

## Conclusões

1. **Usar mais vizinhos não melhorou a imagem de forma visível.** Com o mesmo número de iterações e de pontos, K = 2, 7 e 19 ficaram parecidos com a baseline e demoraram mais. Por isso, a primeira hipótese do projeto não se confirmou. Com K = 7 e 19, também aparecem mais fileiras de pontos perto das bordas. Ainda não sabemos a causa.
2. **O modo `-P` com várias threads foi mais rápido e manteve a qualidade visual.** Por isso, a segunda hipótese se confirmou. Parte do ganho vem da nova forma de atualizar os pontos, e não só das threads. Por isso, a tabela do teste 3 separa os dois efeitos.
3. **A normalização (`-n`) é necessária quando K > 1.** Sem ela, K = 2 quase não muda. Já K = 7 e K = 19 agrupam os pontos, pioram a imagem e demoram mais.
4. **Trocar a semente não mudou as conclusões sobre K e sobre o modo `-P`** ([detalhes](sementes/)).

A qualidade foi avaliada visualmente, como no artigo-base.

## Teste 1: efeito de K

O valor entre parênteses é o tempo dividido pelo da baseline da mesma linha.

| Imagem | Fórmula | Baseline | K = 2 | K = 7 | K = 19 |
|---|---|---:|---:|---:|---:|
| Café | Média das distâncias | 2,25 | 2,67 (1,19×) | 4,57 (2,03×) | 12,56 (5,58×) |
| Café | Média dos quadrados (`-e`) | 2,24 | 2,66 (1,19×) | 4,42 (1,97×) | 12,12 (5,42×) |
| Lena | Média das distâncias | 2,73 | 3,14 (1,15×) | 4,87 (1,78×) | 12,92 (4,73×) |
| Lena | Média dos quadrados (`-e`) | 2,74 | 3,23 (1,18×) | 4,83 (1,76×) | 12,67 (4,63×) |

Imagens: `teste1_media.png` e `teste1_quadrados.png`.

## Teste 2: menos iterações e menos pontos

Em cada coluna, todas as configurações têm a mesma quantidade de iterações ou de pontos.

**Iterações** (10.000 pontos)

| Imagem | Configuração | 50 | 75 | 87 | 92 | 100 |
|---|---|---:|---:|---:|---:|---:|
| Café | Baseline | 1,32 | 1,81 | 2,00 | 2,09 | 2,23 |
| Café | K = 2 | 1,57 | 2,12 | 2,43 | 2,55 | 2,72 |
| Café | K = 7 | 2,41 | 3,43 | 3,89 | 4,17 | 4,50 |
| Café | K = 19 | 6,34 | 9,38 | 10,93 | 11,53 | 12,50 |
| Lena | Baseline | 1,52 | 2,17 | 2,44 | 2,52 | 2,75 |
| Lena | K = 2 | 1,76 | 2,47 | 2,80 | 2,99 | 3,17 |
| Lena | K = 7 | 2,60 | 3,79 | 4,36 | 4,56 | 4,89 |
| Lena | K = 19 | 6,44 | 9,67 | 11,28 | 11,92 | 12,97 |

**Pontos** (100 iterações)

| Imagem | Configuração | 5.000 | 7.500 | 8.750 | 9.200 | 10.000 |
|---|---|---:|---:|---:|---:|---:|
| Café | Baseline | 1,17 | 1,62 | 1,93 | 1,97 | 2,22 |
| Café | K = 2 | 1,36 | 2,01 | 2,28 | 2,43 | 2,63 |
| Café | K = 7 | 2,24 | 3,31 | 3,86 | 4,06 | 4,43 |
| Café | K = 19 | 6,08 | 9,24 | 10,96 | 11,36 | 12,38 |
| Lena | Baseline | 1,46 | 2,10 | 2,38 | 2,50 | 2,71 |
| Lena | K = 2 | 1,67 | 2,40 | 2,73 | 2,88 | 3,14 |
| Lena | K = 7 | 2,54 | 3,70 | 4,31 | 4,58 | 4,84 |
| Lena | K = 19 | 6,41 | 9,57 | 11,20 | 11,96 | 12,83 |

Imagens: `teste2_iteracoes.png` e `teste2_pontos.png`.

## Teste 3: várias threads

- **Ganho do esquema:** do modo serial para o `-P` com 1 thread.
- **Ganho das threads:** do `-P` com 1 thread para o `-P` com 8.
- **Ganho total:** do modo serial para o `-P` com 8 threads.

| Imagem | K | Serial | `-P`, 1 thread | `-P`, 8 threads | Ganho do esquema | Ganho das threads | Ganho total |
|---|---:|---:|---:|---:|---:|---:|---:|
| Café | 1 | 2,50 | 2,32 | 0,40 | 1,08× | 5,79× | 6,25× |
| Café | 19 | 12,50 | 2,95 | 0,57 | 4,23× | 5,16× | 21,84× |
| Lena | 1 | 2,98 | 2,79 | 0,41 | 1,07× | 6,85× | 7,32× |
| Lena | 19 | 12,87 | 3,41 | 0,53 | 3,78× | 6,42× | 24,24× |

Todos os tempos e ganhos desta tabela são da nossa versão. Os ganhos com 8 threads são aproximados, porque as execuções são curtas e os tempos variam mais entre as repetições. Nos pontos finais, K = 1 serial é idêntico à baseline, e o `-P` é idêntico com 1 e 8 threads. Imagem: `teste3_threads.png`.

## Com e sem a normalização

| Imagem | K | Com `-n` | Sem `-n` | Tempo sem `-n` / com `-n` |
|---|---:|---:|---:|---:|
| Café | 2 | 2,65 | 2,73 | 1,03× |
| Café | 7 | 4,50 | 5,91 | 1,31× |
| Café | 19 | 12,52 | 24,21 | 1,93× |
| Lena | 2 | 3,13 | 3,24 | 1,04× |
| Lena | 7 | 4,87 | 6,54 | 1,34× |
| Lena | 19 | 12,96 | 25,28 | 1,95× |

As imagens e os tempos de cada execução estão em [`sem_normalizacao/`](sem_normalizacao/).

## Listas de vizinhos

Antes, montar as listas de vizinhos limitava o ganho das threads. Agora, essa etapa também usa várias threads no modo `-P`. A tabela compara as duas versões no café. Os tempos foram medidos separadamente, alternando as versões.

| K | Modo | Antes | Depois | Ganho |
|---:|---|---:|---:|---:|
| 1 | Serial | 2,56 | 2,53 | 1,01× |
| 1 | `-P`, 1 thread | 2,38 | 2,35 | 1,01× |
| 1 | `-P`, 8 threads | 1,23 | 0,39 | 3,18× |
| 19 | Serial | 12,70 | 12,60 | 1,01× |
| 19 | `-P`, 1 thread | 2,97 | 2,94 | 1,01× |
| 19 | `-P`, 8 threads | 1,11 | 0,51 | 2,17× |

Tempos de cada execução: [`lista_de_vizinhos.md`](lista_de_vizinhos.md). "Antes" é o commit `9e57878`, e "depois", o `d47af6f`.

## Arquivos

As pastas `cafe/` e `lena/` têm os mesmos arquivos:

| Arquivo | Conteúdo |
|---|---|
| `teste1_media.png`, `teste1_quadrados.png` | Imagens finais do teste 1, com cada fórmula |
| `teste2_iteracoes.png`, `teste2_pontos.png` | Imagens do teste 2. Compare as imagens da mesma linha para ver o efeito de K |
| `teste3_threads.png` | Imagens finais do teste 3 nos modos serial e `-P` |
| `tempos.md` | Tempo de cada execução dos três testes |

No café, os testes 1 e 2 foram feitos antes da mudança nas listas de vizinhos, e o teste 3, depois. Essa mudança não afeta os testes 1 e 2, porque eles não usam o modo `-P`.

As condições dos testes, como o computador e o compilador, estão no [README principal](../README.md#como-repetir-os-experimentos). As instruções para repetir os testes estão em [`testes/`](../testes/).
