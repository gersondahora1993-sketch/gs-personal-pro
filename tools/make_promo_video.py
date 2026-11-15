"""Vídeo publicitário GS Personal Pro — 1080x1920, 5 cenas x 3s."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import imageio.v2 as imageio
import numpy as np
import os

W, H = 1080, 1920
S = 1.2  # supersampling
BW, BH = int(W * S), int(H * S)
FPS = 24
SCENE_S = 3.0
FADE_S = 0.5

ARIAL_B = r"C:\Windows\Fonts\arialbd.ttf"
ARIAL = r"C:\Windows\Fonts\arial.ttf"
SEGOE_B = r"C:\Windows\Fonts\segoeuib.ttf"
SYM = r"C:\Windows\Fonts\seguisym.ttf"
LOGO = r"C:\Users\gerso\gs_personal_pro\assets\icon\app_icon.png"
OUT = r"C:\Users\gerso\Downloads\video-gs-personal-pro.mp4"

RED = (255, 26, 26)
GREEN = (34, 197, 94)
CHECK = (34, 197, 94)


def F(path, size):
    return ImageFont.truetype(path, int(size * S))


def background():
    base = Image.new("RGB", (BW, BH), (0, 0, 0))
    glow = Image.new("L", (BW, BH), 0)
    gd = ImageDraw.Draw(glow)
    gd.ellipse([-BW // 2, -BH // 3, BW + BW // 2, BH // 2], fill=95)
    red = Image.new("RGB", (BW, BH), (255, 20, 20))
    base = Image.composite(red, base, glow.filter(ImageFilter.GaussianBlur(int(120 * S))))
    d = ImageDraw.Draw(base, "RGBA")
    for x in range(-BH, BW + BH, int(110 * S)):
        d.line([(x, 0), (x + BH, BH)], fill=(255, 0, 0, 16), width=int(7 * S))
    return base


def text_center(d, cx, y, text, font, fill):
    l, t, r, b = d.textbbox((0, 0), text, font=font)
    d.text((cx - (r - l) / 2, y), text, font=font, fill=fill)


def logo_block(base):
    d = ImageDraw.Draw(base, "RGBA")
    ls = int(430 * S)
    lg = Image.open(LOGO).convert("RGBA").resize((ls, ls), Image.LANCZOS)
    # glow atrás da logo
    glow = Image.new("L", (BW, BH), 0)
    gd = ImageDraw.Draw(glow)
    gd.ellipse([BW // 2 - ls, 120 * S, BW // 2 + ls, 120 * S + 2 * ls], fill=110)
    base.paste(Image.new("RGB", (BW, BH), (255, 30, 30)), (0, 0),
               glow.filter(ImageFilter.GaussianBlur(int(60 * S))))
    d = ImageDraw.Draw(base, "RGBA")
    # cantos arredondados
    mask = Image.new("L", (ls, ls), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, ls, ls], radius=int(100 * S), fill=255)
    base.paste(lg, (BW // 2 - ls // 2, int(120 * S)), mask)
    return int(120 * S) + ls


def check_bullet(d, x, y, text, font, max_w):
    r = int(26 * S)
    cx, cy = x + r, y + int(34 * S)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=CHECK)
    d.line([(cx - int(11 * S), cy), (cx - int(2 * S), cy + int(9 * S))], fill=(0, 0, 0), width=int(7 * S), joint="curve")
    d.line([(cx - int(2 * S), cy + int(9 * S)), (cx + int(13 * S), cy - int(11 * S))], fill=(0, 0, 0), width=int(7 * S), joint="curve")
    d.text((x + int(72 * S), y), text, font=font, fill=(255, 255, 255))


def scene_base(kicker, title_lines, bullets, cta=None):
    img = background()
    d = ImageDraw.Draw(img)
    y = logo_block(img)
    d = ImageDraw.Draw(img)
    f_kick = F(SEGOE_B, 34)
    text_center(d, BW / 2, y + 30 * S, kicker, f_kick, (255, 170, 170))
    y += int(110 * S)
    f_title = F(ARIAL_B, 84)
    for line, color in title_lines:
        text_center(d, BW / 2, y, line, f_title, color)
        l, t, r, b = d.textbbox((0, 0), line, font=f_title)
        y += int((b - t) + 18 * S)
    y += int(40 * S)
    f_bul = F(ARIAL, 44)
    for b in bullets:
        check_bullet(d, int(90 * S), y, b, f_bul, BW - int(180 * S))
        l, t, r, bb = d.textbbox((0, 0), b, font=f_bul)
        y += int((bb - t) + 34 * S)
    if cta:
        # botão WhatsApp
        bw, bh = int(880 * S), int(170 * S)
        bx, by = (BW - bw) // 2, BH - bh - int(220 * S)
        d.rounded_rectangle([bx, by, bx + bw, by + bh], radius=bh // 2, fill=GREEN)
        f_small = F(ARIAL, 34)
        text_center(d, BW / 2, by + int(18 * S), "FALE NO WHATSAPP", f_small, (255, 255, 255))
        f_big = F(ARIAL_B, 62)
        text_center(d, BW / 2, by + int(62 * S), "+55 22 99787-0184", f_big, (255, 255, 255))
        f_foot = F(ARIAL, 30)
        text_center(d, BW / 2, by + bh + int(24 * S), "Android  •  iPhone (web)  •  Computador", f_foot, (150, 150, 150))
    return img


SCENES = [
    dict(kicker="SEU TREINO NO BOLSO", titles=[("GS ", (232, 232, 232)), ("PERSONAL PRO", RED)],
         bullets=["O app do personal trainer moderno"]),
    dict(kicker="MONTE TREINOS A–E", titles=[("TREINOS COM", (255, 255, 255)), ("VÍDEO REAL", RED)],
         bullets=["Biblioteca com 757 exercícios", "Demonstração dentro do app", "Check-in e check-out do aluno"]),
    dict(kicker="ACOMPANHE SEU ALUNO", titles=[("AVALIAÇÃO FÍSICA", (255, 255, 255)), ("COMPLETA", RED)],
         bullets=["Medidas, IMC e fotos de evolução", "Presença e aderência semanal", "Avisos direto no app"]),
    dict(kicker="GANHE MAIS", titles=[("CONTROLE", (255, 255, 255)), ("FINANCEIRO", RED)],
         bullets=["Mensalidades e inadimplência", "Relatório em PDF", "Link do personal p/ alunos"]),
    dict(kicker="COMECE HOJE", titles=[("BAIXE O APP", (255, 255, 255))],
         bullets=[], cta=True),
]


def render_scene(sc):
    titles = [(t, c) for t, c in sc["titles"]]
    if len(titles) == 2 and sc is SCENES[0]:
        # cena 1: título em uma linha "GS PERSONAL PRO"
        img = background()
        d = ImageDraw.Draw(img)
        y = logo_block(img)
        d = ImageDraw.Draw(img)
        f_kick = F(SEGOE_B, 34)
        text_center(d, BW / 2, y + 30 * S, sc["kicker"], f_kick, (255, 170, 170))
        f_title = F(ARIAL_B, 84)
        full = "GS PERSONAL PRO"
        # desenha "GS " branco + "PERSONAL PRO" vermelho na mesma linha
        w1 = d.textlength("GS ", font=f_title)
        w2 = d.textlength("PERSONAL PRO", font=f_title)
        x0 = BW / 2 - (w1 + w2) / 2
        yy = y + int(120 * S)
        d.text((x0, yy), "GS ", font=f_title, fill=(232, 232, 232))
        d.text((x0 + w1, yy), "PERSONAL PRO", font=f_title, fill=RED)
        yy += 84 * S + 18 * S
        f_bul = F(ARIAL, 44)
        check_bullet(d, int(90 * S), int(yy + 30 * S), sc["bullets"][0], f_bul, 0)
        return img
    return scene_base(sc["kicker"], titles, sc["bullets"], sc.get("cta", False))


def frames_of(img):
    n = int(SCENE_S * FPS)
    frames = []
    for i in range(n):
        z = 1.0 + 0.08 * (i / max(n - 1, 1))  # zoom 1.00 -> 1.08
        cw, ch = int(BW / z), int(BH / z)
        x = (BW - cw) // 2
        y = (BH - ch) // 2
        fr = img.crop((x, y, x + cw, y + ch)).resize((W, H), Image.LANCZOS)
        frames.append(fr)
    return frames


def add_progress(frames, idx, total):
    out = []
    for i, fr in enumerate(frames):
        d = ImageDraw.Draw(fr)
        p = (idx + i / len(frames)) / total
        bw = int(W * p)
        d.rectangle([0, H - 10, bw, H], fill=RED)
        out.append(fr)
    return out


def main():
    rendered = [render_scene(s) for s in SCENES]
    seqs = [frames_of(r) for r in rendered]
    nf = int(FADE_S * FPS)
    final = []
    total = len(seqs)
    for s, frs in enumerate(seqs):
        frs = add_progress(frs, s, total)
        if s > 0:
            prev = final[-nf:]
            head = frs[:nf]
            blended = []
            for k in range(nf):
                a = k / max(nf - 1, 1)
                bl = Image.blend(prev[k], head[k], a)
                blended.append(bl)
            final = final[:-nf] + blended + frs[nf:]
        else:
            final = frs
    print("frames:", len(final), flush=True)
    w = imageio.get_writer(OUT, fps=FPS, codec="libx264", quality=8, macro_block_size=8)
    for fr in final:
        w.append_data(np.asarray(fr))
    w.close()
    print("OK:", OUT, os.path.getsize(OUT) // 1024, "KB", flush=True)


if __name__ == "__main__":
    main()
