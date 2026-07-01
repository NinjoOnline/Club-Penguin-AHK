; ============================================================
; Thin Ice Bot — NewCP
; newcp.net @ 1920x1080 Fullscreen
; ============================================================

#NoEnv
#SingleInstance Force
#MaxThreadsPerHotkey 2
#Include %A_ScriptDir%\Levels.ahk
SendMode Event
SetWorkingDir %A_ScriptDir%
SetBatchLines, -1
SetKeyDelay, 50, 50
CoordMode, Mouse, Screen
CoordMode, Pixel, Screen
CoordMode, ToolTip, Screen

; ============================================================
; STATE
; ============================================================
global running := false
global paused := false
global stopped := false
global hasOCR := false
global currentLevel := 0
global moveDelay := 150        ; ms between each arrow key press
global currentPath := ""
global currentMoveIndex := 0
global MAX_LEVEL := 19

; ============================================================
; OCR SETTINGS
; ============================================================
; Bounding box for "LEVEL X" text at 1920x1080
global ocrLeft := 646
global ocrTop := 41
global ocrRight := 798
global ocrBottom := 74

; ============================================================
; CHECK FOR CAPTURE2TEXT (shared at Club Penguin root)
; ============================================================
ocrPath := A_ScriptDir . "\..\..\Capture2Text\Capture2Text_CLI.exe"
if FileExist(ocrPath) {
    hasOCR := true
}

; ============================================================
; BUILD GUI
; ============================================================
Gui, +AlwaysOnTop +ToolWindow
Gui, Color, 1a1a2e
Gui, Font, s11 cWhite, Consolas

Gui, Font, s14 cFFCC00 Bold
Gui, Add, Text, x10 y10 w380, THIN ICE BOT

Gui, Font, s9 cBBBBBB
Gui, Add, Text, x10 y40 w380,
(
    F1 = Start/Pause/Resume
    F2 = Run Current Level Only
    F5 = Reset (full stop)
    F6 = Debug Pixel Under Cursor
    F12 = EMERGENCY STOP
)

Gui, Font, s1
Gui, Add, Text, x10 y110 w380 h1 +0x10

Gui, Font, s10 c00FF88 Bold
Gui, Add, Text, x10 y120 w380 vStatusText, STATUS: Idle

Gui, Font, s10 cFFCC00
Gui, Add, Text, x10 y140 w380 vLevelText, LEVEL: --

Gui, Font, s10 cFF8844
Gui, Add, Text, x10 y160 w380 vLoopText, AUTO-RUN: OFF

Gui, Font, s10 c88AAFF
Gui, Add, Text, x10 y180 w380 vDelayText, % "MOVE DELAY: " . moveDelay . "ms"

Gui, Font, s1
Gui, Add, Text, x10 y200 w380 h1 +0x10

Gui, Font, s9 cCCCCCC
Gui, Add, Text, x10 y210 w380, DEBUG LOG:
Gui, Font, s8 cAAFFAA, Consolas
Gui, Add, Edit, x10 y230 w380 h290 vDebugLog ReadOnly Multi -E0x200 +Background0D0D1A cAAFFAA,

Gui, Show, w400 h530 x10 y10, Thin Ice Bot

LogMsg("Bot loaded.")
if (hasOCR)
    LogMsg("Capture2Text: FOUND")
else
    LogMsg("Capture2Text: NOT FOUND")
LogMsg("F1=start/pause, F2=one level, F5=reset, F12=quit")
return

GuiClose:
    ExitApp
    return

; ============================================================
; HOTKEYS
; ============================================================

F12::
ExitApp
return

; F1 — Start / Pause / Resume
F1::
if (!running) {
    running := true
    paused := false
    stopped := false
    currentLevel := 1
    UpdateLevel(1)
    UpdateStatus("STARTING...", "00FF88")
    UpdateLoop("ON")
    LogMsg("=== FULL AUTO STARTED ===")
    GoSub, FullAutoLoop
} else if (!paused) {
    paused := true
    UpdateStatus("PAUSED", "FFCC00")
    LogMsg("--- Paused ---")
    if (currentPath != "" && currentMoveIndex > 0) {
        total := StrLen(currentPath)
        LogMsg("  Progress: " . currentMoveIndex . "/" . total)
        remaining := SubStr(currentPath, currentMoveIndex + 1)
        LogMsg("  Remaining (" . StrLen(remaining) . "): " . remaining)
    }
} else {
    paused := false
    UpdateStatus("RESUMING...", "00FF88")
    LogMsg("--- Resumed ---")
}
return

; F2 — Run current level only (reads OCR)
F2::
if (running)
    return
LogMsg("--- F2: Single Level Run ---")
RunCurrentLevel()
return

; F5 — Full reset / stop everything
F5::
stopped := true
paused := false
Sleep, 150
running := false
stopped := false
currentPath := ""
currentMoveIndex := 0
currentLevel := 0
UpdateStatus("RESET", "FF4444")
UpdateLoop("OFF")
UpdateLevel("--")
LogMsg("=== RESET — all stopped ===")
return

F6::
MouseGetPos, dbgX, dbgY
PixelGetColor, dbgCol, dbgX, dbgY, RGB
dbgHex := Format("0x{:06X}", dbgCol)
LogMsg("PIXEL: X=" . dbgX . " Y=" . dbgY . " " . dbgHex)
return

; ============================================================
; CLICK HELPER
; ============================================================
ClickAt(x, y) {
    Click, %x%, %y%
}

; ============================================================
; FULL AUTO LOOP — menu nav → play all 19 levels → end → repeat
; ============================================================
FullAutoLoop:
if (!running || stopped)
    return

; --- Navigate menus to start the game ---
LogMsg("--- Navigating to game ---")
UpdateStatus("STARTING GAME...", "FFCC00")

ClickAt(1266, 214)          ; Click to open game
Sleep, 4000
if (!running || stopped)
    return

ClickAt(876, 342)           ; Click play / difficulty
Sleep, 4000
if (!running || stopped)
    return

ClickAt(947, 600)           ; Confirm / start
Sleep, 100
if (!running || stopped)
    return

ClickAt(690, 600)           ; Final confirm
Sleep, 2000
if (!running || stopped)
    return

; --- Play all 19 levels ---
LogMsg("=== GAME STARTED ===")
currentLevel := 1
UpdateLevel(1)

Loop, %MAX_LEVEL% {
    if (!running || stopped)
        return

    ; Wait for pause
    while (paused) {
        if (stopped || !running)
            return
        Sleep, 100
    }

    ; If resuming mid-path, continue it
    if (currentPath != "" && currentMoveIndex > 0) {
        UpdateStatus("RUNNING LEVEL " . currentLevel, "00FF88")
        ExecutePath(currentPath)
        if (!running || stopped)
            return
    } else {
        path := GetLevelPath(currentLevel)
        if (path = "") {
            LogMsg("Level " . currentLevel . " has no path defined!")
            LogMsg("Stopping.")
            running := false
            UpdateStatus("NO PATH FOR LVL " . currentLevel, "FF4444")
            UpdateLoop("OFF")
            return
        }

        LogMsg("=== LEVEL " . currentLevel . " ===")
        UpdateStatus("RUNNING LEVEL " . currentLevel, "00FF88")
        ExecutePath(path)

        if (!running || stopped)
            return
    }

    ; Level complete
    LogMsg("Level " . currentLevel . " complete.")

    if (currentLevel < MAX_LEVEL) {
        currentLevel++
        UpdateLevel(currentLevel)
        Sleep, 200  ; Brief wait for next level to load
    }
}

; --- All 19 levels done — end screen ---
LogMsg("=== ALL LEVELS COMPLETE ===")
UpdateStatus("END SCREEN...", "FFCC00")

ClickAt(1138, 620)          ; Click through end screen
Sleep, 4000
if (!running || stopped)
    return

ClickAt(957, 560)           ; Play again
Sleep, 4000
if (!running || stopped)
    return

; --- Loop back to start ---
LogMsg("=== RESTARTING ===")
GoSub, FullAutoLoop
return

; ============================================================
; RUN CURRENT LEVEL — single level execution (F2)
; ============================================================
RunCurrentLevel() {
    level := ReadLevel()
    if (level <= 0) {
        LogMsg("Could not read level number!")
        UpdateStatus("OCR FAILED", "FF4444")
        return
    }

    currentLevel := level
    UpdateLevel(level)

    path := GetLevelPath(level)
    if (path = "") {
        LogMsg("Level " . level . " has no path defined!")
        UpdateStatus("NO PATH FOR LVL " . level, "FF4444")
        return
    }

    LogMsg("=== LEVEL " . level . " ===")
    UpdateStatus("RUNNING LEVEL " . level, "00FF88")
    ExecutePath(path)
    LogMsg("Level " . level . " done.")
    UpdateStatus("Idle", "00FF88")
}

; ============================================================
; EXECUTE PATH — sends arrow keys from a direction string
; ============================================================
ExecutePath(path) {
    global moveDelay, running, paused, stopped, currentPath, currentMoveIndex

    currentPath := path
    totalMoves := StrLen(path)

    ; If resuming mid-path, start from where we left off
    startAt := (currentMoveIndex > 0) ? currentMoveIndex + 1 : 1
    if (startAt > 1)
        LogMsg("  Resuming from move " . startAt . "/" . totalMoves)
    else
        LogMsg("  Path: " . totalMoves . " moves")

    i := 0
    Loop, Parse, path
    {
        i++
        if (i < startAt)
            continue

        ; Check for stop
        if (stopped || !running) {
            currentMoveIndex := i - 1
            return
        }

        ; Check for pause — wait until resumed
        while (paused) {
            if (stopped || !running) {
                currentMoveIndex := i - 1
                return
            }
            Sleep, 100
        }

        char := A_LoopField
        if (char = "L")
            key := "Left"
        else if (char = "R")
            key := "Right"
        else if (char = "U")
            key := "Up"
        else if (char = "D")
            key := "Down"
        else
            continue

        currentMoveIndex := i
        Send, {%key% down}
        Sleep, 50
        Send, {%key% up}
        Sleep, moveDelay
    }

    LogMsg("  All " . totalMoves . " moves sent.")
    currentPath := ""
    currentMoveIndex := 0
}

; ============================================================
; READ LEVEL via Capture2Text OCR
; ============================================================
ReadLevel() {
    global hasOCR, ocrLeft, ocrTop, ocrRight, ocrBottom

    if (!hasOCR) {
        LogMsg("  OCR not available!")
        return -1
    }

    ocrExe := A_ScriptDir . "\..\..\Capture2Text\Capture2Text_CLI.exe"

    oldClip := clipboard
    clipboard := ""
    cmd := """" . ocrExe . """ --screen-rect """ . ocrLeft . " " . ocrTop . " " . ocrRight . " " . ocrBottom . """ --clipboard --output-format ""${capture}"""
    RunWait, %cmd%, , Hide
    Sleep, 200
    result := clipboard
    clipboard := oldClip

    result := Trim(result)
    StringUpper, result, result
    LogMsg("  OCR: """ . result . """")

    ; Extract number from "LEVEL 1" or just "1" etc.
    RegExMatch(result, "\d+", levelNum)
    if (levelNum != "")
        return levelNum + 0

    return -1
}

; ============================================================
; GUI HELPERS
; ============================================================
UpdateStatus(text, color) {
    Gui, Font, s10 c%color% Bold
    GuiControl, Font, StatusText
    GuiControl, , StatusText, STATUS: %text%
}

UpdateLevel(level) {
    Gui, Font, s10 cFFCC00
    GuiControl, Font, LevelText
    GuiControl, , LevelText, LEVEL: %level%
}

UpdateLoop(state) {
    col := (state = "ON") ? "00FF88" : "FF4444"
    Gui, Font, s10 c%col%
    GuiControl, Font, LoopText
    GuiControl, , LoopText, AUTO-RUN: %state%
}

LogMsg(msg) {
    global
    FormatTime, ts, , HH:mm:ss
    line := "[" . ts . "] " . msg . "`r`n"
    GuiControlGet, current, , DebugLog
    GuiControl, , DebugLog, %current%%line%
    SendMessage, 0x115, 7, 0, Edit1
}
