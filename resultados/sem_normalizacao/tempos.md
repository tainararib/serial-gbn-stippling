# Tempos com e sem a normalização

Usamos a média das distâncias, a semente 2026, 10.000 pontos e 100 iterações. As configurações foram executadas de forma alternada, com três repetições. Todos os tempos estão em **segundos**. "Tempo / com `-n`" compara as duas versões com o mesmo K. As imagens finais estão em `cafe.png` e `lena.png`.

## Café

| Configuração | Normalização | 1ª execução | 2ª execução | 3ª execução | Mediana | Tempo / com `-n` |
|---|---|---:|---:|---:|---:|---:|
| Baseline | – | 2,298 | 2,295 | 2,250 | **2,295** | – |
| K = 2 | Com `-n` | 2,735 | 2,650 | 2,631 | **2,650** | – |
| K = 2 | Sem `-n` | 2,808 | 2,734 | 2,700 | **2,734** | 1,03× |
| K = 7 | Com `-n` | 4,524 | 4,500 | 4,470 | **4,500** | – |
| K = 7 | Sem `-n` | 6,041 | 5,837 | 5,909 | **5,909** | 1,31× |
| K = 19 | Com `-n` | 12,621 | 12,518 | 12,470 | **12,518** | – |
| K = 19 | Sem `-n` | 24,589 | 23,979 | 24,211 | **24,211** | 1,93× |

## Lena

| Configuração | Normalização | 1ª execução | 2ª execução | 3ª execução | Mediana | Tempo / com `-n` |
|---|---|---:|---:|---:|---:|---:|
| Baseline | – | 2,803 | 2,701 | 2,717 | **2,717** | – |
| K = 2 | Com `-n` | 3,263 | 3,112 | 3,126 | **3,126** | – |
| K = 2 | Sem `-n` | 3,250 | 3,207 | 3,239 | **3,239** | 1,04× |
| K = 7 | Com `-n` | 4,905 | 4,830 | 4,874 | **4,874** | – |
| K = 7 | Sem `-n` | 6,584 | 6,522 | 6,536 | **6,536** | 1,34× |
| K = 19 | Com `-n` | 12,961 | 12,991 | 12,902 | **12,961** | – |
| K = 19 | Sem `-n` | 25,466 | 25,228 | 25,285 | **25,285** | 1,95× |
