"""Desenha a logo do Pack Windows. Gera a folha de opções, o PNG, o SVG e o .ico do programa."""
import math, os
from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
PRETO, BRANCO = "#121214", "#F4F4F1"


def arco(cx, cy, r, w, a0, a1, n=120):
    """Faixa de anel como polígono. Ângulos em graus, no sentido horário a partir das 3 horas."""
    def p(raio, a):
        return (cx + raio * math.cos(math.radians(a)), cy + raio * math.sin(math.radians(a)))
    passos = [a0 + (a1 - a0) * i / n for i in range(n + 1)]
    return [p(r + w / 2, a) for a in passos] + [p(r - w / 2, a) for a in reversed(passos)]


def seta(cx, cy, r, a, meia, comp):
    """Ponta de seta no ângulo a, apontando no sentido anti-horário."""
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    bx, by = cx + r * c, cy + r * s
    return [(bx + meia * c, by + meia * s), (bx + s * comp, by - c * comp), (bx - meia * c, by - meia * s)]


def ret(x, y, w, h, r=0):
    """Retângulo arredondado como polígono."""
    pts = []
    for cx, cy, a0 in ((x + w - r, y + r, -90), (x + w - r, y + h - r, 0), (x + r, y + h - r, 90), (x + r, y + r, 180)):
        pts += [(cx + r * math.cos(math.radians(a0 + i * 6)), cy + r * math.sin(math.radians(a0 + i * 6))) for i in range(16)]
    return pts


# Cada marca é uma lista de (polígono, cor) numa grade de 256. O fundo é o quadrado preto.
def volta():
    """Janela dentro de uma seta de volta: tudo o que o programa muda tem caminho de volta."""
    return [(arco(128, 128, 80, 22, 212, 505), BRANCO), (seta(128, 128, 80, 212, 27, 34), BRANCO),
            (ret(90, 96, 76, 64, 10), BRANCO), (ret(100, 118, 56, 32, 3), PRETO)]


def painel():
    """A própria tela do programa: barra solta, cartão grande e anel do ponto."""
    return [(ret(48, 48, 44, 160, 14), BRANCO), (ret(108, 48, 100, 72, 16), BRANCO),
            (arco(158, 172, 28, 16, -90, 180), BRANCO)]


def pacote():
    """Três camadas empilhadas, a de cima com a barra de título de uma janela."""
    return [(ret(56, 60, 144, 76, 14), BRANCO), (ret(68, 86, 120, 38, 5), PRETO),
            (ret(56, 150, 144, 20, 8), BRANCO), (ret(56, 184, 144, 20, 8), BRANCO)]


def render(marca, tam):
    k = 4
    lado = tam * k
    img = Image.new("RGBA", (lado, lado), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    e = lado / 256
    d.polygon([(x * e, y * e) for x, y in ret(0, 0, 256, 256, 52)], fill=PRETO)
    for pts, cor in marca():
        d.polygon([(x * e, y * e) for x, y in pts], fill=cor)
    return img.resize((tam, tam), Image.LANCZOS)


def svg(marca):
    formas = [(ret(0, 0, 256, 256, 52), PRETO)] + marca()
    corpo = "".join('<path fill="%s" d="M%sZ"/>' % (cor, "L".join("%.1f %.1f" % p for p in pts)) for pts, cor in formas)
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256">%s</svg>\n' % corpo


def folha(caminho):
    f = lambda n, t: ImageFont.truetype(os.path.join(os.environ["WINDIR"], "Fonts", n), t)
    tela = Image.new("RGB", (1200, 760), "#EEEDEA")
    d = ImageDraw.Draw(tela)
    for i, (marca, nome) in enumerate(((volta, "1  Volta"), (painel, "2  Painel"), (pacote, "3  Camadas"))):
        x = 40 + i * 390
        d.rounded_rectangle((x, 40, x + 360, 540), 20, fill="#FFFFFF")
        g = render(marca, 256)
        tela.paste(g, (x + 52, 76), g)
        d.text((x + 24, 356), nome, font=f("segoeuib.ttf", 20), fill="#141414")
        px = x + 24
        for t in (64, 32, 24, 16):
            m = render(marca, t)
            tela.paste(m, (px, 408 + (64 - t) // 2), m)
            px += t + 28
        m = render(marca, 40)
        tela.paste(m, (x + 24, 484), m)
        d.text((x + 76, 490), "Pack Windows", font=f("segoeuib.ttf", 20), fill="#141414")
    # A opção 1 na barra escura do programa.
    d.rounded_rectangle((40, 570, 1160, 720), 20, fill="#08090A")
    m = render(volta, 80)
    tela.paste(m, (72, 605), m)
    d.text((176, 619), "Pack Windows", font=f("segoeuib.ttf", 34), fill="#FFFFFF")
    tela.save(caminho)


if __name__ == "__main__":
    saida = os.path.join(AQUI, "logo")
    os.makedirs(saida, exist_ok=True)
    folha(os.path.join(saida, "opcoes.png"))
    render(volta, 1024).save(os.path.join(saida, "pack-windows.png"))
    with open(os.path.join(saida, "pack-windows.svg"), "w", encoding="utf-8") as a:
        a.write(svg(volta))
    tamanhos = [256, 128, 64, 48, 32, 24, 20, 16]
    grandes = [render(volta, t) for t in tamanhos]
    grandes[0].save(os.path.join(AQUI, "..", "..", "src", "app", "icone.ico"), sizes=[(t, t) for t in tamanhos],
                    append_images=grandes[1:])
