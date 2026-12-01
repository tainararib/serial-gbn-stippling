# Imagens

| Imagem | Arquivo | Versão usada pelos programas | Tamanho |
|---|---|---|---|
| Café | `cafe.jpg` | `pgm/cafe.pgm` | 341 × 512 |
| Lena | `lena.png` | `pgm/lena.pgm` | 512 × 512 |

Os programas leem imagens em tons de cinza, no formato PGM em texto (P2). **Para repetir nossos testes, use os arquivos da pasta `pgm/`.** Converter a mesma imagem de novo pode mudar alguns pixels e, com isso, os resultados.

A foto do café foi feita por Katana e está no [Pexels](https://www.pexels.com/pt-br/foto/bebida-drink-cha-pires-7383157/). A [licença do Pexels](https://www.pexels.com/pt-br/license/) permite usar e modificar a foto gratuitamente.

## Como usar outra imagem

Com o ImageMagick 7, converta a imagem a partir da raiz do repositório:

    magick minha_imagem.jpg -colorspace Gray -resize 512x512 -depth 8 -compress none imagens/pgm/minha_imagem.pgm

No ImageMagick 6, troque `magick` por `convert`. Depois, rode:

    bash testes/exemplo_rapido.sh minha_imagem
