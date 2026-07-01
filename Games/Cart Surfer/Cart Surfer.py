import cv2, pyautogui, time, keyboard, threading, numpy as np
from PIL import ImageGrab
import tkinter as tk
import json, os

# ==============================
# CONFIG
# ==============================
KILLSWITCH = "f6"
pyautogui.PAUSE = 0.03

# Yellow sign color range — TIGHT, BGR order (OpenCV native)
# This catches the bright sign yellow but ignores wooden beams
YELLOW_LOWER = np.array([0, 190, 220], dtype="uint8")    # BGR
YELLOW_UPPER = np.array([40, 230, 255], dtype="uint8")    # BGR

# Sign detection thresholds (from analysis)
# Noise floor: 0-600 px (poles/beams), Signs: 2500+ px
SIGN_THRESHOLD = 1500       # pixels needed to count as "sign visible"
SIGN_LARGE_THRESHOLD = 8000 # sign is close/large — 3rd sign trigger

# After first detection, watch for the sign to grow large (3rd sign)
# then start the drift
TURN_COOLDOWN = 5.0  # seconds after a turn before looking again

# Key press timing
KEY_DELAY = 0.12
TRICK_GAP = 1.4
DRIFT_HOLD = 1.0
POST_DRIFT_WAIT = 0.6

# Detection zones
TUNNEL_CENTER_X = 728
DEFAULT_ZONES = {
    "right": [738, 190, 1258, 463],
    "left":  [198, 190, 718, 463]
}

SAVE_FILE = "cartsurfer_zones.json"

def load_zones():
    if os.path.exists(SAVE_FILE):
        try:
            with open(SAVE_FILE, "r") as f:
                return json.load(f)
        except:
            pass
    return DEFAULT_ZONES.copy()

zones = load_zones()

# ==============================
# STATE
# ==============================
running = True
bot_state = "WAITING"
current_status = ""
right_pixels = 0
left_pixels = 0
detected_direction = None
first_sign_time = None   # when we first saw a sign this sequence
last_turn_time = 0
trick_toggle = False


# ==============================
# OVERLAY
# ==============================
class Overlay:
    def __init__(self):
        self.root = tk.Tk()
        self.root.title("Cart Surfer Bot")
        self.root.attributes("-topmost", True)
        self.root.attributes("-alpha", 0.8)
        self.root.configure(bg="#1a1a2e")
        self.root.geometry("360x340+10+10")
        self.root.resizable(False, False)
        self.root.overrideredirect(True)

        self.root.bind("<Button-1>", self.start_drag)
        self.root.bind("<B1-Motion>", self.do_drag)
        self._dx = 0
        self._dy = 0

        tk.Label(self.root, text="CART SURFER BOT", font=("Consolas", 14, "bold"),
                 fg="#00d4ff", bg="#1a1a2e").pack(pady=(10, 5))

        self.state_label = tk.Label(self.root, text="State: WAITING",
                                    font=("Consolas", 11), fg="#ffffff", bg="#1a1a2e")
        self.state_label.pack(anchor="w", padx=15)

        self.status_label = tk.Label(self.root, text="Status: --",
                                     font=("Consolas", 10), fg="#aaaaaa", bg="#1a1a2e")
        self.status_label.pack(anchor="w", padx=15, pady=(2, 0))

        # pixel bars
        self.right_label = tk.Label(self.root, text="R: 0",
                                    font=("Consolas", 10), fg="#ffcc00", bg="#1a1a2e")
        self.right_label.pack(anchor="w", padx=15, pady=(10, 0))

        self.right_bar = tk.Canvas(self.root, width=320, height=16, bg="#2a2a3e",
                                   highlightthickness=0)
        self.right_bar.pack(padx=15)

        self.left_label = tk.Label(self.root, text="L: 0",
                                   font=("Consolas", 10), fg="#ffcc00", bg="#1a1a2e")
        self.left_label.pack(anchor="w", padx=15, pady=(6, 0))

        self.left_bar = tk.Canvas(self.root, width=320, height=16, bg="#2a2a3e",
                                  highlightthickness=0)
        self.left_bar.pack(padx=15)

        self.dir_label = tk.Label(self.root, text="Turn: --",
                                  font=("Consolas", 11, "bold"), fg="#666666", bg="#1a1a2e")
        self.dir_label.pack(anchor="w", padx=15, pady=(10, 0))

        self.cooldown_label = tk.Label(self.root, text="",
                                       font=("Consolas", 9), fg="#666666", bg="#1a1a2e")
        self.cooldown_label.pack(anchor="w", padx=15, pady=(2, 0))

        tk.Label(self.root, text=f"Press {KILLSWITCH.upper()} to stop",
                 font=("Consolas", 9), fg="#ff4444", bg="#1a1a2e").pack(pady=(15, 5))

    def start_drag(self, e):
        self._dx = e.x
        self._dy = e.y

    def do_drag(self, e):
        self.root.geometry(f"+{self.root.winfo_x() + e.x - self._dx}+"
                           f"{self.root.winfo_y() + e.y - self._dy}")

    def _draw_bar(self, canvas, value, threshold, large_threshold):
        canvas.delete("all")
        max_val = 20000
        # threshold marker
        tx = int((threshold / max_val) * 320)
        canvas.create_line(tx, 0, tx, 16, fill="#ff6b6b", width=1)
        # large threshold marker
        lx = int((large_threshold / max_val) * 320)
        canvas.create_line(lx, 0, lx, 16, fill="#ff0000", width=1)
        # bar
        w = min(320, int((value / max_val) * 320))
        color = "#66ff66" if value < threshold else "#ffcc00" if value < large_threshold else "#ff4444"
        if w > 0:
            canvas.create_rectangle(0, 0, w, 16, fill=color, outline="")

    def update(self):
        if not running:
            self.root.destroy()
            return

        colors = {"WAITING": "#aaaaaa", "TRICKING": "#66ff66",
                  "SIGN_DETECTED": "#ffcc00", "TURNING": "#ff4444"}
        self.state_label.config(text=f"State: {bot_state}",
                                fg=colors.get(bot_state, "#ffffff"))
        self.status_label.config(text=f"Status: {current_status}")

        self.right_label.config(text=f"R: {right_pixels} px")
        self._draw_bar(self.right_bar, right_pixels, SIGN_THRESHOLD, SIGN_LARGE_THRESHOLD)

        self.left_label.config(text=f"L: {left_pixels} px")
        self._draw_bar(self.left_bar, left_pixels, SIGN_THRESHOLD, SIGN_LARGE_THRESHOLD)

        if detected_direction:
            self.dir_label.config(text=f"Turn: {detected_direction.upper()}",
                                  fg="#ff4444")
        else:
            self.dir_label.config(text="Turn: --", fg="#666666")

        cd = max(0, TURN_COOLDOWN - (time.time() - last_turn_time))
        if cd > 0:
            self.cooldown_label.config(text=f"Turn cooldown: {cd:.1f}s", fg="#ff6b6b")
        else:
            self.cooldown_label.config(text="Ready to detect", fg="#66ff66")

        self.root.after(60, self.update)

    def run(self):
        self.update()
        self.root.mainloop()


# ==============================
# DETECTION (BGR, using ImageGrab which gives RGB — need to convert)
# ==============================
def count_sign_pixels(x1, y1, x2, y2):
    frame_rgb = np.array(ImageGrab.grab(bbox=(x1, y1, x2, y2)))
    frame_bgr = cv2.cvtColor(frame_rgb, cv2.COLOR_RGB2BGR)
    mask = cv2.inRange(frame_bgr, YELLOW_LOWER, YELLOW_UPPER)
    return np.count_nonzero(mask)


# ==============================
# ACTIONS
# ==============================
def back_flip():
    global current_status
    current_status = "Back flip"
    pyautogui.press("down")
    time.sleep(KEY_DELAY)
    pyautogui.press("space")

def spin():
    global current_status
    import random
    d = random.choice(["left", "right"])
    current_status = f"Spin {d}"
    pyautogui.press("space")
    time.sleep(KEY_DELAY)
    pyautogui.press(d)

def drift(direction):
    global current_status
    current_status = f"DRIFTING {direction.upper()}"
    pyautogui.keyDown("down")
    time.sleep(KEY_DELAY)
    pyautogui.keyDown(direction)
    time.sleep(DRIFT_HOLD)
    pyautogui.keyUp(direction)
    time.sleep(KEY_DELAY)
    pyautogui.keyUp("down")


# ==============================
# BOT LOOP
# ==============================
def bot_loop():
    global running, bot_state, current_status, trick_toggle
    global right_pixels, left_pixels, detected_direction
    global first_sign_time, last_turn_time

    print(f"Cart Surfer Bot started! Press {KILLSWITCH.upper()} to stop.")
    print("Switch to the game now...")
    time.sleep(3)
    bot_state = "TRICKING"

    while running:
        now = time.time()
        on_cooldown = (now - last_turn_time) < TURN_COOLDOWN

        # --- SCAN ---
        right_pixels = count_sign_pixels(*zones["right"])
        left_pixels = count_sign_pixels(*zones["left"])

        # --- TURN DETECTION ---
        if not on_cooldown:
            # check if either zone has sign pixels
            r_sign = right_pixels > SIGN_THRESHOLD
            l_sign = left_pixels > SIGN_THRESHOLD

            if r_sign or l_sign:
                # determine direction based on which zone has more pixels
                if r_sign and l_sign:
                    detected_direction = "right" if right_pixels > left_pixels else "left"
                elif r_sign:
                    detected_direction = "right"
                else:
                    detected_direction = "left"

                # track when we first saw the sign
                if first_sign_time is None:
                    first_sign_time = now
                    bot_state = "SIGN_DETECTED"
                    current_status = f"Sign spotted — {detected_direction}"

                # check if sign has grown large (3rd sign / close enough)
                max_pixels = max(right_pixels, left_pixels)
                if max_pixels >= SIGN_LARGE_THRESHOLD:
                    # GO — commit to turn
                    bot_state = "TURNING"
                    current_status = f"TURNING {detected_direction.upper()}!"
                    drift(detected_direction)
                    time.sleep(POST_DRIFT_WAIT)

                    # trick after turn
                    back_flip()
                    time.sleep(TRICK_GAP)

                    # reset
                    first_sign_time = None
                    detected_direction = None
                    last_turn_time = time.time()
                    bot_state = "TRICKING"
                    trick_toggle = False
                    continue

                # sign detected but not large yet — still do a trick while waiting
                bot_state = "SIGN_DETECTED"
            else:
                # no sign — reset if we had a false positive
                if first_sign_time and (now - first_sign_time) > 3.0:
                    first_sign_time = None
                    detected_direction = None

        # --- STRAIGHT TRICKS ---
        bot_state = bot_state if bot_state == "SIGN_DETECTED" else "TRICKING"
        if trick_toggle:
            spin()
        else:
            back_flip()
        trick_toggle = not trick_toggle
        time.sleep(TRICK_GAP)

    current_status = "Stopped"
    bot_state = "STOPPED"
    print("Bot stopped.")


# ==============================
# KILLSWITCH
# ==============================
def stop_bot():
    global running
    running = False

keyboard.on_press_key(KILLSWITCH, lambda _: stop_bot())


# ==============================
# START
# ==============================
if __name__ == "__main__":
    print(f"Press {KILLSWITCH.upper()} to stop at any time.")
    bot_thread = threading.Thread(target=bot_loop, daemon=True)
    bot_thread.start()
    overlay = Overlay()
    overlay.run()