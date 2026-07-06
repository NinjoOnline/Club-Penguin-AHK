; ============================================================
; Dance Contest Bot — AHK v2
; Resolution-independent: all positions are % of a calibrated
; "game window" (see F7 calibration below). Works on any screen
; size / windowed or fullscreen.
; ============================================================
;
; HOTKEYS:
;   F1  = Start / Stop
;   F6  = Pixel Debug (log color under mouse)
;   F7  = Calibrate window  (top-left corner, then bottom-right)
;   F9  = Pause / Resume
;   F12 = EMERGENCY STOP
;
; For the 75 perfect combo, do Penguin Band Boogie Easy
; (got a perfect 80/80 combo, AAA rating)
;
; ============================================================

#Requires AutoHotkey v2.0
#SingleInstance Force
CoordMode("Pixel", "Screen")
CoordMode("Mouse", "Screen")

; Force 1ms timer resolution (default ~15.6ms causes jitter)
DllCall("winmm\timeBeginPeriod", "UInt", 1)
OnExit((*) => DllCall("winmm\timeEndPeriod", "UInt", 1))

; ============================================================
; STATE
; ============================================================
running := false
paused := false

; ============================================================
; GAME WINDOW (calibrated with F7). Defaults to the measured
; GAMES-window frame for this user's 1920x1080 screen
; (top-left 210,100  bottom-right 1700,1040  ->  size 1490x940).
; F7 re-calibrates for any other screen / window size.
; ============================================================
gameLeft := 210
gameTop  := 100
gameW    := 1490
gameH    := 940

; Calibration capture state (F7 pressed twice: TL then BR)
calibStep := 0
calTLx := 0
calTLy := 0

; ============================================================
; CONFIG
; ============================================================
; TIGHT color tolerance — low enough to reject faded held-note colors
colorTol := 30

; ============================================================
; COLUMNS — positions stored as % of the game window (measured
; near the TOP of each arrow so taps land as the arrow arrives).
; RecomputeCoords() fills in absolute .x/.y for the current window.
; Colors are resolution-independent, so they never need calibrating.
;   LEFT  300,309   UP 453,300   DOWN 579,306   RIGHT 737,315
;   (measured inside window 210,100  size 1490x940)
; ============================================================
; yP values are +40px (of the 940px default window) below the original
; measured tops, so arrows are caught earlier (was firing too late).
columns := [
    { xP: 0.06040, yP: 0.26490, key: "Left",  name: "LEFT",  r: 213, g: 108, b: 24,  fired: false, x: 0, y: 0 },
    { xP: 0.16309, yP: 0.25533, key: "Up",    name: "UP",     r: 255, g: 226, b:  5,  fired: false, x: 0, y: 0 },
    { xP: 0.24765, yP: 0.26171, key: "Down",  name: "DOWN",   r:  55, g: 174, b: 90,  fired: false, x: 0, y: 0 },
    { xP: 0.35369, yP: 0.27128, key: "Right", name: "RIGHT",  r:   0, g:  61, b: 208, fired: false, x: 0, y: 0 }
]

; ============================================================
; RECOMPUTE ABSOLUTE COORDS FROM % + CURRENT WINDOW
; ============================================================
RecomputeCoords() {
    global columns, gameLeft, gameTop, gameW, gameH
    for i, col in columns {
        col.x := Round(gameLeft + col.xP * gameW)
        col.y := Round(gameTop  + col.yP * gameH)
    }
}

; ============================================================
; CALIBRATION PERSISTENCE (INI beside the script)
; ============================================================
CalibFile() {
    return A_ScriptDir "\dance_calibration.ini"
}

SaveCalibration() {
    global gameLeft, gameTop, gameW, gameH
    f := CalibFile()
    IniWrite(gameLeft, f, "Window", "Left")
    IniWrite(gameTop,  f, "Window", "Top")
    IniWrite(gameW,    f, "Window", "Width")
    IniWrite(gameH,    f, "Window", "Height")
}

LoadCalibration() {
    global gameLeft, gameTop, gameW, gameH
    f := CalibFile()
    if !FileExist(f)
        return false
    testL := IniRead(f, "Window", "Left", "__NONE__")
    if (testL = "__NONE__")
        return false
    gameLeft := Integer(IniRead(f, "Window", "Left",   gameLeft))
    gameTop  := Integer(IniRead(f, "Window", "Top",    gameTop))
    gameW    := Integer(IniRead(f, "Window", "Width",  gameW))
    gameH    := Integer(IniRead(f, "Window", "Height", gameH))
    return true
}

; Load saved window (if any), then compute all coords
hadCalib := LoadCalibration()
RecomputeCoords()

; ============================================================
; BUILD GUI
; ============================================================
myGui := Gui("+AlwaysOnTop +ToolWindow", "Dance Contest Bot")
myGui.BackColor := "1a1a2e"

myGui.SetFont("s14 cFFCC00 Bold", "Consolas")
myGui.Add("Text", "x10 y10 w400", "DANCE CONTEST BOT")

myGui.SetFont("s9 cBBBBBB", "Consolas")
myGui.Add("Text", "x10 y40 w400",
    "F1  = Start / Stop`n"
    "F6  = Pixel Debug    F7 = Calibrate Window`n"
    "F9  = Pause / Resume    F12 = STOP`n"
    "`n"
    "Tap-only, tol=" colorTol "  (% of game window)`n"
    "  Left  Orange(213,108,24)`n"
    "  Up    Yellow(255,226,5)`n"
    "  Down  Green(55,174,90)`n"
    "  Right Blue(0,61,208)"
)

myGui.SetFont("s1")
myGui.Add("Text", "x10 y185 w400 h1 +0x10")

myGui.SetFont("s10 c00FF88 Bold", "Consolas")
statusText := myGui.Add("Text", "x10 y195 w400", "STATUS: Idle")

myGui.SetFont("s9 c88CCFF", "Consolas")
calibText := myGui.Add("Text", "x10 y215 w400", "WINDOW: (uncalibrated)")

myGui.SetFont("s9 c88BBFF", "Consolas")
pixelReadout := myGui.Add("Text", "x10 y235 w400",
    "L: ---,---,---  U: ---,---,---  D: ---,---,---  R: ---,---,---")

myGui.SetFont("s9 cFF88FF", "Consolas")
fireState := myGui.Add("Text", "x10 y255 w400",
    "L:ready  U:ready  D:ready  R:ready")

myGui.SetFont("s1")
myGui.Add("Text", "x10 y275 w400 h1 +0x10")

myGui.SetFont("s9 cCCCCCC", "Consolas")
myGui.Add("Text", "x10 y285 w400", "DEBUG LOG:")

myGui.SetFont("s8 cAAFFAA", "Consolas")
debugLog := myGui.Add("Edit", "x10 y305 w400 h200 ReadOnly Multi +Background0D0D1A")

myGui.Show("w420 h515 x10 y10")
myGui.OnEvent("Close", (*) => ExitApp())

UpdateCalib()

; ============================================================
; HELPERS
; ============================================================
LogMsg(msg) {
    global debugLog
    timestamp := FormatTime(, "HH:mm:ss")
    debugLog.Value .= "[" timestamp "] " msg "`r`n"
    SendMessage(0x115, 7, 0, debugLog)
}

UpdateStatus(text, color) {
    global statusText
    statusText.SetFont("s10 c" color " Bold")
    statusText.Value := "STATUS: " text
}

UpdateCalib() {
    global calibText, gameLeft, gameTop, gameW, gameH
    calibText.Value := "WINDOW: " gameLeft "," gameTop "  " gameW "x" gameH
}

; ============================================================
; HOTKEYS
; ============================================================
F1:: {
    global running, paused, columns
    running := !running
    if running {
        paused := false
        for i, col in columns
            col.fired := false
        UpdateStatus("RUNNING", "00FF88")
        LogMsg("=== BOT STARTED ===")
        SetTimer(BotLoop, -1)
    } else {
        UpdateStatus("Stopped", "FF4444")
        LogMsg("=== BOT STOPPED ===")
    }
}

F9:: {
    global running, paused
    if !running
        return
    paused := !paused
    if paused {
        UpdateStatus("PAUSED", "FFCC00")
        LogMsg("--- Paused ---")
    } else {
        UpdateStatus("RUNNING", "00FF88")
        LogMsg("--- Resumed ---")
    }
}

; ------------------------------------------------------------
; F6 = pixel debug. Logs the coords + color under the mouse so you
; can re-measure an arrow's top or check an arrow color.
; ------------------------------------------------------------
F6:: {
    MouseGetPos(&mx, &my)
    col := PixelGetColor(mx, my, "RGB")
    r := (col >> 16) & 0xFF
    g := (col >> 8) & 0xFF
    b := col & 0xFF
    LogMsg("PIXEL: X=" mx " Y=" my "  RGB(" r "," g "," b ")")
}

; ------------------------------------------------------------
; F7 = Calibrate game window. Press once with the mouse at the
; TOP-LEFT corner of the GAMES window, then again at the
; BOTTOM-RIGHT corner. Arrow positions rescale automatically.
; ------------------------------------------------------------
F7:: {
    global calibStep, calTLx, calTLy, gameLeft, gameTop, gameW, gameH
    MouseGetPos(&mx, &my)
    if (calibStep = 0) {
        calTLx := mx
        calTLy := my
        calibStep := 1
        UpdateStatus("Calib: TL set", "FFCC00")
        LogMsg("Calibrate: window top-left = " mx "," my)
        LogMsg("  Now move to the BOTTOM-RIGHT corner and press F7 again.")
    } else {
        calibStep := 0
        if (mx <= calTLx || my <= calTLy) {
            UpdateStatus("Calib FAILED", "FF4444")
            LogMsg("Calibrate ERROR: bottom-right must be below & right of top-left. Try again from F7.")
            return
        }
        gameLeft := calTLx
        gameTop  := calTLy
        gameW    := mx - calTLx
        gameH    := my - calTLy
        RecomputeCoords()
        SaveCalibration()
        UpdateCalib()
        UpdateStatus("Calibrated!", "00FF88")
        LogMsg("Calibrated: origin " gameLeft "," gameTop "  size " gameW "x" gameH " (saved).")
    }
}

F12:: {
    ExitApp()
}

; ============================================================
; BOT LOOP — tight 1ms polling, instant fire on detection
; ============================================================
tickCount := 0

BotLoop() {
    global running, paused, columns, colorTol
    global pixelReadout, fireState, tickCount

    loop {
        if !running
            return

        if paused {
            DllCall("Sleep", "UInt", 10)
            continue
        }

        tickCount++
        keyStr := ""
        logStr := ""

        for i, col in columns {
            try {
                rawColor := PixelGetColor(col.x, col.y, "RGB")

                pr := (rawColor >> 16) & 0xFF
                pg := (rawColor >> 8) & 0xFF
                pb := rawColor & 0xFF

                isArrow := (Abs(pr - col.r) <= colorTol
                    && Abs(pg - col.g) <= colorTol
                    && Abs(pb - col.b) <= colorTol)

                if isArrow && !col.fired {
                    ; Arrow detected → queue for immediate fire
                    col.fired := true
                    keyStr .= "{" col.key "}"
                    logStr .= (logStr != "" ? "+" : "") col.name
                }
                else if !isArrow && col.fired {
                    ; Arrow gone → ready for next
                    col.fired := false
                }
            }
        }

        ; Fire all detected arrows simultaneously
        if keyStr != "" {
            Send(keyStr)
            LogMsg(">> TAP " logStr)
        }

        ; Update GUI every 100 ticks
        if Mod(tickCount, 100) = 0 {
            stateDisplay := ""
            for i, col in columns {
                if i > 1
                    stateDisplay .= "  "
                stateDisplay .= SubStr(col.name, 1, 1) ":" (col.fired ? "wait" : "ready")
            }
            fireState.Value := stateDisplay
        }

        ; 1ms poll — with timeBeginPeriod this is accurate
        DllCall("Sleep", "UInt", 1)
    }
}

; ============================================================
; INITIAL LOG
; ============================================================
LogMsg("Bot loaded! Press F1 to start.")
LogMsg("Tap-only mode, tolerance=" colorTol)
if (hadCalib)
    LogMsg("Loaded saved window calibration.")
else
    LogMsg("Using default window frame. F7 to re-calibrate.")
LogMsg("Setup: F7 = window corners (top-left, then bottom-right).")
LogMsg("F1=start  F6=pixel debug  F12=stop")
