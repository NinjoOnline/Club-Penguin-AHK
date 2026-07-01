; ============================================================
; Pizzatron 3000 Bot — NewCP
; newcp.net @ 1920x1080 Fullscreen
; ============================================================

#NoEnv
#SingleInstance Force
#MaxThreadsPerHotkey 2
SendMode Event
SetWorkingDir %A_ScriptDir%
SetBatchLines, -1
SetMouseDelay, 0
SetDefaultMouseSpeed, 0
CoordMode, Mouse, Screen
CoordMode, Pixel, Screen
CoordMode, ToolTip, Screen

; ============================================================
; STATE
; ============================================================
global autoLoop := false
global gameMode := "normal"
global paused := false
global pizzaCount := 0
global hasOCR := false

; ============================================================
; EXACT POSITIONS (from user measurement)
; ============================================================
global saucePizzaX := 340
global saucePizzaY := 520
global sauceHotX := 450
global sauceHotY := 520

global cheeseX := 747
global cheeseY := 577
global seaweedX := 1000
global seaweedY := 577
global shrimpX := 1200
global shrimpY := 577
global squidX := 1400
global squidY := 577
global fishX := 1600
global fishY := 577

; Conveyor
global conveyorLeft := 215
global conveyorRight := 1700
global scanY := 760   ; TODO: confirm via F6 on top crust rim

; Crust color (~198,134,0)
global crustColor := 0xC68600
global crustTol := 6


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
Gui, Add, Text, x10 y10 w380, PIZZATRON 3000 BOT

Gui, Font, s9 cBBBBBB
Gui, Add, Text, x10 y40 w380,
(
    F1 = Start/Stop Auto-Loop
    F2 = Process One Pizza
    F4 = Toggle Normal/Candy Mode
    F6 = Debug Pixel Under Cursor
    F9 = Pause/Resume
    F12 = EMERGENCY STOP
)

Gui, Font, s1
Gui, Add, Text, x10 y140 w380 h1 +0x10

Gui, Font, s10 c00FF88 Bold
Gui, Add, Text, x10 y150 w380 vStatusText, STATUS: Idle

Gui, Font, s10 cFFCC00
Gui, Add, Text, x10 y170 w380 vModeText, MODE: Normal

Gui, Font, s10 cFF8844
Gui, Add, Text, x10 y190 w380 vLoopText, AUTO-LOOP: OFF

Gui, Font, s1
Gui, Add, Text, x10 y210 w380 h1 +0x10

Gui, Font, s9 cCCCCCC
Gui, Add, Text, x10 y220 w380, DEBUG LOG:
Gui, Font, s8 cAAFFAA, Consolas
Gui, Add, Edit, x10 y240 w380 h280 vDebugLog ReadOnly Multi -E0x200 +Background0D0D1A cAAFFAA,

Gui, Show, w400 h530 x10 y10, Pizzatron Bot

LogMsg("Bot loaded.")
if (hasOCR)
    LogMsg("Capture2Text: FOUND")
else
    LogMsg("Capture2Text: NOT FOUND (sauce+cheese only)")
LogMsg("F1=auto-loop, F2=one pizza, F12=stop")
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

F1::
if autoLoop {
    autoLoop := false
    SetTimer, LoopTick, Off
    UpdateStatus("Stopped", "FF4444")
    UpdateLoop("OFF")
    LogMsg("=== STOPPED ===")
} else {
    autoLoop := true
    paused := false
    pizzaCount := 0
    UpdateStatus("AUTO-LOOPING", "00FF88")
    UpdateLoop("ON")
    LogMsg("=== AUTO-LOOP STARTED ===")
    GoTo, LoopPreGrab
}
return

F2::
if (autoLoop)
    return
binName := (gameMode = "candy") ? "sprinkles" : "cheese"
UpdateStatus("Waiting for pizza...", "FFCC00")
LogMsg("--- F2: Waiting for pizza ---")
; Pre-grab cheese/sprinkles
MouseMove, cheeseX, cheeseY, 0
Sleep, 16
Click, Down
Sleep, 16
MouseMove, conveyorLeft, 830, 0
while (!ScanPizzaCenter(px, py) || px > cheeseX) {
    Sleep, 16
}
pizzaCount++
LogMsg("Pizza #" . pizzaCount)
SpreadFromHeld(px, py)
DoToppingsAndSauce()
LogMsg("  YOUR TURN: Do the sauce!")
UpdateStatus("DO SAUCE!", "FF8844")
return

F4::
gameMode := (gameMode = "normal") ? "candy" : "normal"
UpdateMode()
LogMsg("Mode: " . gameMode)
return

F6::
MouseGetPos, dbgX, dbgY
PixelGetColor, dbgCol, dbgX, dbgY, RGB
dbgHex := Format("0x{:06X}", dbgCol)
LogMsg("PIXEL: X=" . dbgX . " Y=" . dbgY . " " . dbgHex)
return

F9::
if (!autoLoop)
    return
paused := !paused
if (paused) {
    SetTimer, LoopTick, Off
    UpdateStatus("PAUSED", "FFCC00")
    LogMsg("--- Paused ---")
} else {
    SetTimer, LoopTick, 150
    UpdateStatus("AUTO-LOOPING", "00FF88")
    LogMsg("--- Resumed ---")
}
return

; ============================================================
; MAIN LOOP
; ============================================================
LoopTick:
if (paused || !autoLoop)
    return
if (ScanPizzaCenter(cx, cy)) {
    SetTimer, LoopTick, Off
    ; First pizza already on screen — grab cheese and spread on it directly
    binName := (gameMode = "candy") ? "sprinkles" : "cheese"
    pizzaCount++
    LogMsg("Pizza #" . pizzaCount)
    LogMsg("  Grabbing " . binName . "...")
    MouseMove, cheeseX, cheeseY, 0
    Sleep, 16
    Click, Down
    Sleep, 16
    ; Re-scan to get current position
    if (ScanPizzaCenter(fx, fy))
        SpreadFromHeld(fx, fy)
    else {
        Click, Up
        LogMsg("ERROR: Lost first pizza!")
        return
    }
    DoToppingsAndSauce()
    LogMsg("  YOUR TURN: Do the sauce!")
    UpdateStatus("DO SAUCE!", "FF8844")
    WaitForDoneTick()
    LogMsg("  DONE!")
    if (autoLoop)
        GoTo, LoopPreGrab
}
return

LoopPreGrab:
if (!autoLoop)
    return
; Grab sprinkles/cheese and pre-position at left of conveyor
binName := (gameMode = "candy") ? "sprinkles" : "cheese"
LogMsg("  Pre-grabbing " . binName . "...")
MouseMove, cheeseX, cheeseY, 0
Sleep, 16
Click, Down
Sleep, 16
MouseMove, conveyorLeft, 830, 0
UpdateStatus("WAITING...", "FFCC00")
; Wait for pizza to appear (must be left of cheese bin)
while (!ScanPizzaCenter(nx, ny) || nx > cheeseX) {
    Sleep, 16
    if (!autoLoop) {
        Click, Up
        return
    }
}
pizzaCount++
LogMsg("Pizza #" . pizzaCount)
; Drop sprinkles/cheese immediately
SpreadFromHeld(nx, ny)
; OCR + toppings + sauce handoff
DoToppingsAndSauce()
LogMsg("  YOUR TURN: Do the sauce!")
UpdateStatus("DO SAUCE!", "FF8844")
WaitForDoneTick()
LogMsg("  DONE!")
if (autoLoop)
    GoTo, LoopPreGrab
return

; ============================================================
; WAIT FOR DONE TICK — polls 1311,302 for yellow every frame
; ============================================================
WaitForDoneTick() {
    Loop {
        PixelGetColor, col, 1311, 302, RGB
        r := (col >> 16) & 0xFF
        g := (col >> 8) & 0xFF
        b := col & 0xFF
        if (r > 200 && g > 200 && b < 80)
            return
        Sleep, 16
    }
}

; ============================================================
; SCAN PIZZA CENTER
; Scans at Y=465 (top crust rim — never covered by toppings)
; ============================================================
ScanPizzaCenter(ByRef cX, ByRef cY) {
    global conveyorLeft, conveyorRight, scanY, crustColor, crustTol

    PixelSearch, leftX, dummy
        , conveyorLeft, scanY
        , conveyorRight, scanY
        , crustColor, crustTol, Fast RGB
    if (ErrorLevel != 0)
        return false

    PixelSearch, rightX, dummy
        , conveyorRight, scanY
        , conveyorLeft, scanY
        , crustColor, crustTol, Fast RGB
    if (ErrorLevel != 0)
        rightX := leftX + 200

    cX := (leftX + rightX) // 2
    cY := 830
    return true
}

; ============================================================
; SPREAD FROM HELD — already holding click down, spread on pizza
; ============================================================
SpreadFromHeld(cX, cY) {
    global lastPizzaX, lastPizzaY
    lastPizzaX := cX
    lastPizzaY := cY
    ; Already holding click down with cheese, move to pizza and spread
    MouseMove, cX, cY, 0
    Sleep, 10
    MouseMove, cX - 55, cY - 35, 0
    Sleep, 8
    MouseMove, cX + 55, cY - 35, 0
    Sleep, 8
    MouseMove, cX - 55, cY + 35, 0
    Sleep, 8
    MouseMove, cX + 55, cY + 35, 0
    Sleep, 8
    MouseMove, cX, cY, 0
    Sleep, 8
    Click, Up
}

; ============================================================
; DO TOPPINGS AND SAUCE — unified for normal + candy mode
; Reads OCR, drags toppings, moves mouse to sauce for user
; ============================================================
DoToppingsAndSauce() {
    global

    recipe := ReadRecipe()

    ; Re-scan pizza position after OCR (pizza has moved during OCR delay)
    if (ScanPizzaCenter(freshX, freshY)) {
        lastPizzaX := freshX
        lastPizzaY := freshY
    }

    if (gameMode = "candy") {
        ; === CANDY MODE ===
        if (recipe != "") {
            ; Liquorice = seaweed position
            liqCount := GetToppingCount(recipe, "LIQUO")
            if (liqCount > 0) {
                LogMsg("  Liquorice x" . liqCount)
                Loop, %liqCount% {
                    DragTopping(seaweedX, seaweedY)
                }
            }

            ; Chocolate Chips = shrimp position
            chipCount := GetCandyChipCount(recipe)
            if (chipCount > 0) {
                LogMsg("  Choc Chips x" . chipCount)
                Loop, %chipCount% {
                    DragTopping(shrimpX, shrimpY)
                }
            }

            ; Marshmallows = squid position
            melloCount := GetToppingCount(recipe, "MARSHM")
            if (melloCount > 0) {
                LogMsg("  Marshmallow x" . melloCount)
                Loop, %melloCount% {
                    DragTopping(squidX, squidY)
                }
            }

            ; Jelly Beans = fish position
            jellyCount := GetToppingCount(recipe, "JELL")
            if (jellyCount = 0)
                jellyCount := GetToppingCount(recipe, "BEAN")
            if (jellyCount > 0) {
                LogMsg("  Jelly Beans x" . jellyCount)
                Loop, %jellyCount% {
                    DragTopping(fishX, fishY)
                }
            }
        }

        ; Sauce: Pink Icing = hot sauce pos, Chocolate Sauce = pizza sauce pos
        if InStr(recipe, "PINK") || InStr(recipe, "ICING") {
            LogMsg("  -> PINK ICING (your turn)")
            MouseMove, sauceHotX, sauceHotY, 0
        } else {
            LogMsg("  -> CHOCOLATE SAUCE (your turn)")
            MouseMove, saucePizzaX, saucePizzaY, 0
        }

    } else {
        ; === NORMAL MODE ===
        if (recipe != "") {
            seaweedCount := GetToppingCount(recipe, "SEAWEED")
            shrimpCount := GetToppingCount(recipe, "SHRIMP")
            squidCount := GetToppingCount(recipe, "SQUID")
            fishCount := GetToppingCount(recipe, "FISH")

            if (seaweedCount > 0) {
                LogMsg("  Seaweed x" . seaweedCount)
                Loop, %seaweedCount% {
                    DragTopping(seaweedX, seaweedY)
                }
            }
            if (shrimpCount > 0) {
                LogMsg("  Shrimp x" . shrimpCount)
                Loop, %shrimpCount% {
                    DragTopping(shrimpX, shrimpY)
                }
            }
            if (squidCount > 0) {
                LogMsg("  Squid x" . squidCount)
                Loop, %squidCount% {
                    DragTopping(squidX, squidY)
                }
            }
            if (fishCount > 0) {
                LogMsg("  Fish x" . fishCount)
                Loop, %fishCount% {
                    DragTopping(fishX, fishY)
                }
            }
        }

        ; Sauce handoff
        if InStr(recipe, "HOT") {
            LogMsg("  -> HOT SAUCE (your turn)")
            MouseMove, sauceHotX, sauceHotY, 0
        } else {
            LogMsg("  -> PIZZA SAUCE (your turn)")
            MouseMove, saucePizzaX, saucePizzaY, 0
        }
    }
}

; ============================================================
; TOPPING VARIANTS — OCR-tolerant spellings for each topping.
; Tesseract often confuses Q<->O, I<->L/1, S<->5, M<->N etc.
; The key passed in matches what DoToppingsAndSauce uses.
; ============================================================
ToppingVariants(key) {
    if InStr(key, "SEAWEED")
        return ["SEAWEED", "SEAWE", "EAWEED", "WEED", "SEAW"]
    if InStr(key, "SHRIMP")
        return ["SHRIMP", "SHRLMP", "SHR1MP", "HRIMP", "RIMP"]
    if InStr(key, "SQUID")
        return ["SQUID", "SOUID", "SQULD", "SQU1D", "QUID", "OUID", "SQUI", "SOUI"]
    if InStr(key, "FISH")
        return ["FISH", "FLSH", "F1SH", "FISI", "FLSI"]
    if InStr(key, "LIQUO")
        return ["LIQUO", "LIOUO", "LLQUO", "IQUO", "LIQU"]
    if InStr(key, "MARSHM")
        return ["MARSHM", "MARSH", "WARSH", "MAR5H", "NARSH"]
    if InStr(key, "JELL")
        return ["JELL", "JELLY", "JEL"]
    if InStr(key, "BEAN")
        return ["BEAN", "BEANS", "BEAM"]
    return [key]
}

; ============================================================
; GET TOPPING COUNT — finds "N TOPPING" in OCR text, tolerant of
; OCR misspellings. e.g. "5 SEAWEED" -> 5, "SOUID" -> 1 (squid).
; ============================================================
GetToppingCount(recipe, topping) {
    variants := ToppingVariants(topping)
    pos := 0
    for i, pat in variants {
        p := InStr(recipe, pat)
        if (p > 0 && (pos = 0 || p < pos))
            pos := p
    }
    if (pos = 0)
        return 0
    return ExtractCountBefore(recipe, pos)
}

; ============================================================
; EXTRACT COUNT BEFORE — reads the quantity sitting just before
; a topping name. Scans back past spaces, grabs digits, and falls
; back to common OCR digit-as-letter confusions (5->S, 2->Z ...).
; Returns 1 if no number is present (recipe shows "SQUID" = 1).
; ============================================================
ExtractCountBefore(recipe, pos) {
    i := pos - 1
    while (i >= 1 && SubStr(recipe, i, 1) = " ")
        i--
    ; Collect a run of digits
    num := ""
    while (i >= 1) {
        c := SubStr(recipe, i, 1)
        if c is digit
        {
            num := c . num
            i--
        }
        else
            break
    }
    if (num != "")
        return num + 0
    ; No digit found — the "number" may be a single OCR'd letter.
    ; Re-find the isolated token right before the topping.
    i := pos - 1
    while (i >= 1 && SubStr(recipe, i, 1) = " ")
        i--
    tokEnd := i
    while (i >= 1 && SubStr(recipe, i, 1) != " ")
        i--
    tok := SubStr(recipe, i + 1, tokEnd - i)
    d := LetterToDigit(tok)
    if (d > 0)
        return d
    return 1
}

; ============================================================
; LETTER TO DIGIT — maps a single OCR'd character to the digit it
; most likely was. Returns 0 if it isn't a known look-alike.
; ============================================================
LetterToDigit(tok) {
    if (StrLen(tok) != 1)
        return 0
    if (tok = "S")
        return 5
    if (tok = "Z")
        return 2
    if (tok = "I" || tok = "L")
        return 1
    if (tok = "B")
        return 8
    if (tok = "G")
        return 6
    if (tok = "T")
        return 7
    if (tok = "A")
        return 4
    return 0
}

; ============================================================
; SPREAD ON PIZZA — cheese etc, quick zigzag
; ============================================================
SpreadOnPizza(srcX, srcY, cX, cY) {
    MouseMove, srcX, srcY, 0
    Sleep, 25
    Click, Down
    Sleep, 25
    MouseMove, cX, cY, 0
    Sleep, 10
    MouseMove, cX - 55, cY - 35, 0
    Sleep, 8
    MouseMove, cX + 55, cY - 35, 0
    Sleep, 8
    MouseMove, cX - 55, cY + 35, 0
    Sleep, 8
    MouseMove, cX + 55, cY + 35, 0
    Sleep, 8
    MouseMove, cX, cY, 0
    Sleep, 8
    Click, Up
    Sleep, 25
}

; ============================================================
; GET CANDY CHIP COUNT — counts "N CHOCOLATE CHIPS".
; Candy mode has two chocolate items: "CHOCOLATE SAUCE" (the sauce)
; and "CHOCOLATE CHIPS" (a topping). They're told apart by the word
; AFTER "CHOCOLATE": sauce starts with S, chips don't. This survives
; OCR clipping the topping word (e.g. "CHIPS" -> "CL"/"CH").
; ============================================================
GetCandyChipCount(recipe) {
    p := 1
    while (p := InStr(recipe, "CHOCO", false, p)) {
        ; Find the next word after "CHOCOLATE"
        sp := InStr(recipe, " ", false, p)
        if (sp = 0)
            return 0   ; chocolate at very end, nothing after -> treat as sauce/none
        q := sp
        while (SubStr(recipe, q, 1) = " ")
            q++
        nextCh := SubStr(recipe, q, 1)
        if (nextCh = "S") {
            ; "CHOCOLATE SAUCE" -> the sauce, not chips. Keep looking.
            p := q
            continue
        }
        ; Anything else after CHOCOLATE -> chocolate chips
        return ExtractCountBefore(recipe, p)
    }
    return 0
}

; ============================================================
; DRAG TOPPING — fast pick-and-drop onto pizza center
; Uses last known position as fallback if scan fails
; ============================================================
global lastPizzaX := 0, lastPizzaY := 830

DragTopping(srcX, srcY) {
    global lastPizzaX, lastPizzaY
    if (ScanPizzaCenter(cX, cY)) {
        lastPizzaX := cX
        lastPizzaY := cY
    } else if (lastPizzaX > 0) {
        cX := lastPizzaX
        cY := lastPizzaY
        LogMsg("    Using last known pos (" . cX . "," . cY . ")")
    } else {
        LogMsg("    Lost pizza!")
        return false
    }
    MouseMove, srcX, srcY, 0
    Sleep, 20
    Click, Down
    Sleep, 20
    MouseMove, cX, cY, 0
    Sleep, 20
    Click, Up
    Sleep, 40
    return true
}

; ============================================================
; READ RECIPE via Capture2Text OCR
; ============================================================
ReadRecipe() {
    global hasOCR

    if (!hasOCR)
        return ""

    ocrL := 1240
    ocrT := 195
    ; Keep the right edge clear of the stats column (PIZZAS MADE / MISTAKES /
    ; COINS). Reaching into it makes Tesseract read across two columns and
    ; garbles the recipe rows. Long names like "CHOCOLATE CHIPS" still clip
    ; here, but GetCandyChipCount tolerates that clipping by design.
    ocrR := 1430
    ocrB := 400

    oldClip := clipboard
    clipboard := ""
    ocrExe := A_ScriptDir . "\..\..\Capture2Text\Capture2Text_CLI.exe"
    cmd := """" . ocrExe . """ --screen-rect """ . ocrL . " " . ocrT . " " . ocrR . " " . ocrB . """ --clipboard --output-format ""${capture}"""
    RunWait, %cmd%, , Hide
    Sleep, 200
    result := clipboard
    clipboard := oldClip

    result := Trim(result)
    StringUpper, result, result
    LogMsg("  OCR: """ . result . """")
    return result
}


; ============================================================
; GUI HELPERS
; ============================================================
UpdateStatus(text, color) {
    Gui, Font, s10 c%color% Bold
    GuiControl, Font, StatusText
    GuiControl, , StatusText, STATUS: %text%
}

UpdateMode() {
    global gameMode
    modeUpper := Format("{:U}", gameMode)
    Gui, Font, s10 cFFCC00
    GuiControl, Font, ModeText
    GuiControl, , ModeText, MODE: %modeUpper%
}

UpdateLoop(state) {
    col := (state = "ON") ? "00FF88" : "FF4444"
    Gui, Font, s10 c%col%
    GuiControl, Font, LoopText
    GuiControl, , LoopText, AUTO-LOOP: %state%
}

LogMsg(msg) {
    global
    FormatTime, ts, , HH:mm:ss
    line := "[" . ts . "] " . msg . "`r`n"
    GuiControlGet, current, , DebugLog
    new := current . line
    ; Keep the log from growing without bound (stays snappy in long loops).
    ; Drop oldest lines once it passes ~12000 chars, on a line boundary.
    if (StrLen(new) > 12000) {
        cut := InStr(new, "`n", false, StrLen(new) - 9000)
        if (cut > 0)
            new := SubStr(new, cut + 1)
    }
    GuiControl, , DebugLog, %new%
    ; Force-scroll to the newest line: caret to end, then scroll it into view.
    GuiControlGet, hLog, Hwnd, DebugLog
    SendMessage, 0xB1, 0x7FFFFFFF, 0x7FFFFFFF, , ahk_id %hLog%   ; EM_SETSEL -> end
    SendMessage, 0xB7, 0, 0, , ahk_id %hLog%                    ; EM_SCROLLCARET
}
