; ============================================================================
; Walker Atari 8-bit - SIO Boot Loader (MADS syntax)
; Placed in sectors 1..3 (128 bytes each, max 384 bytes)
; Reads directory catalog "WLK1" from sector 4 (256 bytes, DD layout)
; Loads ENGINE blob segments into RAM and executes entry point.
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
LOAD_PT = $80           ; ZP pointer (2 bytes)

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

        ; Entry 0 in directory is ENGINE (start_sector at +16, count at +18)
        ; Directory layout: header 8 bytes, each entry 16 bytes
        ; Entry 0: name(8) + start_sec(2) + sec_cnt(2) + byte_len(4)
        lda DIR_BUF+8+8
        sta DAUX1
        lda DIR_BUF+8+9
        sta DAUX2

        lda DIR_BUF+8+10    ; sector count low
        sta sec_left
        lda DIR_BUF+8+11    ; sector count high
        sta sec_left+1

        ; Target load address for raw ENGINE binary ($2000)
        lda #$00
        sta DBUFLO
        lda #$20
        sta DBUFHI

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

        ; Advance destination buffer by 256 bytes
        inc DBUFHI

        ; Advance sector number (DAUX1/DAUX2)
        inc DAUX1
        bne no_carry
        inc DAUX2
no_carry:
        ; Decrement remaining sector counter
        lda sec_left
        bne dec_lo
        dec sec_left+1
dec_lo:
        dec sec_left
        jmp load_loop

load_done:
        jmp $2000           ; Jump to ENGINE entry point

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
