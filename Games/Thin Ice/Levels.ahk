; ============================================================
; Thin Ice — Level Path Data
; ============================================================
; Directions: L = Left, R = Right, U = Up, D = Down
;
; Some levels have 2 versions — v1 is always listed first.
; Shared segments are stored once where possible.
; ============================================================

global OOB_COLOR := 0x9BCDFF          ; RGB(155,205,255) — out of bounds
global WALL_COLOR := 0x0066CC         ; RGB(0,102,204) — wall ice
global GROUND_COLOR := 0xD9F1FF       ; RGB(217,241,255) — ground
global TRANSPARENT_COLOR := 0xB9E1FF  ; RGB(185,225,255) — transparent part

CheckPixel(x, y, color, tol := 10) {
    PixelGetColor, actual, x, y, RGB
    rA := (actual >> 16) & 0xFF, gA := (actual >> 8) & 0xFF, bA := actual & 0xFF
    rE := (color >> 16) & 0xFF, gE := (color >> 8) & 0xFF, bE := color & 0xFF
    return (Abs(rA - rE) <= tol && Abs(gA - gE) <= tol && Abs(bA - bE) <= tol)
}

IsOOB(x, y) {
    return CheckPixel(x, y, OOB_COLOR)
}

GetLevelPath(level) {

    if (level = 1)
        return "LLLLLLLLLLLL"

    if (level = 2) {
        ; (840,384) — OOB = v1, tile = v2
        if IsOOB(840, 384)
            return "RRRRDDRRRRUURRRRUUU"   ; v1
        else
            return "RRRRUURRRRDDRRRRUUU"   ; v2
    }

    if (level = 3) {
        ; (1020,530) — tile = v1, OOB = v2
        s1 := "DDDDLULL"
        s2 := "LLDLUUUU"
        if !IsOOB(1020, 530)
            return s1 . "LDLULLULD" . s2  ; v1
        else
            return s1 . "ULDLLDLUL" . s2  ; v2
    }

    if (level = 4) {
        ; (655,275) — tile = v1, OOB = v2
        s1 := "UUU"
        s2 := "URRDDRRRURDDDLDRRRULUUURDRRRUURRD"
        s3 := "DDD"
        if !IsOOB(655, 275)
            return s1 . "LU" . s2 . "DL" . s3  ; v1
        else
            return s1 . "UL" . s2 . "LD" . s3  ; v2
    }

    if (level = 5) {
        ; (730,382) — tile = v1, OOB = v2
        s1 := "DDRRDDLULDL"
        s2 := "LL"
        if !IsOOB(730, 382)
            return s1 . "LLLLLLLLURRRRRRRRULLLLLLLLLD" . s2 ; v1
        else
            return s1 . "UULLLLLLLLDRRRRRRRRDLLLLLLLLU" . s2 ; v2
    }

    if (level = 6) {
        ; (730,382) — tile = v1, OOB = v2
        s1 := "RR"
        s2 := "RRRRRUULDLUUU"
        if !IsOOB(730, 382)
            return s1 . "URDDRRULURURRDLDRDRUURRDLD" . s2  ; v1
        else
            return s1 . "DRUURRDLDRDRRULURURRRDLLDR" . s2 ; v2
    }

    if (level = 7) {
        ; (800,530) — OOB = v1, tile = v2
        s1 := "UUUULLLLLLLLLLLLDDDDDDDRRR"
        s2 := "RRRUUUUULLLLLLLLLLL"
        if IsOOB(800, 530)
            return s1 . "URDRURDDRURDRUURDDRUR" . s2 ; v1
        else
            return s1 . "RDRUURDDRURDRUURDRURD" . s2  ; v2
    }

    if (level = 8) {
        ; (1200,396) — tile = v1, OOB = v2
        s1 := "DDDDDDLLUURRRRRRRDDLLUUUUUUURRDDLLLLLLLLLLUURRDDDDDLDRDLD"
        s2 := "RRRRRRRRRRRRUL"
        s3 := "UU"
        if !IsOOB(1200, 396)
            return s1 . "DR" . s2 . "LUURRUL" . s3 ; v1
        else
            return s1 . "RD" . s2 . "URULLUR" . s3 ; v2
    }

    if (level = 9) {
        ; (1240,90) — tile = v1, OOB = v2
        s1 := "UUUU"
        s2 := "LLLLURRR"
        s3 := "LLLLDLULLLLL"
        s4 := "DDDRR"
        if !IsOOB(1240, 90)
            return s1 . "URDRUULLDD" . s2 . "U" . s3 . "DLDRRRDLDRDLDLL" . s4 . "RRURRRRDRRUUUUULDDDLLLLLULUUUURRRURDDD"  ; v1
        else
            return s1 . s2 . "RRDRULULL" . s3 . "LDDRDLDRDLD" . s4 . "URURDRRDRRRRUUUUULDDLLLDLLLLLUUUUURRRRURDRDD" ; v2
    }

    if (level = 10) {
        ; (946,545) — GROUND = v1, WALL = v2
        s1 := "DDDRURDDLDRRRULUUUURRLLDRRLDDRURDRRDDDDDLLLLUULDDLUULDDL"
        s2 := "UUUUUUUUUURDDDDDDDDDRUUUUUUUUURDRURDRURDRURDRURRRRRRDLDRDLDRDDLULURUUULDDLLURULLDLULDLULDLULLLDRRDLLDRRDLLDRRRRDLLDLULDDRDDRUURRRRRRRRRD"
        if CheckPixel(946, 545, GROUND_COLOR)
            return s1 . "ULDLULDLULDLLLUU" . s2  ; v1
        else
            return s1 . "LULDLULDLLLLURUL" . s2  ; v2
    }

    if (level = 11) {
        ; (1093,275) — GROUND = v1, TRANSPARENT = v2
        s1 := "LUURRRDDDDLLLLLUUUUUURLLLURULULLLLLDLULDDRDDLLDDDRRUDDDRURRDRULLUUULLUURURRDURDDDDDUURRRDLDRDLDRRRRRRRUUUULLUUUUUURRD"
        s2 := "DLLLLU"
        s3 := "URRUU"
        if CheckPixel(1093, 275, GROUND_COLOR)
            return s1 . "UD" . s2 . "UD" . s3  ; v1
        else
            return s1 . "DU" . s2 . "DU" . s3 ; v2
    }

    if (level = 12) {
        ; (1237,310) — OOB = v1, tile = v2
        s1 := "DDD"
        s2 := "LLLUURULDLLLLULDRDDDULLDDDULLLLULDRDLRDLRDLRDLRDLRDLDRURDRULUUDUUUDUURRDDURRLDDDRURRLUURLUULRRRUDDDRLDDDURRDRULUURLUUUDRRR"
        s3 := "DDDRRDDLL"
        if IsOOB(1237, 310)
            return s1 . "RL" . s2 . "UD" . s3 ; v1
        else
            return s1 . "DU" . s2 . "RL" . s3 ; v2
    }

    if (level = 13) {
        ; (658,312) — OOB = v1, tile = v2
        s1 := "RDLLUDLLLUUUURDDURUDUUUDLUDLUDUURLRRRLUUUUDLLRDDLLLUURLULDDDLUULDLLULDDD"
        s2 := "DDDDDRDDLLLUUUUDDDDRRRUURUUUUURRRDRURDDLLLDRRRRDDLLLL"
        if IsOOB(658, 312)
            return s1 . "DRL" . s2  ; v1
        else
            return s1 . "LRD" . s2  ; v2
    }

    if (level = 14) {
        ; (620,290) — OOB = v1, tile = v2
        s1 := "RDLDRRUUUULLUURRRRRRDDLLUDDDDRDRUURLLURRRLUURRULLUURLULDDLUURUULDLUULDDDRDDLLLLRUULLDDDRDDLLUUUUURULLDLUURULLLDRDDDD"
        s2 := "DDDRRR"
        if IsOOB(620, 290)
            return s1 . "RDDLULDDR" . s2  ; v1 — TODO: adjust
        else
            return s1 . "LDDRURDDL" . s2  ; v2 — TODO: adjust
    }

    if (level = 15) {
        ; (732,180) — GROUND = v1, WALL = v2
        s1 := "URULLDLDDLLUURULURURRULUURDRDDRDLUDLUDLUDLUULURULUUUURRRRRRRDRDDLULULLL"
        s2 := "LDRRRURDRDLLRRDLDUDRDDDDDDRRRRRRRRRRULLLLUUURRRDRUUUULLDRDLLLLUDDDDDLLLULURRDRUULLLURRRULLLUUDURDRLRUUDUUUDUURLRDDUDDDDRRDRUULLULRRRLURLLUDURRLURLRRRRDLDDR"
        if CheckPixel(732, 180, GROUND_COLOR)
            return s1 . "LD" . s2  ; v1
        else
            return s1 . "DL" . s2  ; v2
    }

    if (level = 16) {
        ; (1237,400) — GROUND = v1, WALL = v2
        s1 := "LLLDDDRUUR"
        s2 := "LLLLLLLLLLLULLDRRDLLDRLDLUULDDDDRURRDRURDRUUUUUUUUURUULDLUULDLULDULLDDRRDDLDRRRRRRRRRDRRULURUURUURRRDLLLLLULDLULDDDDDDDDDLLLLDRRRRDUURRDLDRDRURDRRRRUUULRDDDLLLLUUURRD"
        if CheckPixel(1237, 400, GROUND_COLOR)
            return s1 . "DDRDL" . s2  ; v1
        else
            return s1 . "RDLDD" . s2  ; v2
    }

    if (level = 17) {
        ; (1056,540) — WALL = v1, GROUND = v2
        s1 := "LL"
        s2 := "LDLULDDLLLLLUURDRURDRUU"
        s3 := "LLLURRRRR"
        s4 := "ULURULURULURRRURRDDRLDLLRDRRLDLLRDDLDRRUUDURURURLURULUUDRRURDDDDDDLDLDRURDDDDDLLLLLLLDRDLLUUUUUUURLUUUUURRRRDLLLDRRRDDDLLU"
        if CheckPixel(1056, 540, WALL_COLOR)
            return s1 . "L" . s2 . "LLU" . s3 . "DRU" . s4  ; v1
        else
            return s1 . "DLU" . s2 . "ULL" . s3 . "R" . s4  ; v2
    }

    if (level = 18) {
        ; (1165,362) — GROUND = v1, WALL = v2
        s1 := "RRUURRRRRRRRRRRRDD"
        s2 := "DDLDRDDLLULLDLULUURDRRRUUULDDLULLURRURUURULLDDLDLUURULLLLUULLLLLLURRRRRRRDRURDRURDRURRRDLLRDLRRRDDDLUULLDRDLDDDRUURDDRDLDLULLLUDDLUUUDDDLLLUUURRRRRULRLUULL"
        if CheckPixel(1165, 362, GROUND_COLOR)
            return s1 . "DLLDRRD" . s2  ; v1
        else
            return s1 . "LDRDLDR" . s2 ; v2
    }

    if (level = 19) {
        ; (728,420) — TRANSPARENT = v1, GROUND = v2
        s1 := "RRUUUUUURRRRRRRDRRRRDDLLDDDRRRDDLDDRDDUUUULDLULURRRULLLURRRULLLURRRUUULLLDRRDLLLLDDDDDDDDRDRRLLLLDLUURULUULRRUUUUUULLDRDDDDLDRRUULLURRULURRULLURRULLLDDDDLDLLR"
        s2 := "RLDDRDLULDLUUURLUUUUUURRDRUUUULDLLU"
        if CheckPixel(728, 420, TRANSPARENT_COLOR)
            return s1 . "LD" . s2  ; v1
        else
            return s1 . "DL" . s2  ; v2
    }

    return ""
}