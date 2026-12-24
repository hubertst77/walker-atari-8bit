; ============================================================================
; Walker Atari 8-bit - Hardened SIO Boot Loader (MADS syntax, raw opt h-)
; Placed in sectors 1..2 (128 bytes each)
; - Explicitly disables Atari BASIC ROM ($A000..$BFFF = RAM)
; - Reads directory catalog "WLK1" from sector 4 (256 bytes, DD layout)
; - Reloads all DCB registers fresh before every SIOV call
; - Loads flat ENGINE binary to load_addr and jumps to RUNAD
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

PORTB   = $D301
BASICF  = $03F8
COLDST  = $0244
BOOTQ   = $0009

DIR_BUF = $0700         ; 256-byte sector buffer for WLK1 catalog
RUN_PTR = $82           ; ZP pointer (2 bytes)

        opt h-
        org $0600

boot_header:
        dta $00         ; BFLAG
        dta $02         ; BRCNT (2 sectors = 256 bytes)
        dta a($0600)    ; BLDADR
        dta a(boot_ret) ; BIAD

start:
        ; Disable internal Atari BASIC ROM immediately so $A000..$BFFF is pure RAM
        lda PORTB
        ora #$02
        sta PORTB
        lda #$01
        sta BASICF
        sta BOOTQ
        lda #$00
        sta COLDST

        ; Read Sector 4 (WLK1 directory catalog, 256 bytes) into DIR_BUF
        lda #$04
        sta cur_sec
        lda #$00
        sta cur_sec+1
        lda #<DIR_BUF
        sta cur_buf
        lda #>DIR_BUF
        sta cur_buf+1
        jsr read_sector_256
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
        sta cur_buf
        lda DIR_BUF+6
        sta cur_buf+1

        ; Save RUNAD from entry 0 +12..13
        lda DIR_BUF+8+12
        sta RUN_PTR
        lda DIR_BUF+8+13
        sta RUN_PTR+1

        ; Entry 0 start sector & count
        lda DIR_BUF+8+8
        sta cur_sec
        lda DIR_BUF+8+9
        sta cur_sec+1
        lda DIR_BUF+8+10
        sta sec_left
        lda DIR_BUF+8+11
        sta sec_left+1

load_loop:
        lda sec_left
        ora sec_left+1
        beq load_done

        jsr read_sector_256
        bmi boot_err

        inc cur_buf+1
        inc cur_sec
        bne no_carry
        inc cur_sec+1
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

boot_ret:
        clc
        rts

read_sector_256:
        lda #$31            ; Disk drive D1:
        sta DDEVIC
        lda #$01
        sta DUNIT
        lda #'R'            ; Read sector
        sta DCOMND
        lda #$40            ; Read direction
        sta DSTATS
        lda cur_buf
        sta DBUFLO
        lda cur_buf+1
        sta DBUFHI
        lda #$07            ; Timeout
        sta DTIMLO
        lda #$00
        sta DBYTLO
        lda #$01            ; 256 bytes per sector
        sta DBYTHI
        lda cur_sec
        sta DAUX1
        lda cur_sec+1
        sta DAUX2
        jmp SIOV

cur_buf:
        dta a(0)
cur_sec:
        dta a(0)
sec_left:
        dta a(0)
