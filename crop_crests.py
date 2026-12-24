import os
from PIL import Image

folder = "assets/Football"

for filename in os.listdir(folder):
    if filename.lower().endswith(".png"):
        path = os.path.join(folder, filename)
        img = Image.open(path).convert("RGBA")
        w, h = img.size
        pixels = img.load()

        min_x, min_y = w, h
        max_x, max_y = 0, 0
        found = False

        # Ищем границы объекта, игнорируя белый фон и еле заметные светлые тени (> 235)
        for y in range(h):
            for x in range(w):
                r, g, b, a = pixels[x, y]
                if a > 20 and (r < 235 or g < 235 or b < 235):
                    if x < min_x: min_x = x
                    if y < min_y: min_y = y
                    if x > max_x: max_x = x
                    if y > max_y: max_y = y
                    found = True

        if found and max_x > min_x and max_y > min_y:
            cropped = img.crop((min_x, min_y, max_x + 1, max_y + 1))
            # Растягиваем (или сжимаем) сам объект до 252x252 без лишних полей
            scale = min(252 / cropped.width, 252 / cropped.height)
            new_w = max(1, int(cropped.width * scale))
            new_h = max(1, int(cropped.height * scale))
            resized = cropped.resize((new_w, new_h), Image.Resampling.LANCZOS)

            canvas = Image.new("RGBA", (256, 256), (255, 255, 255, 255))
            x = (256 - new_w) // 2
            y = (256 - new_h) // 2
            canvas.paste(resized, (x, y), resized)
            canvas.save(path, "PNG")
            print(f"Обрезан и увеличен: {filename} ({cropped.width}x{cropped.height} -> {new_w}x{new_h})")
