# Serial GBN Stippling: k vizinhos e multithreading

Projeto de Pesquisa da disciplina de Computação Gráfica (IFNMG - Campus Montes Claros, 2026/2).

**Título:** Estimativa de área por k vizinhos e multithreading no Serial Gaussian-Blue-Noise Stippling: um estudo experimental

**Equipe:** Gabriel Vinícius Borges Ferreira e Tainara Ribeiro Santos  
**Professor:** Wagner Ferreira de Barros

**Artigo-base:** A. G. M. Ahmed. *Serial Gaussian-Blue-Noise Stippling*. Computer Graphics and Visual Computing (CGVC), 2024. DOI: [10.2312/cgvc.20241226](https://doi.org/10.2312/cgvc.20241226)

## Sobre o projeto

O *stippling* representa uma imagem usando apenas pontos. No artigo-base, o tamanho da área de cada ponto depende da distância até o vizinho mais próximo, e o programa usa um único núcleo do processador. Nosso projeto investiga duas perguntas:

1. **Usar mais vizinhos (K > 1) permite obter uma imagem parecida com menos iterações ou menos pontos?** Nos nossos testes, não. As imagens ficaram parecidas, sem melhora visível, e o programa demorou mais.
2. **Usar várias threads reduz o tempo sem piorar a imagem?** Sim. Parte do ganho vem da nova forma de atualizar os pontos, e não só das threads. Por isso, medimos os dois efeitos separadamente.

As tabelas e imagens estão em [`resultados/`](resultados/).

## Pastas

| Pasta | O que tem |
|---|---|
| [`algoritmo_baseline/`](algoritmo_baseline/) | Código original do artigo, sem modificações |
| [`algoritmo_proposto/`](algoritmo_proposto/) | Nossa versão, com a lista de mudanças e as novas opções |
| [`imagens/`](imagens/) | Imagens usadas nos testes |
| [`testes/`](testes/) | Scripts para testar e repetir os experimentos |
| [`resultados/`](resultados/) | Conclusões, tempos e imagens finais |

Ao compilar, os programas vão para `build/`. Os novos resultados vão para `saida/`. O Git ignora essas duas pastas.

## Instalação

**Ubuntu:**

    sudo apt install build-essential libcairo2-dev imagemagick
    make

**Windows:**

1. Instale o [Git](https://git-scm.com) e o [MSYS2](https://www.msys2.org), de preferência em `C:\msys64`, a pasta padrão.
2. No terminal **MSYS2 UCRT64**, instale os pacotes:

       pacman -S mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-make mingw-w64-ucrt-x86_64-cairo mingw-w64-ucrt-x86_64-imagemagick

3. No **Git Bash**, dentro da pasta do projeto, compile os programas:

       export PATH="/c/msys64/ucrt64/bin:$PATH"
       mingw32-make

O ImageMagick só é necessário para montar as imagens e os GIFs de `todos_os_testes.sh` e para converter outras imagens.

## Teste rápido

No Ubuntu, use o terminal. No Windows, use o Git Bash. A partir da raiz do projeto, rode:

    bash testes/exemplo_rapido.sh

O script usa a imagem do café para gerar quatro pontilhados com os mesmos pontos iniciais. Ele também mostra quanto tempo cada um levou. As imagens ficam em `saida/exemplo/cafe/`. Para usar a Lena, rode `bash testes/exemplo_rapido.sh lena`.

Para conferir se os resultados que devem ser iguais são mesmo idênticos, rode:

    bash testes/verificar.sh

## Como usar os programas

    ./build/baseline [opções] <imagem.pgm> <pontos> <iterações> [saida.png] [saida.txt]
    ./build/proposto [opções] <imagem.pgm> <pontos> <iterações> [saida.png] [saida.txt]

Por exemplo, para usar 7 vizinhos, a normalização e a semente 2026:

    mkdir -p saida
    ./build/proposto -K 7 -n -s 2026 -I 0 -o -F 0 imagens/pgm/cafe.pgm 10000 100 saida/cafe_k7.png

O `-I 0` sorteia as posições iniciais, o `-o` deixa o fundo da imagem opaco, e o `-F 0` evita gravar os quadros da animação. As novas opções estão explicadas em [`algoritmo_proposto/`](algoritmo_proposto/). Para ver todas, execute um dos programas sem argumentos.

## Como repetir os experimentos

Os comandos para repetir todos os testes estão em [`testes/`](testes/). Estas são as condições que usamos:

| Item | Valor |
|---|---|
| Imagens | Café (341 × 512) e Lena (512 × 512) |
| Testes completos | 10.000 pontos e 100 iterações |
| Testes com redução | 50, 75, 87 e 92 iterações; 5.000, 7.500, 8.750 e 9.200 pontos |
| Valores de K | 1 (programa original), 2, 7 e 19. No teste com threads, 1 e 19 |
| Pontos iniciais | Aleatórios (`-I 0`), iguais para todas as configurações de uma mesma imagem e semente. Nos testes com menos pontos, usamos os primeiros do mesmo arquivo |
| Sementes | 2026 nos testes principais; também 1, 42, 123 e 777 |
| Normalização | Ativada (`-n`) nos testes com K > 1, exceto na comparação com e sem ela |
| Tempos | Mediana de três execuções, uma por vez, sem contar a geração das imagens |
| Computador | AMD Ryzen 7 9800X3D (8 núcleos; 8 threads disponíveis) e cerca de 32 GB de memória |
| Sistema e compilador | Windows 11 e g++ 16.2.0 (MSYS2 UCRT64), com `-O3`. Nossa versão também usa `-fopenmp` |

**Os resultados podem mudar em outro ambiente.** Nas mesmas condições, os testes geraram sempre os mesmos pontos finais. Outro compilador ou sistema pode mudar as últimas casas decimais dos cálculos e, aos poucos, a posição dos pontos. O modo `-P` deu o mesmo resultado com 1 e 8 threads, mas **esse resultado é diferente do modo serial**.

## Uso de ferramentas de IA

Usamos o **Claude (Anthropic)**. A equipe é responsável por entender, testar e validar tudo o que foi incluído no projeto. O Claude ajudou nestas tarefas:

- **Estudo e planejamento:** compreensão do artigo-base e sugestões de experimentos e métricas.
- **Código:** revisão da estimativa com K vizinhos e do uso de OpenMP, incluindo testes de corretude e memória. Também ajudou a escrever a normalização (`-n`), a semente (`-s`), a gravação exata dos quadros (`-R`) e a sugestão e adição de um novo ponto de multithreading.
- **Testes:** criação e execução dos scripts, medição dos tempos e verificação dos resultados.
- **Resultados:** criação das tabelas e imagens e apoio à análise. Quatro agentes de IA também compararam visualmente as imagens das sementes 1, 42, 123 e 777. Eles não receberam nossas conclusões, mas viam os nomes das configurações. Essa comparação não substitui a avaliação da equipe.
- **Textos:** apoio à escrita e revisão do artigo em LaTeX, deste repositório, dos slides, dos roteiros de apresentação e dos documentos de cadastro do projeto.

## Licenças

- **Código original:** feito por Abdalla G. M. Ahmed e disponível em `algoritmo_baseline/` sob a licença [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Nossa versão, em `algoritmo_proposto/`, foi feita a partir dele. As mudanças estão descritas no README dessa pasta.
- **Foto do café:** feita por Katana e disponível no [Pexels](https://www.pexels.com/pt-br/foto/bebida-drink-cha-pires-7383157/). A [licença do Pexels](https://www.pexels.com/pt-br/license/) permite usar e modificar a foto gratuitamente.
- **Lena:** imagem tradicional em testes de processamento de imagens. [A PREENCHER: origem do arquivo e condições de uso]
