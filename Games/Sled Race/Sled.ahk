; Club Penguin Sled Racer Auto Script (AHK v2)
; F1 = Track 1 | F2 = Track 2 | F3 = Track 3 | F4 = Track 4
; F5 = Stop/Abort

#SingleInstance Force
SetKeyDelay(30, 30)

global isRunning := false
global activeTrack := 0
global currentPos := 1
global loopCount := 0

; =============================================
; GUI
; =============================================
MyGui := Gui("+AlwaysOnTop +ToolWindow")
MyGui.BackColor := "1a1a2e"
MyGui.Title := "Sled Racer"

MyGui.SetFont("s14 bold cWhite", "Segoe UI")
MyGui.Add("Text", "x10 y10 w280 Center", "CP Sled Racer")
MyGui.SetFont("s8 norm c888888")
MyGui.Add("Text", "x300 y15 w90", "v2.0")

MyGui.SetFont("s9 norm c44ff44", "Segoe UI")
MyGui.Add("Text", "x10 y45 w380", "[F1] Track 1 - Ridge Run (Full Auto)")
MyGui.SetFont("s9 norm c888888")
MyGui.Add("Text", "x10 y63 w380", "[F2] Track 2 - Coming Soon")
MyGui.Add("Text", "x10 y81 w380", "[F3] Track 3 - Coming Soon")
MyGui.Add("Text", "x10 y99 w380", "[F4] Track 4 - Coming Soon")
MyGui.SetFont("s9 norm cff4444")
MyGui.Add("Text", "x10 y122 w380", "[F5] Stop / Abort")

MyGui.SetFont("s1 c333355")
MyGui.Add("Text", "x10 y142 w380 0x10")

MyGui.SetFont("s9 bold c44aaff", "Segoe UI")
MyGui.Add("Text", "x10 y152 w380", "DEBUG")

MyGui.SetFont("s9 norm cWhite")
MyGui.Add("Text", "x10 y172 w60", "Status:")
global ctrlStatus := MyGui.Add("Text", "x75 y172 w310", "Idle")

MyGui.Add("Text", "x10 y192 w60", "Position:")
MyGui.SetFont("s9 bold cFFFF44")
global ctrlPos := MyGui.Add("Text", "x75 y192 w310", "--")

MyGui.SetFont("s9 norm cWhite")
MyGui.Add("Text", "x10 y212 w60", "Move:")
MyGui.SetFont("s9 bold c44ff44")
global ctrlMove := MyGui.Add("Text", "x75 y212 w310", "--")

MyGui.SetFont("s9 norm cWhite")
MyGui.Add("Text", "x10 y232 w60", "Next:")
MyGui.SetFont("s9 norm cCCCCCC")
global ctrlNext := MyGui.Add("Text", "x75 y232 w310", "--")

MyGui.SetFont("s9 norm cWhite")
MyGui.Add("Text", "x10 y252 w60", "Timer:")
MyGui.SetFont("s9 bold cFF8844")
global ctrlTimer := MyGui.Add("Text", "x75 y252 w310", "--")

MyGui.SetFont("s9 norm cWhite")
MyGui.Add("Text", "x10 y272 w60", "Step:")
MyGui.SetFont("s9 norm cCCCCCC")
global ctrlStep := MyGui.Add("Text", "x75 y272 w310", "--")

MyGui.SetFont("s9 norm cWhite")
MyGui.Add("Text", "x10 y292 w60", "Elapsed:")
MyGui.SetFont("s9 bold c44aaff")
global ctrlElapsed := MyGui.Add("Text", "x75 y292 w310", "--")

MyGui.SetFont("s9 norm cWhite")
MyGui.Add("Text", "x10 y312 w60", "Loop:")
MyGui.SetFont("s9 bold cFF44FF")
global ctrlLoop := MyGui.Add("Text", "x75 y312 w310", "--")

MyGui.SetFont("s8 norm c888888")
MyGui.Add("Text", "x10 y337 w380", "TOP [1] ========================== [9] BOT")
MyGui.SetFont("s9 bold cFFFF44")
global ctrlPosBar := MyGui.Add("Text", "x10 y355 w380", "")

MyGui.SetFont("s1 c333355")
MyGui.Add("Text", "x10 y377 w380 0x10")

MyGui.SetFont("s8 norm c888888")
MyGui.Add("Text", "x10 y387 w380", "GO Pixel: 894 442 | Color: 13 62 15")

MyGui.OnEvent("Close", (*) => ExitApp())
MyGui.Show("w400 h410")

; =============================================
; HOTKEYS
; =============================================
F1::StartTrack(1)
F2::StartTrack(2)
F3::StartTrack(3)
F4::StartTrack(4)

F5::{
    global isRunning, activeTrack, currentPos, loopCount
    isRunning := false
    activeTrack := 0
    currentPos := 1
    loopCount := 0
    ctrlStatus.Value := "Stopped"
    ctrlPos.Value := "--"
    ctrlMove.Value := "--"
    ctrlNext.Value := "--"
    ctrlTimer.Value := "--"
    ctrlStep.Value := "--"
    ctrlElapsed.Value := "--"
    ctrlLoop.Value := "--"
    ctrlPosBar.Value := ""
}

; =============================================
; HELPERS
; =============================================
UpdatePosBar() {
    global currentPos, ctrlPosBar
    bar := ""
    Loop 9 {
        i := A_Index
        if (i = currentPos)
            bar .= " [X] "
        else
            bar .= " --- "
    }
    ctrlPosBar.Value := bar
}

MoveTo(targetPos) {
    global currentPos, isRunning, ctrlPos

    if (!isRunning)
        return 0

    diff := targetPos - currentPos
    if (diff = 0)
        return 0

    if (diff > 0) {
        dir := "Down"
    } else {
        dir := "Up"
        diff := -diff
    }

    Loop diff {
        if (!isRunning)
            return A_Index - 1
        Send("{" dir "}")
        Sleep(60)
    }

    currentPos := targetPos
    ctrlPos.Value := "pos " currentPos
    UpdatePosBar()
    return diff
}

SpamDir(dir, count) {
    global isRunning
    Loop count {
        if (!isRunning)
            return
        Send("{" dir "}")
        Sleep(200)
    }
}

ClickAt(x, y) {
    MouseMove(x, y)
    Sleep(100)
    Click(x, y)
}

; Safe sleep that checks abort
SafeSleep(ms) {
    global isRunning
    elapsed := 0
    while (elapsed < ms) {
        if (!isRunning)
            return false
        Sleep(50)
        elapsed += 50
    }
    return true
}

; Safe sleep with countdown display
SafeSleepCountdown(ms, label) {
    global isRunning, ctrlTimer, ctrlNext
    ctrlNext.Value := label
    elapsed := 0
    while (elapsed < ms) {
        if (!isRunning)
            return false
        remaining := ms - elapsed
        ctrlTimer.Value := remaining " ms"
        Sleep(50)
        elapsed += 50
    }
    ctrlTimer.Value := "0 ms"
    return true
}

; Wait until X ms after race start (absolute timing)
WaitUntil(targetMs, nextLabel, raceStartTick) {
    global isRunning, ctrlNext, ctrlTimer, ctrlElapsed
    ctrlNext.Value := nextLabel

    Loop {
        if (!isRunning)
            return false

        raceElapsed := A_TickCount - raceStartTick
        remaining := targetMs - raceElapsed

        if (remaining <= 0) {
            ctrlTimer.Value := "0 ms"
            ctrlElapsed.Value := Round(raceElapsed / 1000, 1) "s"
            return true
        }

        ctrlTimer.Value := remaining " ms"
        ctrlElapsed.Value := Round(raceElapsed / 1000, 1) "s"
        Sleep(30)
    }
}

; Wait for GO pixel detection
WaitForGO() {
    global isRunning, ctrlStatus, ctrlMove
    ctrlStatus.Value := "Waiting for GO"
    ctrlMove.Value := "Scanning pixel 894 442"

    Loop {
        if (!isRunning)
            return false

        px := PixelGetColor(894, 442, "RGB")
        r := (px >> 16) & 0xFF
        g := (px >> 8) & 0xFF
        b := px & 0xFF

        if (r < 50 && g > 40 && g < 100 && b < 50) {
            ctrlStatus.Value := "GO detected"
            Sleep(100)
            return true
        }

        Sleep(30)
    }
}

; =============================================
; CORE START
; =============================================
StartTrack(track) {
    global isRunning, activeTrack, currentPos, loopCount

    if (isRunning) {
        ctrlStatus.Value := "Already running - F5 to stop"
        return
    }

    activeTrack := track
    isRunning := true
    currentPos := 1
    loopCount := 0

    if (track = 1)
        Track1Loop()
    else if (track = 2)
        Track2()
    else if (track = 3)
        Track3()
    else if (track = 4)
        Track4()

    if (isRunning) {
        isRunning := false
        activeTrack := 0
        ctrlStatus.Value := "Done - Idle"
        ctrlMove.Value := "--"
        ctrlNext.Value := "--"
        ctrlTimer.Value := "--"
        ctrlLoop.Value := "--"
    }
}

; =============================================
; TRACK 1 - FULL AUTO LOOP
; =============================================
Track1Loop() {
    global isRunning, loopCount

    Loop {
        if (!isRunning)
            return

        loopCount++
        ctrlLoop.Value := "Run #" loopCount

        ; --- QUEUE UP ---
        ctrlStatus.Value := "Queuing up"
        ctrlMove.Value := "Clicking sled race start"
        ClickAt(1218, 463)

        if (!SafeSleepCountdown(5000, "Wait for lobby"))
            return

        ; --- SELECT TRACK ---
        ctrlStatus.Value := "Selecting track"
        ctrlMove.Value := "Clicking track select"
        ClickAt(876, 340)

        ; --- WAIT FOR GO ---
        ctrlStatus.Value := "In lobby - waiting for GO"
        ctrlMove.Value := "Waiting for opponent or GO"
        ctrlNext.Value := "Detect GO"
        ctrlTimer.Value := "--"
        ctrlElapsed.Value := "--"

        if (!WaitForGO())
            return

        ; --- RUN THE RACE ---
        Track1Race()

        if (!isRunning)
            return

        ; --- POST RACE ---
        ctrlStatus.Value := "Race done - waiting to requeue"
        ctrlMove.Value := "Post race cooldown"

        if (!SafeSleepCountdown(8000, "Click play again"))
            return

        ; --- CLICK PLAY AGAIN ---
        ctrlStatus.Value := "Clicking play again"
        ctrlMove.Value := "Restarting"
        ClickAt(970, 560)

        if (!SafeSleepCountdown(3000, "Back to queue"))
            return
    }
}

; =============================================
; TRACK 1 - RACE SEQUENCE
; =============================================
; Positions: 1=top, 2=ice area, 4=mid, 9=bottom
; Timing (elapsed from GO):
;   0s   Spam UP align to pos 1
;   17s  MIDDLE pos 4
;   21s  DOWN pos 9
;   24s  ICE UP pos 2
;   30s  MIDDLE pos 4
;   31s  DOWN pos 9
;   FINISH
; =============================================

Track1Race() {
    global isRunning, currentPos
    global ctrlStatus, ctrlPos, ctrlMove, ctrlNext, ctrlTimer, ctrlStep, ctrlElapsed

    raceStart := A_TickCount
    totalSteps := 7

    ctrlStatus.Value := "Racing - Track 1"

    ; STEP 1 - Spam UP to align top
    ctrlStep.Value := "1 / " totalSteps
    ctrlMove.Value := "ALIGN - Spam UP x9 to pos 1"
    ctrlNext.Value := "Aligning to top"
    ctrlTimer.Value := "--"
    SpamDir("Up", 9)
    currentPos := 1
    ctrlPos.Value := "pos 1 - TOP"
    UpdatePosBar()
    if (!isRunning)
        return

    ; STEP 2 - At 17s move to MIDDLE
    ctrlStep.Value := "2 / " totalSteps
    ctrlMove.Value := "Cruising top - UD UD pass safely"
    if (!WaitUntil(17000, "MIDDLE pos 4", raceStart))
        return
    ctrlMove.Value := "Moving to MIDDLE pos 4"
    MoveTo(4)
    if (!isRunning)
        return

    ; STEP 3 - At 21s move to DOWN
    ctrlStep.Value := "3 / " totalSteps
    ctrlMove.Value := "At middle - waiting"
    if (!WaitUntil(21000, "DOWN pos 9", raceStart))
        return
    ctrlMove.Value := "Moving to DOWN pos 9"
    MoveTo(9)
    if (!isRunning)
        return

    ; STEP 4 - At 24s move to ICE UP
    ctrlStep.Value := "4 / " totalSteps
    ctrlMove.Value := "At bottom - waiting"
    if (!WaitUntil(24000, "ICE UP pos 2", raceStart))
        return
    ctrlMove.Value := "Moving to ICE UP pos 2"
    MoveTo(2)
    if (!isRunning)
        return

    ; STEP 5 - At 30s move to MIDDLE
    ctrlStep.Value := "5 / " totalSteps
    ctrlMove.Value := "Hit ice boost - waiting"
    if (!WaitUntil(30000, "MIDDLE pos 4", raceStart))
        return
    ctrlMove.Value := "Moving to MIDDLE pos 4"
    MoveTo(4)
    if (!isRunning)
        return

    ; STEP 6 - At 31s move to DOWN
    ctrlStep.Value := "6 / " totalSteps
    ctrlMove.Value := "At middle - waiting"
    if (!WaitUntil(31000, "DOWN pos 9", raceStart))
        return
    ctrlMove.Value := "Moving to DOWN pos 9"
    MoveTo(9)
    if (!isRunning)
        return

    ; STEP 7 - FINISH
    ctrlStep.Value := "7 / " totalSteps
    ctrlMove.Value := "FINISHED"
    ctrlNext.Value := "Race complete"
    raceElapsed := A_TickCount - raceStart
    raceSeconds := Round(raceElapsed / 1000, 1)
    ctrlTimer.Value := "Total " raceSeconds "s"
    ctrlElapsed.Value := raceSeconds "s"
}

Track2() {
    global ctrlStatus
    ctrlStatus.Value := "Track 2 not configured yet"
}

Track3() {
    global ctrlStatus
    ctrlStatus.Value := "Track 3 not configured yet"
}

Track4() {
    global ctrlStatus
    ctrlStatus.Value := "Track 4 not configured yet"
}