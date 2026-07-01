#Requires AutoHotkey v2.0
#SingleInstance Force

; ============================================
;  Club Penguin - Catching Waves Helper
;  F = Left Click (Hold supported)
;  F1 = Toggle Trick Loop (Down → Left)
; ============================================

; --- State ---
trickLoopActive := false
trickLoopLabel := ""

; --- GUI ---
app := Gui("+AlwaysOnTop +ToolWindow", "Catching Waves")
app.BackColor := "1a1a2e"
app.SetFont("s11 cWhite", "Segoe UI")

; Title
app.SetFont("s14 cWhite Bold", "Segoe UI")
app.Add("Text", "xm y10 w280 Center", "🏄 Catching Waves")
app.SetFont("s9 c888888", "Segoe UI")
app.Add("Text", "xm y35 w280 Center", "Club Penguin Keybind Helper")

; Divider
app.SetFont("s1 c444444", "Segoe UI")
app.Add("Text", "xm y55 w280 0x10")

; Keybind: F = Left Click
app.SetFont("s10 cWhite", "Segoe UI")
app.Add("Text", "xm+10 y70 w260", "[ F ]  →  Left Click (Hold)")

; Keybind: F1 = Trick Loop
app.Add("Text", "xm+10 y95 w260", "[ F1 ]  →  Trick Loop (Toggle)")
app.SetFont("s9 c888888", "Segoe UI")
app.Add("Text", "xm+30 y115 w240", "Down → Right → 0.7s → Repeat")

; Divider
app.SetFont("s1 c444444", "Segoe UI")
app.Add("Text", "xm y140 w280 0x10")

; Status
app.SetFont("s11 cWhite", "Segoe UI")
app.Add("Text", "xm+10 y155 w100", "Trick Loop:")
trickLoopLabel := app.Add("Text", "x+5 y155 w150 cFF4444", "OFF")

; Show GUI
app.Show("w300 h190")

; ============================================
;  KEYBINDS
; ============================================

; F = Left Click (hold supported)
*F:: {
    Send "{Click Down}"
}

*F Up:: {
    Send "{Click Up}"
}

; F1 = Toggle Trick Loop
F1:: {
    global trickLoopActive, trickLoopLabel

    trickLoopActive := !trickLoopActive

    if (trickLoopActive) {
        trickLoopLabel.Value := "ON"
        trickLoopLabel.SetFont("c44FF44")
        SetTimer(DoTrickLoop, 1100)
    } else {
        trickLoopLabel.Value := "OFF"
        trickLoopLabel.SetFont("cFF4444")
        SetTimer(DoTrickLoop, 0)
    }
}

; Trick Loop: Down → Right → wait → repeat
DoTrickLoop() {
    global trickLoopActive
    if (!trickLoopActive)
        return

    SendEvent "{Down down}"
    Sleep 100
    SendEvent "{Down up}"
    Sleep 200
    SendEvent "{Right down}"
    Sleep 100
    SendEvent "{Right up}"
    Sleep 1000
}

; Close GUI = exit script
app.OnEvent("Close", (*) => ExitApp())