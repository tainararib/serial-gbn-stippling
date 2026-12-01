# Algoritmo proposto

Nossa versão, feita a partir do código de Abdalla G. M. Ahmed (CC BY 4.0), que está em [`algoritmo_baseline/`](../algoritmo_baseline/). Todas as mudanças estão em `agbn-serial.cpp`. Os arquivos `common.h` e `2048.h` são auxiliares.

Para ver as diferenças entre as duas versões:

    git diff --no-index algoritmo_baseline/agbn-serial.cpp algoritmo_proposto/agbn-serial.cpp

O `make` cria o programa `build/proposto`.

## O que mudou

1. **K vizinhos:** a área de cada ponto é estimada com os K vizinhos mais próximos, e não só com o mais próximo. Há duas fórmulas: a média das distâncias ao quadrado (padrão) e a média dos quadrados das distâncias (`-e`).
2. **Normalização:** usar mais vizinhos aumenta os kernels. A opção `-n` divide todos por um mesmo fator, recalculado a cada iteração: a mediana da razão entre a área com K vizinhos e a área com 1.
3. **Várias threads:** habilitamos o modo de atualização simultânea (`-P`) e usamos OpenMP para calcular as novas posições, os vizinhos e as listas de vizinhos em paralelo.
4. **Testes:** acrescentamos a semente (`-s`), a gravação exata dos quadros (`-R`) e a medição do tempo real, que não soma o tempo de todas as threads.

## Opções novas

| Opção | O que faz |
|---|---|
| `-K <k>` | Número de vizinhos. **O padrão é 2.** Use `-K 1` para a regra do artigo |
| `-e` | Usa a média dos quadrados das distâncias |
| `-n` | Ativa a normalização (não muda nada com K = 1) |
| `-P` | Atualiza todos os pontos ao mesmo tempo, em paralelo |
| `-J <threads>` | Número de threads do modo `-P` (padrão: todas) |
| `-s <semente>` | Semente dos sorteios: pontos iniciais (`-I 0` e `-I 1`) e ordem aleatória (`-O`). Sem ela, cada execução é diferente |
| `-R <n>` | Grava o estado exato a cada `n` iterações |

As outras opções vêm do programa original. Para ver a lista completa, execute o programa sem argumentos.

## O que esperar dos resultados

- **Modo serial com K = 1:** nos testes, deu o mesmo resultado do programa original, byte a byte.
- **Modo `-P`:** nos testes, deu o mesmo resultado com qualquer número de threads. Esse resultado **é diferente do modo serial**, porque os pontos são atualizados de outra forma.

O script [`testes/verificar.sh`](../testes/) confere essas igualdades, com 1 e várias threads no modo `-P`.
