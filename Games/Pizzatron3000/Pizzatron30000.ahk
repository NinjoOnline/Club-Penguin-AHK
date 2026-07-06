; ============================================================
; Pizzatron 3000 Bot — NewCP
; Resolution-independent: all positions are % of a calibrated
; "game window" (see F7 calibration below). Works on any screen
; size / windowed or fullscreen.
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
; GAME WINDOW (calibrated with F7). Defaults to the full primary
; screen, which reproduces the original 1920x1080-fullscreen setup.
; ============================================================
; Defaults = the measured game-picture frame for this user's screen
; (origin 208,101  size 1497x945). F7 re-calibrates for any other screen.
global gameLeft := 208
global gameTop  := 101
global gameW    := 1497
global gameH    := 945

; Fine horizontal trim for the bin/sauce targets (fraction of picture
; width, subtracted -> shifts them LEFT). Tune live with F10/F11; saved
; with calibration. The pizza itself is color-scanned so it isn't affected.
global nudgeXP := 0.0
global nudgeStep := 0.004

; Calibration capture state (F7 pressed twice: TL then BR)
global calibStep := 0
global calTLx := 0, calTLy := 0

; ============================================================
; POSITIONS AS % OF THE GAME PICTURE
; Measured on-screen and divided by the picture frame
; (origin 208,101  size 1497x945). RecomputeCoords() turns these
; into absolute screen pixels for the current calibration.
; ============================================================
; Sauce hover points (your-turn handoff)
global sauceXP    := 0.09486   ; pizza sauce  (350)
global sauceHotXP := 0.16166   ; hot sauce    (450)
global sauceYP    := 0.47513   ; both sauces  (550)

; Topping/ingredient bins (all share one Y row = 580)
global cheeseXP   := 0.36206   ; 750
global seaweedXP  := 0.52906   ; 1000
global shrimpXP   := 0.66266   ; 1200
global squidXP    := 0.79626   ; 1400
global fishXP     := 0.92986   ; 1600
global toppingYP  := 0.50688   ; 580

; Conveyor scan band
global conveyorLeftP  := 0.00000   ; 208  (leftmost belt X)
global conveyorRightP := 1.00000   ; 1705 (rightmost belt X)
global scanYP         := 0.66561   ; 730  (crust rim; lowered a bit to catch pizza sooner)
global dropYP         := 0.78201   ; 840  (pizza center drop point)
; Place cheese as soon as the pizza reaches this X (it enters from the right
; and moves left). Bigger = earlier/faster; too big = pizza not fully on belt.
global cheeseTriggerXP := 0.85000  ; ~1480

; "Pizza done" tick indicator pixel
global doneTickXP := 0.73347   ; 1306
global doneTickYP := 0.21905   ; 308

; Spread zig-zag half-extents (as fractions of picture W/H)
global spreadDXP := 0.03674    ; ~55px wide
global spreadDYP := 0.04233    ; ~40px tall

; Recipe OCR rectangle. Covers the ingredient list (all 4 rows + sauce
; line) and stays left of the stats column so OCR doesn't read the numbers.
global ocrLP := 0.70875   ; 1269
global ocrTP := 0.09418   ; 190
global ocrRP := 0.79200   ; ~1399 (pulled left of the MISTAKES/COINS stats column)
global ocrBP := 0.35556   ; 437

; ============================================================
; ABSOLUTE COORDS (filled by RecomputeCoords)
; ============================================================
global saucePizzaX, saucePizzaY, sauceHotX, sauceHotY
global cheeseX, cheeseY, seaweedX, seaweedY, shrimpX, shrimpY
global squidX, squidY, fishX, fishY
global conveyorLeft, conveyorRight, scanY, dropY, cheeseTriggerX
global doneTickX, doneTickY, spreadDX, spreadDY

; Crust color (~198,134,0) — color is resolution-independent
global crustColor := 0xC68600
global crustTol := 6

; ============================================================
; RECOMPUTE ALL ABSOLUTE COORDS FROM % + CURRENT WINDOW
; ============================================================
RecomputeCoords() {
    global
    ; All positions = picture origin + fraction * picture size.
    ; Fine horizontal trim (subtract -> shift left), in px of picture width.
    nx := Round(nudgeXP * gameW)

    saucePizzaX := Round(gameLeft + sauceXP    * gameW) - nx
    sauceHotX   := Round(gameLeft + sauceHotXP * gameW) - nx
    cheeseX     := Round(gameLeft + cheeseXP   * gameW) - nx
    seaweedX    := Round(gameLeft + seaweedXP  * gameW) - nx
    shrimpX     := Round(gameLeft + shrimpXP   * gameW) - nx
    squidX      := Round(gameLeft + squidXP    * gameW) - nx
    fishX       := Round(gameLeft + fishXP     * gameW) - nx

    saucePizzaY := Round(gameTop + sauceYP   * gameH)
    sauceHotY   := Round(gameTop + sauceYP   * gameH)
    cheeseY     := Round(gameTop + toppingYP * gameH)
    seaweedY := cheeseY
    shrimpY  := cheeseY
    squidY   := cheeseY
    fishY    := cheeseY

    conveyorLeft  := Round(gameLeft + conveyorLeftP  * gameW)
    conveyorRight := Round(gameLeft + conveyorRightP * gameW)
    scanY         := Round(gameTop + scanYP * gameH)
    dropY         := Round(gameTop + dropYP * gameH)
    cheeseTriggerX := Round(gameLeft + cheeseTriggerXP * gameW)

    doneTickX := Round(gameLeft + doneTickXP * gameW)
    doneTickY := Round(gameTop  + doneTickYP * gameH)

    spreadDX := Round(spreadDXP * gameW)
    spreadDY := Round(spreadDYP * gameH)
}

; ============================================================
; CALIBRATION PERSISTENCE (INI beside the script)
; ============================================================
CalibFile() {
    return A_ScriptDir . "\pizzatron_calibration.ini"
}

SaveCalibration() {
    global gameLeft, gameTop, gameW, gameH, nudgeXP
    f := CalibFile()
    IniWrite, %gameLeft%, %f%, Picture, Left
    IniWrite, %gameTop%,  %f%, Picture, Top
    IniWrite, %gameW%,    %f%, Picture, Width
    IniWrite, %gameH%,    %f%, Picture, Height
    IniWrite, %nudgeXP%,  %f%, Picture, NudgeX
}

LoadCalibration() {
    global gameLeft, gameTop, gameW, gameH, nudgeXP
    f := CalibFile()
    if (!FileExist(f))
        return false
    ; Only treat as calibrated if a Picture section was actually saved
    ; (ignores stale Window/Xcal sections from older versions).
    IniRead, testL, %f%, Picture, Left, __NONE__
    if (testL = "__NONE__")
        return false
    IniRead, gameLeft, %f%, Picture, Left,   %gameLeft%
    IniRead, gameTop,  %f%, Picture, Top,    %gameTop%
    IniRead, gameW,    %f%, Picture, Width,  %gameW%
    IniRead, gameH,    %f%, Picture, Height, %gameH%
    IniRead, nudgeXP,  %f%, Picture, NudgeX, %nudgeXP%
    return true
}

; ============================================================
; CHECK FOR CAPTURE2TEXT (shared at Club Penguin root)
; ============================================================
ocrPath := A_ScriptDir . "\..\..\Capture2Text\Capture2Text_CLI.exe"
if FileExist(ocrPath) {
    hasOCR := true
}

; Load saved window (if any), then compute all coords
hadCalib := LoadCalibration()
RecomputeCoords()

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
    F1 = Start / Stop Auto-Loop
    F2 = Process One Pizza       F3 = OCR Debug
    F4 = Normal / Candy Mode     F6 = Pixel Debug
    F7 = Calibrate Picture  (art corners, inside blue)
    F9 = Pause    F10/F11 = Nudge X    F12 = STOP
)

Gui, Font, s1
Gui, Add, Text, x10 y132 w380 h1 +0x10

Gui, Font, s10 c00FF88 Bold
Gui, Add, Text, x10 y142 w380 vStatusText, STATUS: Idle

Gui, Font, s10 cFFCC00
Gui, Add, Text, x10 y162 w380 vModeText, MODE: Normal

Gui, Font, s10 cFF8844
Gui, Add, Text, x10 y182 w380 vLoopText, AUTO-LOOP: OFF

Gui, Font, s9 c88CCFF
Gui, Add, Text, x10 y202 w380 vCalibText, PICTURE: (uncalibrated)

Gui, Font, s9 cCC99FF
Gui, Add, Text, x10 y220 w380 vNudgeText, X-NUDGE: 0px

Gui, Font, s1
Gui, Add, Text, x10 y240 w380 h1 +0x10

Gui, Font, s9 cCCCCCC
Gui, Add, Text, x10 y250 w380, DEBUG LOG:
Gui, Font, s8 cAAFFAA, Consolas
Gui, Add, Edit, x10 y268 w380 h260 vDebugLog ReadOnly Multi -E0x200 +Background0D0D1A cAAFFAA,

Gui, Show, w400 h540 x10 y10, Pizzatron Bot

UpdateCalib()
UpdateNudge()
LogMsg("Bot loaded.")
if (hasOCR)
    LogMsg("Capture2Text: FOUND")
else
    LogMsg("Capture2Text: NOT FOUND (sauce+cheese only)")
LogMsg("Display scale: " . GetDpiScale() . "x  (screen " . A_ScreenWidth . "x" . A_ScreenHeight . ")")
if (hadCalib)
    LogMsg("Loaded saved picture calibration.")
else
    LogMsg("Using default picture frame (this screen). F7 to re-calibrate.")
LogMsg("Setup: F7 = picture corners (top-left, then bottom-right, inside blue).")
LogMsg("F1=auto-loop  F2=one pizza  F12=stop")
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
MouseMove, conveyorLeft, dropY, 0
while (!ScanPizzaCenter(px, py) || px > cheeseTriggerX) {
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

; ------------------------------------------------------------
; F3 = OCR debug. Open a recipe first, then press F3. Logs what the
; normal recipe box reads AND what a wide fallback region reads, so we
; can see whether OCR works at all and where the text actually is.
; ------------------------------------------------------------
F3::
LogMsg("--- OCR DEBUG ---")
ReadRecipe()   ; logs the normal box + result
sc := GetDpiScale()
wl := Round((gameLeft + 0.60 * gameW) * sc)
wt := Round((gameTop  + 0.02 * gameH) * sc)
wr := Round((gameLeft + 0.98 * gameW) * sc)
wb := Round((gameTop  + 0.45 * gameH) * sc)
wide := Trim(DoOcr(wl, wt, wr, wb))
StringUpper, wide, wide
LogMsg("  WIDE[" . wl . "," . wt . " " . wr . "," . wb . "]: """ . wide . """")
return

F6::
MouseGetPos, dbgX, dbgY
PixelGetColor, dbgCol, dbgX, dbgY, RGB
dbgHex := Format("0x{:06X}", dbgCol)
LogMsg("PIXEL: X=" . dbgX . " Y=" . dbgY . " " . dbgHex)
return

; ------------------------------------------------------------
; F7 = Calibrate game picture. Press once with the mouse at the
; TOP-LEFT corner of the game art (inside the blue border), then
; again at the BOTTOM-RIGHT corner.
; ------------------------------------------------------------
F7::
MouseGetPos, mx, my
if (calibStep = 0) {
    calTLx := mx
    calTLy := my
    calibStep := 1
    UpdateStatus("Calib: TL set", "FFCC00")
    LogMsg("Calibrate: picture top-left = " . mx . "," . my)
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
    LogMsg("Calibrated: origin " . gameLeft . "," . gameTop . "  size " . gameW . "x" . gameH . " (saved).")
}
return

; ------------------------------------------------------------
; F10 / F11 = nudge bin & sauce targets LEFT / RIGHT
; ------------------------------------------------------------
F10::
nudgeXP += nudgeStep
RecomputeCoords()
SaveCalibration()
UpdateNudge()
LogMsg("Nudge LEFT -> " . Round(nudgeXP * gameW) . "px")
return

F11::
nudgeXP -= nudgeStep
RecomputeCoords()
SaveCalibration()
UpdateNudge()
LogMsg("Nudge RIGHT -> " . Round(nudgeXP * gameW) . "px")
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
MouseMove, conveyorLeft, dropY, 0
UpdateStatus("WAITING...", "FFCC00")
; Wait for the pizza to be fully on the belt (reaches the trigger X),
; then drop cheese immediately — no need to let it crawl to the bin.
while (!ScanPizzaCenter(nx, ny) || nx > cheeseTriggerX) {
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
; WAIT FOR DONE TICK — polls the tick indicator for yellow
; ============================================================
WaitForDoneTick() {
    global doneTickX, doneTickY
    Loop {
        PixelGetColor, col, doneTickX, doneTickY, RGB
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
; Scans across the top crust rim (never covered by toppings)
; ============================================================
ScanPizzaCenter(ByRef cX, ByRef cY) {
    global conveyorLeft, conveyorRight, scanY, dropY, crustColor, crustTol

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
    cY := dropY
    return true
}

; ============================================================
; SPREAD FROM HELD — already holding click down, spread on pizza
; ============================================================
SpreadFromHeld(cX, cY) {
    global lastPizzaX, lastPizzaY, spreadDX, spreadDY
    lastPizzaX := cX
    lastPizzaY := cY
    ; Already holding click down with cheese, move to pizza and spread
    MouseMove, cX, cY, 0
    Sleep, 10
    MouseMove, cX - spreadDX, cY - spreadDY, 0
    Sleep, 8
    MouseMove, cX + spreadDX, cY - spreadDY, 0
    Sleep, 8
    MouseMove, cX - spreadDX, cY + spreadDY, 0
    Sleep, 8
    MouseMove, cX + spreadDX, cY + spreadDY, 0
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

    ; The recipe rows are positional and fixed:
    ;   line 1 = cheese / sprinkles (already applied, don't need to read it)
    ;   line 2 = the sauce          (ALWAYS — this is what disambiguates
    ;                                "CHOCOLATE SAUCE" from "CHOCOLATE CHIPS")
    ;   line 3+ = the toppings
    ; Parsing by position beats word-matching, which broke when OCR dropped
    ; the word "SAUCE". Fall back to the whole text if we didn't get lines.
    lines := SplitRecipeLines(recipe)
    nLines := lines.MaxIndex()
    if (nLines = "")
        nLines := 0

    ; Anchor on the cheese/sprinkles row rather than assuming it is row 1 —
    ; OCR sometimes emits a stray row above it. The sauce is the row right
    ; after the anchor; toppings are the rows after that.
    anchorIdx := 0
    Loop, %nLines% {
        if (IsCheeseLine(lines[A_Index])) {
            anchorIdx := A_Index
            break
        }
    }
    if (anchorIdx > 0) {
        sauceLine := (anchorIdx + 1 <= nLines) ? lines[anchorIdx + 1] : ""
        toppingText := ""
        Loop, %nLines% {
            if (A_Index >= anchorIdx + 2)
                toppingText .= lines[A_Index] . " "
        }
    } else {
        ; No anchor recognised — assume row 2 = sauce, rows 3+ = toppings.
        ; Only rows 3+ become toppings; if there aren't any, there are no
        ; toppings (never fold the sauce row in — it would false-count chips).
        sauceLine := (nLines >= 2) ? lines[2] : recipe
        toppingText := ""
        if (nLines >= 3) {
            Loop, %nLines% {
                if (A_Index >= 3)
                    toppingText .= lines[A_Index] . " "
            }
        }
    }

    ; Re-scan pizza position after OCR (pizza has moved during OCR delay)
    if (ScanPizzaCenter(freshX, freshY)) {
        lastPizzaX := freshX
        lastPizzaY := freshY
    }

    if (gameMode = "candy") {
        ; === CANDY MODE ===
        if (toppingText != "") {
            ; Liquorice = seaweed position
            liqCount := GetToppingCount(toppingText, "LIQUO")
            if (liqCount > 0) {
                LogMsg("  Liquorice x" . liqCount)
                Loop, %liqCount% {
                    DragTopping(seaweedX, seaweedY)
                }
            }

            ; Chocolate Chips = shrimp position (sauce line excluded, so any
            ; CHOCOLATE here is genuinely chips, never the chocolate sauce)
            chipCount := GetCandyChipCount(toppingText)
            if (chipCount > 0) {
                LogMsg("  Choc Chips x" . chipCount)
                Loop, %chipCount% {
                    DragTopping(shrimpX, shrimpY)
                }
            }

            ; Marshmallows = squid position
            melloCount := GetToppingCount(toppingText, "MARSHM")
            if (melloCount > 0) {
                LogMsg("  Marshmallow x" . melloCount)
                Loop, %melloCount% {
                    DragTopping(squidX, squidY)
                }
            }

            ; Jelly Beans = fish position
            jellyCount := GetToppingCount(toppingText, "JELL")
            if (jellyCount = 0)
                jellyCount := GetToppingCount(toppingText, "BEAN")
            if (jellyCount > 0) {
                LogMsg("  Jelly Beans x" . jellyCount)
                Loop, %jellyCount% {
                    DragTopping(fishX, fishY)
                }
            }
        }

        ; Sauce (line 2): Pink Icing = hot pos, Chocolate Sauce = pizza pos
        if InStr(sauceLine, "PINK") || InStr(sauceLine, "ICING") {
            LogMsg("  -> PINK ICING (your turn)")
            MouseMove, sauceHotX, sauceHotY, 0
        } else {
            LogMsg("  -> CHOCOLATE SAUCE (your turn)")
            MouseMove, saucePizzaX, saucePizzaY, 0
        }

    } else {
        ; === NORMAL MODE ===
        if (toppingText != "") {
            seaweedCount := GetToppingCount(toppingText, "SEAWEED")
            shrimpCount := GetToppingCount(toppingText, "SHRIMP")
            squidCount := GetToppingCount(toppingText, "SQUID")
            fishCount := GetToppingCount(toppingText, "FISH")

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

        ; Sauce handoff (line 2) — HOT SAUCE vs PIZZA SAUCE, OCR-tolerant.
        if IsHotSauce(sauceLine) {
            LogMsg("  -> HOT SAUCE (your turn)")
            MouseMove, sauceHotX, sauceHotY, 0
        } else {
            LogMsg("  -> PIZZA SAUCE (your turn)")
            MouseMove, saucePizzaX, saucePizzaY, 0
        }
    }
}

; ============================================================
; IS HOT SAUCE — distinguishes "HOT SAUCE" from "PIZZA SAUCE" on the
; recipe, tolerant of OCR confusions (O->0/Q/D, T->7/I/1). Kept tight
; so it won't fire on unrelated words.
; ============================================================
IsHotSauce(recipe) {
    for i, pat in ["HOT", "H0T", "HQT", "HDT", "HOI", "HO7", "H07", "HO1", "H0I", "HOL"]
        if InStr(recipe, pat)
            return true
    return false
}

; ============================================================
; IS CHEESE LINE — the first recipe row (cheese in normal mode,
; sprinkles in candy mode), OCR-tolerant. Used as the anchor to
; locate the sauce row (the row right after it).
; ============================================================
IsCheeseLine(ln) {
    for i, pat in ["SPRINKLE", "SPRINKL", "PRINKLE", "SPR1NKL", "CHEESE", "CHEES", "HEESE", "CHEE5E"]
        if InStr(ln, pat)
            return true
    return false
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
    global spreadDX, spreadDY
    MouseMove, srcX, srcY, 0
    Sleep, 25
    Click, Down
    Sleep, 25
    MouseMove, cX, cY, 0
    Sleep, 10
    MouseMove, cX - spreadDX, cY - spreadDY, 0
    Sleep, 8
    MouseMove, cX + spreadDX, cY - spreadDY, 0
    Sleep, 8
    MouseMove, cX - spreadDX, cY + spreadDY, 0
    Sleep, 8
    MouseMove, cX + spreadDX, cY + spreadDY, 0
    Sleep, 8
    MouseMove, cX, cY, 0
    Sleep, 8
    Click, Up
    Sleep, 25
}

; ============================================================
; GET CANDY CHIP COUNT — counts "N CHOCOLATE CHIPS".
; The sauce row is excluded before this is called (parsing is by line
; position), so any chocolate-like word here is genuinely CHIPS. We match
; the "CHOCO" stem with OCR confusions (H<->N, O<->0/U, C<->G), e.g. the
; real read "5 CNOCOUM" for "5 CHOCOLATE CHIPS".
; ============================================================
GetCandyChipCount(recipe) {
    for i, pat in ["CHOCO", "CNOCO", "CH0CO", "CHOGO", "CHOCU", "CNOCU", "GHOCO", "CHOC", "CNOC"] {
        p := InStr(recipe, pat)
        if (p > 0)
            return ExtractCountBefore(recipe, p)
    }
    return 0
}

; ============================================================
; DRAG TOPPING — fast pick-and-drop onto pizza center
; Uses last known position as fallback if scan fails
; ============================================================
global lastPizzaX := 0, lastPizzaY := 0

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
; SPLIT RECIPE LINES — trimmed, non-empty recipe rows in order.
; ============================================================
SplitRecipeLines(recipe) {
    out := []
    for i, ln in StrSplit(recipe, "`n") {
        t := Trim(ln)
        ; Keep only rows that contain a real word (>=2 consecutive letters).
        ; This drops OCR noise like a stray "7" on its own line, which would
        ; otherwise shift the row positions.
        if (t != "" && RegExMatch(t, "[A-Za-z]{2,}"))
            out.Push(t)
    }
    return out
}

; ============================================================
; READ RECIPE via Capture2Text OCR
; ============================================================
ReadRecipe() {
    global hasOCR, gameLeft, gameTop, gameW, gameH
    global ocrLP, ocrTP, ocrRP, ocrBP

    if (!hasOCR)
        return ""

    ; Recipe box in AHK (logical) pixels. Keep the right edge clear of the
    ; stats column (PIZZAS MADE / MISTAKES / COINS) and cover all ingredient
    ; rows + the sauce line.
    Lx := gameLeft + ocrLP * gameW
    Ty := gameTop  + ocrTP * gameH
    Rx := gameLeft + ocrRP * gameW
    By := gameTop  + ocrBP * gameH

    ; Capture2Text captures PHYSICAL screen pixels. When Windows display
    ; scaling is >100%, AHK's logical coords must be scaled up to match —
    ; otherwise the capture lands in the wrong spot and comes back blank.
    sc := GetDpiScale()
    ocrL := Round(Lx * sc)
    ocrT := Round(Ty * sc)
    ocrR := Round(Rx * sc)
    ocrB := Round(By * sc)

    result := DoOcr(ocrL, ocrT, ocrR, ocrB)
    if (result = "") {
        Sleep, 120
        result := DoOcr(ocrL, ocrT, ocrR, ocrB)   ; one retry on blank
    }

    ; Normalise line endings and case, scrub stats labels, and collapse runs
    ; of spaces/tabs — but KEEP newlines, because the recipe's line order is
    ; meaningful (line 1 cheese, line 2 sauce, lines 3+ toppings).
    result := StrReplace(result, "`r`n", "`n")
    result := StrReplace(result, "`r", "`n")
    StringUpper, result, result
    result := RegExReplace(result, "MISTAKES|COINS|COWS|PIZZAS|MADE|LEFT", " ")
    result := RegExReplace(result, "[ \t]+", " ")

    ; Log the line structure so we can see how the rows were split.
    dbg := ""
    for i, ln in SplitRecipeLines(result)
        dbg .= (i > 1 ? " | " : "") . ln
    LogMsg("  OCR[" . ocrL . "," . ocrT . " " . ocrR . "," . ocrB . "]: " . dbg)
    return result
}

; Run Capture2Text on a physical-pixel rect, return the recognized text.
; --scale-factor upscales the capture before OCR: the CLI (unlike the GUI)
; does NOT auto-scale, so small in-game text reads as blank without this.
; -b keeps line breaks (the CLI strips them by default) so the recipe's row
; structure survives — line 1 cheese, line 2 sauce, lines 3+ toppings.
DoOcr(l, t, r, b) {
    oldClip := clipboard
    clipboard := ""
    ocrExe := A_ScriptDir . "\..\..\Capture2Text\Capture2Text_CLI.exe"
    cmd := """" . ocrExe . """ --screen-rect """ . l . " " . t . " " . r . " " . b . """ -b --scale-factor 4 --clipboard --output-format ""${capture}"""
    RunWait, %cmd%, , Hide
    Sleep, 150
    res := clipboard
    clipboard := oldClip
    return res
}

; Windows display scale factor (physical width / logical width). Returns 1.0
; at 100% scaling. Uses EnumDisplaySettings, which reports real pixels even
; from a DPI-unaware process like this one.
GetDpiScale() {
    VarSetCapacity(dm, 156, 0)
    NumPut(156, dm, 36, "UShort")   ; dmSize
    if !DllCall("EnumDisplaySettingsA", "ptr", 0, "uint", 0xFFFFFFFF, "ptr", &dm)
        return 1.0
    physW := NumGet(dm, 108, "uint")
    if (physW < 1)
        return 1.0
    sc := physW / A_ScreenWidth
    return (sc < 1.0) ? 1.0 : sc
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

UpdateCalib() {
    global gameLeft, gameTop, gameW, gameH
    Gui, Font, s9 c88CCFF
    GuiControl, Font, CalibText
    GuiControl, , CalibText, PICTURE: %gameLeft%`,%gameTop%  %gameW%x%gameH%
}

UpdateNudge() {
    global nudgeXP, gameW
    px := Round(nudgeXP * gameW)
    dir := (px > 0) ? " (left)" : (px < 0) ? " (right)" : ""
    Gui, Font, s9 cCC99FF
    GuiControl, Font, NudgeText
    GuiControl, , NudgeText, X-NUDGE: %px%px%dir%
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
