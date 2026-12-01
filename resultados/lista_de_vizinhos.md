# Tempos: listas de vizinhos

Comparação no café antes e depois de usar várias threads para montar as listas de vizinhos. "Antes" é o commit `9e57878`, e "depois", o `d47af6f`. As duas versões foram executadas de forma alternada. Todos os tempos estão em **segundos**.

| K | Modo | Versão | 1ª execução | 2ª execução | 3ª execução | Mediana |
|---:|---|---|---:|---:|---:|---:|
| 1 | Serial | Antes | 2,626 | 2,562 | 2,543 | **2,562** |
| 1 | Serial | Depois | 2,525 | 2,522 | 2,536 | **2,525** |
| 1 | `-P`, 1 thread | Antes | 2,411 | 2,383 | 2,368 | **2,383** |
| 1 | `-P`, 1 thread | Depois | 2,350 | 2,401 | 2,319 | **2,350** |
| 1 | `-P`, 8 threads | Antes | 1,230 | 1,249 | 1,231 | **1,231** |
| 1 | `-P`, 8 threads | Depois | 0,427 | 0,387 | 0,362 | **0,387** |
| 19 | Serial | Antes | 12,721 | 12,549 | 12,698 | **12,698** |
| 19 | Serial | Depois | 12,815 | 12,595 | 12,561 | **12,595** |
| 19 | `-P`, 1 thread | Antes | 3,051 | 2,975 | 2,957 | **2,975** |
| 19 | `-P`, 1 thread | Depois | 2,944 | 2,973 | 2,936 | **2,944** |
| 19 | `-P`, 8 threads | Antes | 1,113 | 1,147 | 1,104 | **1,113** |
| 19 | `-P`, 8 threads | Depois | 0,474 | 0,615 | 0,513 | **0,513** |
