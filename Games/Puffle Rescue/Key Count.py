from pynput import keyboard

counts = {"up": 0, "down": 0, "left": 0, "right": 0}

ARROW_MAP = {
    keyboard.Key.up: "up",
    keyboard.Key.down: "down",
    keyboard.Key.left: "left",
    keyboard.Key.right: "right",
}

def on_press(key):
    if key in ARROW_MAP:
        direction = ARROW_MAP[key]
        counts[direction] += 1
        print(f"\r  Up: {counts['up']}  Down: {counts['down']}  Left: {counts['left']}  Right: {counts['right']}  ", end="", flush=True)
    elif key == keyboard.Key.esc:
        print("\n\nFinal counts:")
        for d, c in counts.items():
            print(f"  {d:>5}: {c}")
        return False  # stops the listener

print("Tracking arrow key presses... (press Esc to stop)\n")

with keyboard.Listener(on_press=on_press) as listener:
    listener.join()