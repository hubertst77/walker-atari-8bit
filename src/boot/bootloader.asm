; ============================================================================
; Walker Atari 8-bit - SIO Boot Loader (MADS syntax, raw opt h-)
; Placed in sectors 1..2 (128 bytes each)
; Reads directory catalog "WLK1" from sector 4 (256 bytes, DD layout)
; Loads flat ENGINE binary to load_addr and jumps to RUNAD.
;
; Sector 4 layout:
;   +0..3 : 'WLK1'
;   +4    : entry count
;   +5..6 : ENGINE load address (LE)
;   +7    : reserved (0)
;   +8..  : entries (16 bytes each):
;           +0..7  : name (8 bytes ASCII)
;           +8..9  : start_sector (LE)
;           +10..11: sector_count (LE)
;           +12..15: byte_len (LE) -> +12..13 reused as RUNAD for entry 0!
; ============================================================================

SIOV    = $E459
DDEVIC  = $0300
DUNIT   = $0301
DCOMND  = $0302
DSTATS  = $0303
DBUFLO  = $0304
DBUFHI  = $0305
DTIMLO  = $0306
DBYTLO  = $0308
DBYTHI  = $0309
DAUX1   = $030A
DAUX2   = $030B

DIR_BUF = $0700         ; 256-byte sector buffer for WLK1 catalog
RUN_PTR = $82           ; ZP pointer (2 bytes)

        opt h-
        org $0600

boot_header:
        dta $00         ; BFLAG
        dta $02         ; BRCNT (2 sectors = 256 bytes)
        dta a($0600)    ; BLDADR
        dta a(start)    ; BIAD

start:
        ; Read Sector 4 (WLK1 directory catalog, 256 bytes)
        lda #$04
        sta DAUX1
        lda #$00
        sta DAUX2
        lda #<DIR_BUF
        sta DBUFLO
        lda #>DIR_BUF
        sta DBUFHI
        lda #$00
        sta DBYTLO
        lda #$01        ; 256 bytes
        sta DBYTHI
        jsr read_sector
        bmi boot_err

        ; Verify magic 'WLK1'
        lda DIR_BUF+0
        cmp #'W'
        bne boot_err
        lda DIR_BUF+1
        cmp #'L'
        bne boot_err
        lda DIR_BUF+2
        cmp #'K'
        bne boot_err
        lda DIR_BUF+3
        cmp #'1'
        bne boot_err

        ; Load destination address from DIR_BUF+5..6
        lda DIR_BUF+5
        sta DBUFLO
        lda DIR_BUF+6
        sta DBUFHI

        ; Save RUNAD from entry 0 +12..13 (stored by make_atr.py)
        lda DIR_BUF+8+12
        sta RUN_PTR
        lda DIR_BUF+8+13
        sta RUN_PTR+1

        ; Entry 0 start sector & count
        lda DIR_BUF+8+8
        sta DAUX1
        lda DIR_BUF+8+9
        sta DAUX2
        lda DIR_BUF+8+10
        sta sec_left
        lda DIR_BUF+8+11
        sta sec_left+1

load_loop:
        lda sec_left
        ora sec_left+1
        beq load_done

        lda #$00
        sta DBYTLO
        lda #$01            ; 256 bytes per sector
        sta DBYTHI
        jsr read_sector
        bmi boot_err

        inc DBUFHI
        inc DAUX1
        bne no_carry
        inc DAUX2
no_carry:
        lda sec_left
        bne dec_lo
        dec sec_left+1
dec_lo:
        dec sec_left
        jmp load_loop

load_done:
        jmp (RUN_PTR)       ; Jump straight to real XEX RUNAD!

boot_err:
        lda #$34            ; Dark red error border
        sta $D01A
        jmp boot_err

read_sector:
        lda #$31            ; Disk drive D1:
        sta DDEVIC
        lda #$01
        sta DUNIT
        lda #'R'            ; Read sector
        sta DCOMND
        lda #$40            ; Read direction
        sta DSTATS
        lda #$07            ; Timeout
        sta DTIMLO
        jmp SIOV

sec_left:
        dta a(0)
