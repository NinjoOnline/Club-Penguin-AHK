; ============================================================
; Dance Contest Bot — AHK v2
; newcp.net @ 1920x1080
; Tap-only, tight color match, no held note triggers
; ============================================================
;
; HOTKEYS:
;   F1  = Start / Stop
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
; CONFIG
; ============================================================
; TIGHT color tolerance — low enough to reject faded held-note colors
colorTol := 30

; Columns: position, key, target RGB
columns := [
    { x: 457, y: 181, key: "Left",  name: "LEFT",  r: 213, g: 108, b: 24,  fired: false },
    { x: 575, y: 171, key: "Up",    name: "UP",     r: 255, g: 226, b:  5,  fired: false },
    { x: 675, y: 176, key: "Down",  name: "DOWN",   r:  55, g: 174, b: 90,  fired: false },
    { x: 791, y: 181, key: "Right", name: "RIGHT",  r:   0, g:  61, b: 208, fired: false }
]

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
    "F9  = Pause / Resume`n"
    "F12 = EMERGENCY STOP`n"
    "`n"
    "Tap-only, tol=" colorTol "`n"
    "  Left  (457,181) Orange(213,108,24)`n"
    "  Up    (575,171) Yellow(255,226,5)`n"
    "  Down  (675,176) Green(55,174,90)`n"
    "  Right (791,181) Blue(0,61,208)"
)

myGui.SetFont("s1")
myGui.Add("Text", "x10 y200 w400 h1 +0x10")

myGui.SetFont("s10 c00FF88 Bold", "Consolas")
statusText := myGui.Add("Text", "x10 y210 w400", "STATUS: Idle")

myGui.SetFont("s9 c88BBFF", "Consolas")
pixelReadout := myGui.Add("Text", "x10 y230 w400",
    "L: ---,---,---  U: ---,---,---  D: ---,---,---  R: ---,---,---")

myGui.SetFont("s9 cFF88FF", "Consolas")
fireState := myGui.Add("Text", "x10 y250 w400",
    "L:ready  U:ready  D:ready  R:ready")

myGui.SetFont("s1")
myGui.Add("Text", "x10 y270 w400 h1 +0x10")

myGui.SetFont("s9 cCCCCCC", "Consolas")
myGui.Add("Text", "x10 y280 w400", "DEBUG LOG:")

myGui.SetFont("s8 cAAFFAA", "Consolas")
debugLog := myGui.Add("Edit", "x10 y300 w400 h200 ReadOnly Multi +Background0D0D1A")

myGui.Show("w420 h510 x10 y10")
myGui.OnEvent("Close", (*) => ExitApp())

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
LogMsg("1ms timer resolution ACTIVE.")
LogMsg("Instant fire on detection, no delay.")
LogMsg("F12 = PANIC STOP")
