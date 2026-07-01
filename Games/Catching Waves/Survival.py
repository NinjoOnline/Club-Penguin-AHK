"""
Catchin' Waves Survival Mode - Auto Bobber
-------------------------------------------
Controls:
  F6  = Start/Stop bobbing
  F7  = Quit

Tuning:
  Adjust CENTER_X, CENTER_Y to match your game window center.
  Adjust AMPLITUDE and SPEED to match the wave rhythm.
  
Dependencies:
  pip install pyautogui pynput
"""

import pyautogui
import math
import time
import threading
from pynput import keyboard

# --- Config ---
CENTER_X = 1520      # Horizontal center of game window
Y_MIN = 200          # Highest point on screen (top of bob)
Y_MAX = 520          # Lowest point on screen (bottom of bob)
SPEED = 5          # Oscillation speed (higher = faster bobbing)
TICK_RATE = 0.01     # Loop delay (seconds) - 100hz

# --- State ---
bobbing = False
running = True

pyautogui.FAILSAFE = True  # Move mouse to top-left corner to emergency stop
pyautogui.PAUSE = 0

def bob_loop():
    start = time.time()
    holding_click = False
    while running:
        if bobbing:
            # Hold left click for balance
            if not holding_click:
                pyautogui.mouseDown(button='left', _pause=False)
                holding_click = True
            elapsed = time.time() - start
            # sin outputs -1 to 1, remap to Y_MIN to Y_MAX
            t = (math.sin(elapsed * SPEED) + 1) / 2  # normalize to 0-1
            y = Y_MIN + t * (Y_MAX - Y_MIN)
            pyautogui.moveTo(CENTER_X, int(y), _pause=False)
        else:
            if holding_click:
                pyautogui.mouseUp(button='left', _pause=False)
                holding_click = False
            # Reset the timer so the sine wave starts clean on next toggle
            start = time.time()
        time.sleep(TICK_RATE)

def on_press(key):
    global bobbing, running
    if key == keyboard.Key.f6:
        bobbing = not bobbing
        state = "ON" if bobbing else "OFF"
        print(f"[Auto-Bob] {state}")
    elif key == keyboard.Key.f7:
        bobbing = False
        running = False
        print("[Auto-Bob] Quitting...")
        return False  # Stop listener

def main():
    print("=== Catchin' Waves Auto-Bobber ===")
    print(f"  Center X: {CENTER_X} | Y Range: {Y_MIN} to {Y_MAX}")
    print(f"  Y Range: {Y_MIN}px (top) to {Y_MAX}px (bottom) | Speed: {SPEED}")
    print()
    print("  F6 = Toggle bobbing ON/OFF")
    print("  F7 = Quit")
    print("  Move mouse to top-left corner = Emergency stop")
    print()
    print("Waiting for input...")

    bob_thread = threading.Thread(target=bob_loop, daemon=True)
    bob_thread.start()

    with keyboard.Listener(on_press=on_press) as listener:
        listener.join()

if __name__ == "__main__":
    main()