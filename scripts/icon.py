#!/usr/bin/env python3
"""Gera o ícone do app (35x35, tamanho pedido pelo FR55): seta de navegação branca num disco preto.
Desenha em 16x e reduz, para a borda sair suave. Uso: scripts/icon.py"""
from PIL import Image, ImageDraw

SIZE = 35
SCALE = 16
BLACK = (0, 0, 0, 255)
WHITE = (255, 255, 255, 255)
# Seta no quadro de 35 px: ponta, canto direito, entalhe, canto esquerdo.
ARROW = [(17.5, 6.0), (26.0, 28.0), (17.5, 22.5), (9.0, 28.0)]
OUTPUT = "watch/resources/drawables/launcher_icon.png"


def main():
    big = SIZE * SCALE
    image = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.ellipse([0, 0, big - 1, big - 1], fill=BLACK)
    draw.polygon([(x * SCALE, y * SCALE) for x, y in ARROW], fill=WHITE)
    image.resize((SIZE, SIZE), Image.LANCZOS).save(OUTPUT)


main()
