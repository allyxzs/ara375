#!/usr/bin/env python3
"""Gera assets/demo.gif e assets/print.png (820x460) a partir da
saída REAL de `./bin/ara375 demo`, desenhada como bilhete pautado
preso com percevejos num quadro de cortiça de república estudantil.
Só PIL + fontes DejaVu do sistema.
"""
import os
import random
import subprocess

from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LARGURA, ALTURA = 820, 460
CORTICA = (185, 138, 90)
CORTICA_ESCURA = (168, 122, 78)
CORTICA_CLARA = (199, 154, 104)
PAPEL = (253, 246, 224)
PAUTA = (216, 205, 180)
TINTA = (51, 48, 42)
AZUL = (36, 86, 166)
VERMELHO = (176, 58, 46)
CINZA = (90, 80, 64)

FONTE_MONO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
FONTE_SERIF = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"
FONTE_SERIF_IT = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Italic.ttf"


def quadro():
    """Quadro de cortiça com grão determinístico (semente 375)."""
    img = Image.new("RGB", (LARGURA, ALTURA), CORTICA)
    d = ImageDraw.Draw(img)
    rng = random.Random(375)
    for _ in range(900):
        x = rng.randrange(LARGURA)
        y = rng.randrange(ALTURA)
        r = rng.choice([1, 1, 2])
        cor = rng.choice([CORTICA_ESCURA, CORTICA_CLARA])
        d.ellipse([x - r, y - r, x + r, y + r], fill=cor)
    return img


def percevejo(d, x, y, cor, borda, brilho):
    d.ellipse([x - 10, y - 10, x + 10, y + 10], fill=cor, outline=borda,
              width=2)
    d.ellipse([x - 5, y - 6, x, y - 1], fill=brilho)


def bilhete(img, caixa, cor=PAPEL):
    """Bilhete de papel com pauta e sombra, dentro da caixa dada."""
    d = ImageDraw.Draw(img)
    x0, y0, x1, y1 = caixa
    d.rectangle([x0 + 4, y0 + 5, x1 + 4, y1 + 5], fill=(120, 88, 55))
    d.rectangle([x0, y0, x1, y1], fill=cor, outline=PAUTA)
    for y in range(y0 + 30, y1 - 6, 24):
        d.line([(x0 + 10, y), (x1 - 10, y)], fill=PAUTA, width=1)
    return d


def cabecalho(d):
    fonte = ImageFont.truetype(FONTE_SERIF, 22)
    d.text((84, 34), "ARA 375 — quadro de avisos da república",
           font=fonte, fill=TINTA)
    fonte2 = ImageFont.truetype(FONTE_MONO, 13)
    d.text((84, 64), "$ ./bin/ara375 demo", font=fonte2, fill=CINZA)


def desenha_linhas(img, linhas, y0=92, passo=15, tamanho=13):
    d = ImageDraw.Draw(img)
    fonte = ImageFont.truetype(FONTE_MONO, tamanho)
    for i, linha in enumerate(linhas):
        cor = AZUL if linha.startswith("[") else TINTA
        d.text((84, y0 + i * passo), linha, font=fonte, fill=cor)


def cena(linhas, recado=False, y0=92, passo=15, tamanho=13):
    img = quadro()
    d = bilhete(img, (44, 26, 776, 434))
    cabecalho(d)
    desenha_linhas(img, linhas, y0=y0, passo=passo, tamanho=tamanho)
    d = ImageDraw.Draw(img)
    percevejo(d, 410, 26, (192, 57, 43), (146, 43, 33), (230, 176, 170))
    percevejo(d, 64, 40, (36, 113, 163), (26, 82, 118), (174, 214, 241))
    percevejo(d, 756, 40, (34, 153, 84), (25, 111, 61), (171, 235, 198))
    if recado:
        # bilhetinho rosa preso no canto, com o veredito
        d.rectangle([588, 362, 768, 428], fill=(253, 227, 224),
                    outline=(232, 180, 174))
        fonte = ImageFont.truetype(FONTE_MONO, 13)
        d.text((602, 376), "pares bloqueantes: 0",
               font=fonte, fill=TINTA)
        fonte_it = ImageFont.truetype(FONTE_SERIF_IT, 16)
        d.text((602, 398), "estável!", font=fonte_it, fill=VERMELHO)
        percevejo(d, 680, 362, (192, 57, 43), (146, 43, 33),
                  (230, 176, 170))
    return img


def main():
    demo = subprocess.run([os.path.join(RAIZ, "bin", "ara375"), "demo"],
                          capture_output=True, text=True,
                          encoding="utf-8", check=True).stdout
    linhas = demo.rstrip("\n").split("\n")

    # print.png: a demo inteira no bilhete, com o recado no canto
    img = cena([l for l in linhas if l.strip()], recado=True,
               y0=88, passo=10.5, tamanho=12)
    img.save(os.path.join(RAIZ, "assets", "print.png"))

    # demo.gif: as linhas vão sendo escritas no bilhete (janela
    # rolante) e o recado entra no fim; ~15 s no total.
    visiveis = 22
    quadros = []
    reveladas = list(range(2, len(linhas) + 1, 2))
    if reveladas[-1] != len(linhas):
        reveladas.append(len(linhas))
    for n in reveladas:
        janela = linhas[max(0, n - visiveis):n]
        quadros.append(cena(janela))
    for _ in range(4):
        quadros.append(cena(linhas[-visiveis:], recado=True))
    duracao = round(15000 / len(quadros))
    quadros[0].save(os.path.join(RAIZ, "assets", "demo.gif"),
                    save_all=True, append_images=quadros[1:],
                    duration=duracao, loop=0)
    print("demo.gif: %d quadros de %d ms (%.1f s); print.png ok"
          % (len(quadros), duracao, len(quadros) * duracao / 1000))


if __name__ == "__main__":
    main()
