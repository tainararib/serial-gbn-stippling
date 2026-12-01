# Outras sementes

Repetimos os testes 1 a 3 com as sementes 1, 42, 123 e 777 para ver se os pontos iniciais mudam as conclusões. **As conclusões foram as mesmas:**

- Os pontos iniciais e finais mudam, mas a relação entre os valores de K é a mesma. Nenhum deles foi visivelmente melhor que a baseline.
- O efeito de K = 7 e K = 19 nas bordas aparece em todas as sementes. Ele é mais fácil de ver no café.
- Os modos serial e `-P` têm qualidade visual parecida.

Em cada semente, K = 1 serial foi idêntico à baseline, e o `-P` foi idêntico com 1 e 8 threads.

Depois, medimos as principais configurações com as cinco sementes, uma execução por vez e com três repetições. Em todas as sementes e nas duas imagens, o tempo aumentou com K.

| Arquivo | Conteúdo |
|---|---|
| `cafe.png`, `lena.png` | Imagens finais das cinco sementes com diferentes valores de K |
| [`tempos.md`](tempos.md) | Comparações e tempos das cinco sementes |

Quatro agentes de IA (Claude) ajudaram na comparação visual, um para cada semente nova. Eles não receberam nossas conclusões, mas podiam ver os nomes das configurações. Depois, comparamos as cinco sementes lado a lado. Os agentes não substituem a avaliação da equipe.
