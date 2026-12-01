# Testes

Os três scripts compilam os programas se for preciso. Execute-os a partir da raiz do repositório. No Windows, use o Git Bash. Os resultados vão para a pasta `saida/`, que não é enviada ao GitHub.

| Script | O que faz | Tempo no nosso computador |
|---|---|---|
| `exemplo_rapido.sh` | Gera quatro imagens e mostra os tempos | Cerca de 10 segundos |
| `verificar.sh` | Confere se os resultados que devem ser iguais são idênticos | Cerca de 30 segundos |
| `todos_os_testes.sh` | Roda os testes do artigo e cria tabelas, imagens e GIFs | Vários minutos por imagem |

    bash testes/exemplo_rapido.sh             # café
    bash testes/exemplo_rapido.sh lena        # Lena
    bash testes/verificar.sh

## Como repetir os testes do artigo

Os testes usam 10.000 pontos, 100 iterações, K = 2, 7 e 19, a normalização (`-n`), pontos iniciais aleatórios (`-I 0`), a semente 2026 e três repetições. Esses são os valores padrão do script. O teste 3 usa todas as threads do computador. No nosso, são 8. Para usar a mesma quantidade em outro computador, acrescente `THREADS=8`.

    bash testes/todos_os_testes.sh                                   # café
    IMG=imagens/pgm/lena.pgm bash testes/todos_os_testes.sh          # Lena

Para rodar só uma parte, informe o teste:

| Teste | O que compara |
|---|---|
| `1` | Programa original e K = 2, 7 e 19, com as duas fórmulas |
| `2iteracoes` | Os mesmos valores de K, com menos iterações |
| `2pontos` | Os mesmos valores de K, com menos pontos |
| `3` | K = 1 e K = 19 no modo serial e no modo `-P`, com 1 e várias threads |

    bash testes/todos_os_testes.sh 1 3

**Rodar um teste de novo apaga o resultado anterior dele.** Para guardar os dois, escolha outra pasta com `SAIDA`:

    # Outra semente (também usamos 1, 42, 123 e 777)
    SEMENTE=42 SAIDA=saida/semente_42 bash testes/todos_os_testes.sh

    # K = 2, 7 e 19 sem a normalização
    NORMALIZAR=0 SAIDA=saida/sem_normalizacao bash testes/todos_os_testes.sh 1

Para o artigo, medimos os tempos das cinco sementes em outra etapa, alternando as sementes e as imagens. Na comparação com e sem a normalização, também alternamos as duas versões. Os comandos acima repetem as configurações, mas não essa ordem. Por isso, os tempos podem variar um pouco. Os pontos finais devem ser iguais em um ambiente como o nosso.

Outras opções, como a quantidade de pontos e as cores dos GIFs, estão no começo do `todos_os_testes.sh`.

## Arquivos gerados

Cada teste cria uma pasta `saida/<imagem>/<teste>/` com o resumo dos tempos, o tempo de cada execução, as imagens, os GIFs e os pontos finais. O script para se as repetições derem resultados diferentes ou se algum quadro do GIF for diferente do original.
