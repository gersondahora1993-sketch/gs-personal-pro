from PIL import Image
import os

src = r"C:\Users\gerso\gs_personal_pro\assets\icon\app_icon.png"
out_dir = r"C:\Users\gerso\gs_personal_pro\web\icons"
bg_color = (14, 165, 233)  # #0EA5E9

logo = Image.open(src).convert("RGBA")

def resize_square(img, size):
    return img.resize((size, size), Image.LANCZOS)

# Regular icons
resize_square(logo, 192).save(os.path.join(out_dir, "Icon-192.png"))
resize_square(logo, 512).save(os.path.join(out_dir, "Icon-512.png"))

# Maskable icons: logo at ~72% centered on background color
def maskable(size):
    canvas = Image.new("RGBA", (size, size), bg_color + (255,))
    inner = int(size * 0.72)
    scaled = resize_square(logo, inner)
    offset = (size - inner) // 2
    canvas.paste(scaled, (offset, offset), scaled)
    return canvas

maskable(192).save(os.path.join(out_dir, "Icon-maskable-192.png"))
maskable(512).save(os.path.join(out_dir, "Icon-maskable-512.png"))

# Favicon (64)
resize_square(logo, 64).save(r"C:\Users\gerso\gs_personal_pro\web\favicon.png")
# Apple touch icon (180)
resize_square(logo, 180).save(os.path.join(out_dir, "apple-touch-icon.png"))

print("Ícones gerados OK")
