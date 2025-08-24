from PIL import Image
import numpy as np

# Load and clean image
img = Image.open("map.png").convert("RGB")
pixels = np.array(img)

def is_pixel_white(rgb):
    return all(v >= 80 for v in rgb)

def is_pixel_blue(rgb):
    r, g, b = rgb
    is_blue_pixel = b > 100 and r < 50 and g < 50
    if is_blue_pixel:
        print(f"Blue pixel found: {rgb}")
    return is_blue_pixel

def find_tile_size_from_blue_borders(pixels, row_index=226):
    row = pixels[row_index]
    width = pixels.shape[1]

    blue_positions = [i for i in range(width) if is_pixel_blue(row[i])]

    if len(blue_positions) < 2:
        raise ValueError("Not enough blue pixels found in the row.")

    # Distances between consecutive blue pixels
    distances = [b - a for a, b in zip(blue_positions, blue_positions[1:])]

    # Filter out tiny distances
    filtered_distances = [d for d in distances if d > 3]

    if not filtered_distances:
        raise ValueError("No valid distances found after filtering.")

    tile_size = min(filtered_distances)
    print(f"Detected tile size candidates (filtered): {filtered_distances}")
    print(f"Chosen tile size: {tile_size}")
    return tile_size

def find_tile_size_from_multiple_rows(pixels, row_range=None):
    if row_range is None:
        row_range = range(pixels.shape[0] // 3, pixels.shape[0] // 2 + 1)  # middle vertical band

    tile_sizes = []
    for row_idx in row_range:
        try:
            size = find_tile_size_from_blue_borders(pixels, row_index=row_idx)
            tile_sizes.append(size)
        except Exception:
            continue

    if not tile_sizes:
        raise ValueError("No tile sizes detected in the specified rows.")

    from statistics import median
    median_tile_size = median(tile_sizes)
    print(f"Detected tile sizes from multiple rows: {tile_sizes}")
    print(f"Median tile size chosen: {median_tile_size}")
    return median_tile_size

def remove_white_rows(pixels):
    height, width, _ = pixels.shape
    keep_rows = np.zeros(height, dtype=bool)

    for x in range(width):
        y = 0
        while y < height:
            while y < height and is_pixel_white(pixels[y, x]):
                y += 1
            if y >= height:
                break
            start = y
            while y < height and not is_pixel_white(pixels[y, x]):
                y += 1
            end = y
            keep_rows[start:end] = True

    return pixels[keep_rows]

def remove_white_columns(pixels):
    height, width, _ = pixels.shape
    keep_cols = np.zeros(width, dtype=bool)

    for y in range(height):
        x = 0
        while x < width:
            while x < width and is_pixel_white(pixels[y, x]):
                x += 1
            if x >= width:
                break
            start = x
            while x < width and not is_pixel_white(pixels[y, x]):
                x += 1
            end = x
            keep_cols[start:end] = True

    return pixels[:, keep_cols]

cropped = remove_white_rows(pixels)
cropped = remove_white_columns(cropped)
Image.fromarray(cropped).save("cropped_map.png")

def detect_square_size_by_color_transitions(pixels):
    middle_row = pixels[pixels.shape[0] // 1.7]
    prev_color = tuple(middle_row[0])
    transitions = []
    for i, color in enumerate(middle_row):
        if tuple(color) != prev_color:
            transitions.append(i)
            prev_color = tuple(color)

    distances = [b - a for a, b in zip(transitions, transitions[1:])]
    if not distances:
        raise ValueError("Could not detect tile size.")

    return int(round(sum(distances) / len(distances)))

SQUARE_SIZE = find_tile_size_from_blue_borders(pixels)
GRID_WIDTH = cropped.shape[1] // SQUARE_SIZE
GRID_HEIGHT = cropped.shape[0] // SQUARE_SIZE

def classify_tile_by_colors(tile):
    has_red = False
    has_yellow = False

    for row in tile:
        for r, g, b in row:
            if r > 200 and g < 100 and b < 100:
                has_red = True
            elif r > 200 and g > 200 and b < 150:
                has_yellow = True

    if has_red and has_yellow:
        return "magnetic_field"

    terrain_counts = {
        "meadow": 0,
        "desert": 0,
        "forest": 0,
        "mountain": 0,
        "shallow_water": 0,
        "deep_water": 0,
        "rocks": 0
    }

    for row in tile:
        for r, g, b in row:
            if 190 <= r <= 240 and 180 <= g <= 220 and 130 <= b <= 180:
                terrain_counts["meadow"] += 1
            elif r >= 240 and g >= 240 and b <= 150:
                terrain_counts["desert"] += 1
            elif r >= 200 and g < 80 and b < 80:
                terrain_counts["forest"] += 1
            elif r < 50 and g < 50 and b < 50:
                terrain_counts["mountain"] += 1
            elif 150 <= r <= 200 and 200 <= g <= 255 and b >= 240:
                terrain_counts["shallow_water"] += 1
            elif r < 70 and g < 90 and b > 150:
                terrain_counts["deep_water"] += 1
            elif 100 <= r <= 160 and 100 <= g <= 160 and 100 <= b <= 160:
                terrain_counts["rocks"] += 1

    dominant_terrain = max(terrain_counts, key=terrain_counts.get)
    if terrain_counts[dominant_terrain] == 0:
        center = tile[tile.shape[0] // 2, tile.shape[1] // 2]
    return dominant_terrain

# Write classified tiles to a facts file
with open("map.pl", "w") as f:
    for y in range(GRID_HEIGHT):
        for x in range(GRID_WIDTH):
            x_start = x * SQUARE_SIZE
            y_start = y * SQUARE_SIZE
            tile = cropped[y_start:y_start + SQUARE_SIZE, x_start:x_start + SQUARE_SIZE]

            terrain = classify_tile_by_colors(tile)
            f.write(f"location({x}, {y}, {terrain}).\n")

print(f"SQUARE_SIZE: {SQUARE_SIZE}")
print("Cropped image width:", cropped.shape[1])
print("Cropped image height:", cropped.shape[0])
print("Detected square size:", SQUARE_SIZE)
print("Calculated grid width:", GRID_WIDTH)
print("Calculated grid height:", GRID_HEIGHT)
