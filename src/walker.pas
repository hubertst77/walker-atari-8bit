{
  Walker Atari 8-bit - Playable Stage 1: BERLIN 1944
  Compiler: Mad-Pascal 1.7.x + MADS
  Target:   Atari 800XL / 65XE / 130XE (64 KB RAM), PAL/NTSC

  Controls:
    Joystick Port 1 (STICK0/STRIG0) : Move crosshair & FIRE
    Z / X (continuous hold)         : Walk left / right (stomp infantry!)
    SPACE (continuous hold)         : Fire (alternative to joystick button)
    RETURN                          : Restart after Game Over / Stage Clear

  Memory map (BASIC ROM explicitly disabled via PORTB $D301 bit 1 = 1):
    $0680 - $06FF : DLI routine (switches palette to copper/cream HUD)
    $0700 - $07FF : SIOV WLK1 catalog buffer
    $0800 - $0FF7 : Playfield Buffer 1 rows 0..50   (51 * 40 = 2040 B)
    $1000 - $1E87 : Playfield Buffer 1 rows 51..143 (93 * 40 = 3720 B)
    $1E88 - $1F67 : Dirty rectangles for both playfield buffers
    $2000 - $97FF : Program code, Stage 1 assets and BSS
    $9800 - $9FFF : PMG Base (2 KB aligned, single-line PMG)
    $A000 - $AFEF : Playfield Buffer 0 rows 0..101  (102 * 40 = 4080 B)
    $B000 - $B68F : Playfield Buffer 0 rows 102..143 (42 * 40 = 1680 B)
    $B800 - $BBBF : HUD ANTIC Mode E        ( 24 * 40 =  960 B)
    $BC00 - $BCB4 : Display List 0 (Buffer 0)
    $BCB5 - $BD69 : Display List 1 (Buffer 1)
    $BD6A - $BE1E : Display List 2 (Buffer 2)
    The OS ROM is switched off, KernelNMI replaces its interrupts:
    $C000 - $CFEF : Playfield Buffer 2 rows 0..101
    $D800 - $DE8F : Playfield Buffer 2 rows 102..143
    $DE90 - $DFDF : dirty rectangles, 28 per buffer
    $E100 - $E1FF : letters of the OS font
    $E400 - $F7FF : spare Berlin panorama (5120 B)
    $F800 - $FB5F : playfield row addresses for all three buffers
    $FFFA - $FFFF : interrupt vectors
}
program Walker;

uses atari, wsound;

{$i generated/tables.inc}
{$i generated/stage1_assets.inc}

const
  DLI_ADDR    = $0680;
  BUF1_P1     = $0800;   { Buffer 1 rows 0..50:   2040 B ($0800..$0FF7) }
  BUF1_P2     = $1000;   { Buffer 1 rows 51..143: 3720 B ($1000..$1E87) }
  PMG_BASE    = $9800;
  SCREEN_ADDR = $A000;   { Buffer 0 rows 0..101: 4080 B ($A000..$AFEF) }
  SCREEN_P2   = $B000;   { Buffer 0 rows 102..143: 1680 B ($B000..$B68F) }
  HUD_ADDR    = $B800;   { 24 * 40 = 960 B ($B800..$BBBF) }
  DL_ADDR     = $BC00;
  DL1_ADDR    = $BCB5;
  DL2_ADDR    = $BD6A;
  { RAM under the OS ROM, available on every 64 KB XL/XE }
  BUF2_P1     = $C000;   { Buffer 2 rows 0..101:  4080 B ($C000..$CFEF) }
  BUF2_P2     = $D800;   { Buffer 2 rows 102..143: 1680 B ($D800..$DE8F) }
  FONT_PAGE   = $E100;   { letters copied from the OS font }
  PANO_B      = $E400;   { the panorama that is not in use: 5120 B }
  PANO_LOAD   = $A000;   { BERLINB arrives here with the program file }

  SCR_W       = 160;
  SCR_WB      = 40;
  SCR_H       = 144;
  BG_TOP_Y    = 18;      { skyline drawn at rows 18..113 }
  GY          = 128;     { ground baseline (feet level) }

  ST_PLAY     = 0;
  ST_OVER     = 1;
  ST_CLEAR    = 2;

  MAX_SOL     = 6;
  MAX_TANK    = 2;
  MAX_MINE    = 3;
  MAX_SH      = 3;
  MAX_ES      = 4;
  MAX_CAR     = 5;
  MAX_SNIPER  = 2;
  MAX_BOMB    = 3;
  MAX_PARA    = 3;
  MAX_EXP     = 3;
  OVER_TICKS  = 52;       { length of the walker's destruction sequence }
  WRECK_TICK  = 14;       { from here on only the legs are left }
  MAX_DIRTY   = 28;
  MAX_ENEMIES = 6;        { active enemies/vehicles; projectiles are separate }
  MAX_PENDING = 16;

  { Atari POKEY KBCODE ($D209 and $3F) scan codes }
  KEY_L       = 0;
  KEY_J       = 1;
  KEY_K       = 5;
  KEY_PLUS    = 6;       { Left arrow (with or without Ctrl) }
  KEY_STAR    = 7;       { Right arrow (with or without Ctrl) }
  KEY_RETURN  = 12;
  KEY_I       = 13;
  KEY_MINUS   = 14;      { Up arrow (with or without Ctrl) }
  KEY_EQUAL   = 15;      { Down arrow (with or without Ctrl) }
  KEY_X       = 22;
  KEY_Z       = 23;
  KEY_SPACE   = 33;
  KEY_NONE    = 255;

  { 9-row crosshair sprite for Player 0 }
  CROSS: array[0..8] of Byte = (
    %00010000,
    %00101000,
    %01000100,
    %10000010,
    %10010010,
    %10000010,
    %01000100,
    %00101000,
    %00010000
  );

  { VCOUNT distinguishes the road (line 160) from the HUD (177).
    ANTIC F uses PF1 luminance for set bits. The HUD stays in E. }
  DLI_CODE: array[0..70] of Byte = (
    $48, $AD,$0B,$D4,       { save A and read VCOUNT }
    $C9,$30,$B0,$0A,        { bottom of air corridor }
    $8D,$0A,$D4,$A9,$08,$8D,$17,$D0,$68,$40,
    $C9,$44,$B0,$0A,        { ground actors }
    $8D,$0A,$D4,$A9,$0E,$8D,$17,$D0,$68,$40,
    $C9,$55, $B0,$0A, { PHA / VCOUNT >=85 -> HUD }
    $8D,$0A,$D4, $A9,$04, $8D,$17,$D0, $68,$40, { road }
    $8D, $0A, $D4,           { STA WSYNC              }
    $A9, $00, $8D, $1A, $D0, { LDA #$00; STA COLBK    }
    $A9, $22, $8D, $16, $D0, { LDA #$22; STA COLPF0   }
    $A9, $28, $8D, $17, $D0, { LDA #$28; STA COLPF1   }
    $A9, $1E, $8D, $18, $D0, { LDA #$1E; STA COLPF2   }
    $68,                     { PLA                    }
    $40                      { RTI                    }
  );

  TRAIN_HP_INIT: array[0..4] of Byte = (10, 11, 9, 5, 8);

var
  STICK0:   Byte absolute $0278;
  STRIG0:   Byte absolute $0284;
  CH:       Byte absolute $02FC;
  KBCODE:   Byte absolute $D209;
  SKSTAT:   Byte absolute $D20F;
  VDSLST:   Word absolute $0200;
  NMIEN_HW: Byte absolute $D40E;

  dlPtr: PByte;
  ROW_ADDR: array[0..431] of Word absolute $F800;
  curBuf: Byte;
  bufOff: Word;
  dirtyOff: Byte;
  bufScrollX: array[0..2] of Byte;
  dirtyCnt:   array[0..2] of Byte;
  readyBuf: Byte;          { finished buffer waiting for a VBL, or $FF }
  lastFlip: Byte;          { clock value of the last buffer change }
  lastKey:  Byte;
  panoNow:  Byte;          { panorama held in BG_BERLIN_DATA }
  { State belonging to the finished buffer. PMG follows its flip. }
  pEshAct, pEshX, pEshY: array[0..3] of Byte;
  pSnAct, pSnX, pSnY: array[0..1] of Byte;
  pHpos0, pCy, pFire, pFlash, pWx, pGunX, pGunY: Byte;
  dirtyX:     array[0..83] of Byte absolute $DE90;
  dirtyY:     array[0..83] of Byte absolute $DEE4;
  dirtyW:     array[0..83] of Byte absolute $DF38;
  dirtyH:     array[0..83] of Byte absolute $DF8C;
  zpSrc: Word absolute $E0;
  zpDst: Word absolute $E2;
  zpMsk: Word absolute $E4;
  zpCnt: Byte absolute $E6;
  zpVal: Byte absolute $E7;

  { Game state }
  gameState:   Byte;
  zoneLeg:     Byte;       { 0 = 1/2, 1 = 2/2 }
  waveNum:     Byte;       { 0..4 }
  waveTimer:   Byte;
  score:       Word;
  lives:       Byte;
  overTimer:   Byte;       { destruction sequence after the last life }
  shield:      SmallInt;
  heat:        SmallInt;
  overheated:  Byte;       { 0 or 1 }
  hudLeg, hudWave, hudLives, hudHeat, hudShield, hudOverheat, hudMessage: Byte;
  hudScore: Word;
  hudDirty:    Byte;       { 0 or 1 }
  fireCool:    Byte;
  walkDir:     SmallInt;   { -1 left, 0 idle, 1 right }
  walkerFrame: Byte;
  walkMoved:   Byte;       { 1 if the walker actually moved this frame }
  stepTimer:   Byte;
  flashTimer:  Byte;
  scrollX:     Byte;       { wave backdrop offset: 0, 8, 16, 24 bytes }
  frameCnt:    Byte;
  frameStart:  Byte;
  aliveCnt:    Byte;

  { Walker & crosshair screen coordinates }
  wx:      Byte;           { Walker left X in pixels (88..136) }
  cx, cy:  Byte;           { Crosshair screen coords (6..152, 12..124) }
  prevP0Y, prevP3Y: Byte;
  oldShotY: array[0..3] of Byte;
  markY: array[0..1] of Byte;
  gunPrevWX, gunPrevCX, gunPrevCY, gunPrevDrop: Byte;
  cabDrop: Byte;           { the cab sinks one line during weight transfer }
  gunX, gunY: array[0..7] of Byte;

  { Flat parallel entity arrays (fast 6502 LDA abs,X & zero struct-array bugs!) }
  solAct:  array[0..MAX_SOL-1] of Byte;
  solX:    array[0..MAX_SOL-1] of Byte;
  solCd:   array[0..MAX_SOL-1] of Byte;
  solReserved: array[0..MAX_SOL-1] of Byte;
  pendingEnemy: array[0..MAX_PENDING-1] of Byte;
  pendingCnt: Byte;

  tankAct: array[0..MAX_TANK-1] of Byte;
  tankX:   array[0..MAX_TANK-1] of Byte;
  tankHp:  array[0..MAX_TANK-1] of Byte;
  tankCd:  array[0..MAX_TANK-1] of Byte;

  mineAct: array[0..MAX_MINE-1] of Byte;
  mineX:   array[0..MAX_MINE-1] of Byte;

  heliAct, heliX, heliY, heliHp, heliCd: Byte;
  crateAct, crateX, crateY: Byte;

  snAct:   array[0..MAX_SNIPER-1] of Byte;
  snX:     array[0..MAX_SNIPER-1] of Byte;
  snY:     array[0..MAX_SNIPER-1] of Byte;
  snCd:    array[0..MAX_SNIPER-1] of Byte;
  snFlash: array[0..MAX_SNIPER-1] of Byte;

  climberAct, climberPhase, climberX, climberY: Byte;
  climberShakes, climberLastShake, bombTimer: Byte;
  climberDir: SmallInt;

  bomberAct, bomberX, bomberY, bomberHp, bomberCd: Byte;
  bombAct: array[0..MAX_BOMB-1] of Byte;
  bombX:   array[0..MAX_BOMB-1] of Byte;
  bombY:   array[0..MAX_BOMB-1] of Byte;
  bombVy:  array[0..MAX_BOMB-1] of Byte;

  planeAct, planeX, planeY, planeHp, planeDrop: Byte;
  paraAct:  array[0..MAX_PARA-1] of Byte;
  paraX:    array[0..MAX_PARA-1] of Byte;
  paraY:    array[0..MAX_PARA-1] of Byte;
  paraReserved: array[0..MAX_PARA-1] of Byte;

  truckAct, truckX, truckHp, truckParked, truckCargo, truckCd: Byte;
  towerAct, towerX, towerHp, towerCd: Byte;

  expAct:   array[0..MAX_EXP-1] of Byte;
  expX:     array[0..MAX_EXP-1] of Byte;
  expY:     array[0..MAX_EXP-1] of Byte;
  expTimer: array[0..MAX_EXP-1] of Byte;

  pshAct:  array[0..MAX_SH-1] of Byte;
  pshX:    array[0..MAX_SH-1] of Byte;
  pshY:    array[0..MAX_SH-1] of Byte;
  pshDx:   array[0..MAX_SH-1] of SmallInt;
  pshDy:   array[0..MAX_SH-1] of SmallInt;
  pshLife: array[0..MAX_SH-1] of Byte;

  eshAct:  array[0..MAX_ES-1] of Byte;
  eshX:    array[0..MAX_ES-1] of Byte;
  eshY:    array[0..MAX_ES-1] of Byte;
  eshDx:   array[0..MAX_ES-1] of SmallInt;
  eshDy:   array[0..MAX_ES-1] of SmallInt;
  eshLife: array[0..MAX_ES-1] of Byte;

  trainAct: Byte;
  carHp:    array[0..MAX_CAR-1] of Byte;
  carArmed: array[0..MAX_CAR-1] of Byte;
  carCd:    array[0..MAX_CAR-1] of Byte;
  carSx:    array[0..MAX_CAR-1] of Byte;

{ =========================================================================
  Display List, DLI & PMG
  ========================================================================= }

procedure DlEmit(b: Byte);
begin
  dlPtr^ := b;
  Inc(dlPtr);
end;

procedure DlEmitWord(w: Word);
begin
  DlEmit(Lo(w));
  DlEmit(Hi(w));
end;

procedure BuildOneDL(dlAddr, p1Addr, p2Addr: Word; splitRow: Byte);
var
  i: Byte;
begin
  dlPtr := Pointer(dlAddr);
  DlEmit($70); DlEmit($70); DlEmit($70);   { 24 blank top lines }
  DlEmit($4F); DlEmitWord(p1Addr);         { rows 0..splitRow-1 }
  for i := 1 to splitRow - 1 do
    if (i = 45) or (i = 79) then DlEmit($8F) else DlEmit($0F);
  DlEmit($4F); DlEmitWord(p2Addr);         { rows splitRow..143 }
  for i := splitRow + 1 to 143 do
    if (i = 79) or (i = 128) then DlEmit($8F) else DlEmit($0F);
  DlEmit($90);                             { 2 blank separator lines + DLI }
  DlEmit($4E); DlEmitWord(HUD_ADDR);       { HUD 24 lines Mode E }
  for i := 1 to 23 do
    DlEmit($0E);
  DlEmit($41); DlEmitWord(dlAddr);
end;

procedure BuildDisplayList;
begin
  BuildOneDL(DL_ADDR, SCREEN_ADDR, SCREEN_P2, 102);
  BuildOneDL(DL1_ADDR, BUF1_P1, BUF1_P2, 51);
  BuildOneDL(DL2_ADDR, BUF2_P1, BUF2_P2, 102);
end;

procedure InstallDLI;
var
  dst: PByte;
  i: Byte;
begin
  dst := Pointer(DLI_ADDR);
  for i := 0 to 70 do
  begin
    dst^ := DLI_CODE[i];
    Inc(dst);
  end;
  VDSLST := DLI_ADDR;
  NMIEN_HW := $C0;
end;

procedure InitRowTable;
begin
  zpDst := Word(@ROW_ADDR[0]);
  asm {
    txa
    pha
    ldx #0
row_run:
    lda row_lo,x
    sta $E0
    lda row_hi,x
    sta $E1
    lda row_cnt,x
    sta $E6
row_next:
    ldy #0
    lda $E0
    sta ($E2),y
    iny
    lda $E1
    sta ($E2),y
    clc
    lda $E0
    adc #40
    sta $E0
    bcc row_same_page
    inc $E1
row_same_page:
    clc
    lda $E2
    adc #2
    sta $E2
    bcc row_same_table
    inc $E3
row_same_table:
    dec $E6
    bne row_next
    inx
    cpx #6
    bne row_run
    jmp row_done
row_lo:
    .byte <SCREEN_ADDR,<SCREEN_P2,<BUF1_P1,<BUF1_P2,<BUF2_P1,<BUF2_P2
row_hi:
    .byte >SCREEN_ADDR,>SCREEN_P2,>BUF1_P1,>BUF1_P2,>BUF2_P1,>BUF2_P2
row_cnt:
    .byte 102,42,51,93,102,42
row_done:
    pla
    tax
  };
end;

procedure ClearVideoRAM;
begin
  FillChar(Pointer(SCREEN_ADDR), 102 * 40, 0);
  FillChar(Pointer(SCREEN_P2), 42 * 40, 0);
  FillChar(Pointer(BUF1_P1), 51 * 40, 0);
  FillChar(Pointer(BUF1_P2), 93 * 40, 0);
  FillChar(Pointer(BUF2_P1), 102 * 40, 0);
  FillChar(Pointer(BUF2_P2), 42 * 40, 0);
  FillChar(Pointer(HUD_ADDR), 24 * 40, 0);
end;

procedure InitPMG;
begin
  FillChar(Pointer(PMG_BASE), $0800, 0);
  pmbase := Hi(PMG_BASE);
  gractl := 3;
  pcolr0 := $1E;    { bright gold crosshair }
  pcolr1 := $0E;
  pcolr2 := $0E;
  sizep1 := 0;
  sizep2 := 0;
  sizep0 := 0;
  color3 := $3C;     { GTIA fifth player, common tracer colour }
  Poke($D00C, 0);
  FillChar(@oldShotY, 4, 0);
  gprior := $11;    { players above playfield }
  prevP0Y := 0;
  prevP3Y := 0;
  sizep3 := 0;
  pcolr3 := $2E;
  markY[0] := 0; markY[1] := 0;
end;

procedure CombatPMG;
const
  Sparks: array[0..26] of Byte = (
    $00,$24,$18,$7E,$FF,$7E,$18,$24,$00,
    $42,$00,$24,$18,$3C,$18,$24,$00,$42,
    $81,$24,$42,$18,$24,$18,$42,$24,$81);
begin
  { P3 follows the same display flip as the gun. Clear the old
    nine rows before changing its position, including on restart. }
  asm {
    lda #0
    sta $D003
    ldy prevP3Y
    .rept 9
      sta $9F00+#,y
    .endr
    txa
    pha
    lda pFire
    cmp #3
    bcc damage_fx
    ldx #0
    cmp #4
    bcs bright_fx
    ldx #9
bright_fx:
    lda #$2E
    sta $D015
    lda pGunX
    clc
    adc #45
    sta $D003
    lda pGunY
    clc
    adc #28
    jmp paint_fx
damage_fx:
    lda pFlash
    beq end_fx
    ldx #18
    lda #$3A
    sta $D015
    lda pWx
    and #$FC
    clc
    adc #51
    sta $D003
    lda #134
paint_fx:
    sta prevP3Y
    tay
    .rept 9
      lda adr.Sparks+#,x
      sta $9F00+#,y
    .endr
end_fx:
    pla
    tax
  };
end;

procedure UpdateCrosshairPMG;
const
  missileBits: array[0..3] of Byte = ($03,$0C,$30,$C0);
begin
  { M0..M3 share a byte per scanline. Clear ALL old lines first,
    then OR pairs, including when shots cross or fly side by side. }
  asm {
    txa
    pha
    ldx #3
    lda #0
erase_m:
    ldy adr.oldShotY,x
    sta $9B00,y
    sta $9B01,y
    sta $9B02,y
    sta $D004,x
    sta adr.oldShotY,x
    dex
    bpl erase_m
    ldx #3
draw_m:
    lda adr.pEshAct,x
    beq next_m
    lda adr.pEshX,x
    clc
    adc #48
    sta $D004,x
    lda adr.pEshY,x
    clc
    adc #31
    sta adr.oldShotY,x
    tay
    .rept 3
      lda adr.missileBits,x
      ora $9B00+#,y
      sta $9B00+#,y
    .endr
next_m:
    dex
    bpl draw_m
    pla
    tax
  };
  CombatPMG;
  { P0 retains its nine rows until the vertical position changes. }
  asm {
    lda pHpos0
    sta $D000
    lda pCy
    clc
    adc #28
    ldy prevP0Y
    cmp prevP0Y
    beq cursor_same
    sta prevP0Y
    lda #0
    .rept 9
      sta PMG_BASE+$400+#,y
    .endr
    ldy prevP0Y
    .rept 9
      lda adr.CROSS+#
      sta PMG_BASE+$400+#,y
    .endr
cursor_same:
  };
  { P1 and P2 identify active firing windows. Clear the old three
    lines before moving a marker or retiring its sniper. }
  asm {
    txa
    pha
    ldx #1
mark_next:
    lda #0
    sta $D001,x
    ldy adr.markY,x
    bne mark_clear
    jmp mark_test
mark_clear:
    cpx #0
    beq mark_clear1
    sta $9E00,y
    sta $9E01,y
    sta $9E02,y
    jmp mark_test
mark_clear1:
    sta $9D00,y
    sta $9D01,y
    sta $9D02,y
mark_test:
    sta adr.markY,x
    lda adr.pSnAct,x
    beq mark_end
    lda adr.pSnX,x
    clc
    adc #48
    sta $D001,x
    lda adr.pSnY,x
    clc
    adc #21
    sta adr.markY,x
    tay
    lda #$42
    cpx #0
    beq mark_one
    sta $9E00,y
    lda #$24
    sta $9E01,y
    lda #$18
    sta $9E02,y
    jmp mark_end
mark_one:
    sta $9D00,y
    lda #$24
    sta $9D01,y
    lda #$18
    sta $9D02,y
mark_end:
    dex
    bpl mark_next
    pla
    tax
  };
end;

{ Copy what PMG shows, so the game may go on while the frame waits. }
procedure SnapshotPMG;
begin
  if gameState = ST_OVER then pHpos0 := 0 else pHpos0 := cx + 45;
  asm {
    .rept 4
      lda adr.eshAct+#
      sta adr.pEshAct+#
      lda adr.eshX+#
      sta adr.pEshX+#
      lda adr.eshY+#
      sta adr.pEshY+#
    .endr
    .rept 2
      lda adr.snAct+#
      sta adr.pSnAct+#
      lda adr.snX+#
      sta adr.pSnX+#
      lda adr.snY+#
      sta adr.pSnY+#
    .endr
    lda cy
    sta pCy
    lda fireCool
    sta pFire
    lda flashTimer
    sta pFlash
    lda wx
    sta pWx
    lda adr.gunX+7
    sta pGunX
    lda adr.gunY+7
    sta pGunY
  };
end;

{ Take the machine over from the OS and use the RAM under its ROM.
  The VBI keeps the clock, shadows, joystick and key latch the game
  reads, and shows a finished buffer at most every second VBL. }
procedure InstallKernel;
begin
  readyBuf := $FF;
  lastFlip := 0;
  lastKey := $FF;
  panoNow := 0;
  Poke($0244, 1);          { RESET restarts the machine, the OS RAM is gone }
  asm {
    lda #0
    sta $D40E
    sei
    sta $D20E
    tay
ker_font1:
    lda FONT_PAGE,y
    sta $0700,y
    iny
    bne ker_font1
    lda #$FE
    sta $D301
ker_font2:
    lda $0700,y
    sta FONT_PAGE,y
    iny
    bne ker_font2
    lda #<PANO_LOAD
    sta $E0
    lda #>PANO_LOAD
    sta $E1
    lda #<PANO_B
    sta $E2
    lda #>PANO_B
    sta $E3
ker_pano:
    lda ($E0),y
    sta ($E2),y
    iny
    bne ker_pano
    inc $E1
    inc $E3
    lda $E1
    cmp #>PANO_LOAD+20
    bne ker_pano
    lda #<ker_nmi
    sta $FFFA
    lda #>ker_nmi
    sta $FFFB
    lda #<ker_irq
    sta $FFFE
    lda #>ker_irq
    sta $FFFF
    lda #$40
    sta $D40E
    jmp ker_done

ker_nmi:
    bit $D40F
    bpl ker_vbi
    jmp ($0200)
ker_vbi:
    pha
    txa
    pha
    tya
    pha
    cld
    sta $D40F
    inc $14
    bne ker_clock
    inc $13
    bne ker_clock
    inc $12
ker_clock:
    ldy readyBuf
    bmi ker_shadow
    lda $14
    sec
    sbc lastFlip
    cmp #2
    bcc ker_shadow
    lda $14
    sta lastFlip
    lda ker_dl_lo,y
    sta $0230
    lda ker_dl_hi,y
    sta $0231
    jsr UPDATECROSSHAIRPMG
    lda #$FF
    sta readyBuf
ker_shadow:
    lda $0230
    sta $D402
    lda $0231
    sta $D403
    lda $022F
    sta $D400
    lda $026F
    sta $D01B
    ldx #8
ker_colour:
    lda $02C0,x
    sta $D012,x
    dex
    bpl ker_colour
    lda $D300
    and #15
    sta $0278
    lda $D010
    sta $0284
    lda $D20F
    and #4
    beq ker_key
    lda #$FF
    bne ker_key_new
ker_key:
    lda $D209
    cmp lastKey
    beq ker_exit
    sta $02FC
ker_key_new:
    sta lastKey
ker_exit:
    pla
    tay
    pla
    tax
    pla
ker_irq:
    rti
ker_dl_lo:
    .byte <DL_ADDR,<DL1_ADDR,<DL2_ADDR
ker_dl_hi:
    .byte >DL_ADDR,>DL1_ADDR,>DL2_ADDR
ker_done:
  };
end;


{ =========================================================================
  Fast 6502 ASM 1bpp Rendering + Dirty-Rect Restore
  ========================================================================= }

procedure FastFillN(dst: Word; n, val: Byte);
begin
  if n = 0 then Exit;
  zpDst := dst;
  zpCnt := n - 1;
  zpVal := val;
  asm {
    lda $E7
    ldy $E6
ffl_lp:
    sta ($E2),y
    dey
    bpl ffl_lp
  };
end;

procedure AddDirty(xb, yb, wb, hb: Byte);
begin
  if (xb >= SCR_WB) or (yb >= SCR_H) or (wb = 0) or (hb = 0) then Exit;
  asm {
    ldy curBuf
    lda adr.dirtyCnt,y
    cmp #MAX_DIRTY
    bcc dirty_room
    lda #$FF
    sta adr.bufScrollX,y
    jmp dirty_done
dirty_room:
    adc dirtyOff
    pha
    lda adr.dirtyCnt,y
    clc
    adc #1
    sta adr.dirtyCnt,y
    pla
    tay
    lda xb
    sta adr.dirtyX,y
    lda yb
    sta adr.dirtyY,y
    sec
    lda #SCR_WB
    sbc xb
    cmp wb
    bcc dirty_width
    lda wb
dirty_width:
    sta adr.dirtyW,y
    sec
    lda #SCR_H
    sbc yb
    cmp hb
    bcc dirty_height
    lda hb
dirty_height:
    sta adr.dirtyH,y
dirty_done:
  };
end;

procedure RestoreRect(xb, yb, wb, hb: Byte; skipSky: Boolean);
var
  rowLimit, lastByte, skyX, splitY, splitGap: Byte;
  blackRows, hasHorizon: Byte;
begin
  { Walker always spans rows 81..128. Restore six columns using
    absolute indexed stores. Y indexes screen bytes, X indexes Berlin.
    During transitions the generic path skips the outgoing sky. }
  if (xb <> 0) and (yb = 81) and (hb = 48) and (wb = 6) and (not skipSky) then
  begin
    asm {
      txa
      pha
      lda xb
      clc
      adc #5
      tay
      clc
      adc scrollX
      tax
      lda curBuf
      bne body_not_first
      jmp body_first
body_not_first:
      lsr
      bne body_third
      jmp body_other
body_third:
      .rept 17
        lda adr.BG_BERLIN_DATA+64*(63+#),x
        sta BUF2_P1+40*(81+#),y
      .endr
      lda #0
      .rept 4
        sta BUF2_P1+40*(98+#),y
      .endr
      .rept 27
        sta BUF2_P2+40*#,y
      .endr
      dex
      dey
      cpy xb
      bcc body_finish2
      jmp body_third
body_finish2:
      jmp body_done
body_first:
      .rept 17
        lda adr.BG_BERLIN_DATA+64*(63+#),x
        sta $A000+40*(81+#),y
      .endr
      lda #0
      .rept 4
        sta $A000+40*(98+#),y
      .endr
      .rept 26
        sta $B000+40*#,y
      .endr
      lda #0
      sta $B000+40*26,y
      dex
      dey
      cpy xb
      bcc body_finish0
      jmp body_first
body_finish0:
      jmp body_done
body_other:
      .rept 17
        lda adr.BG_BERLIN_DATA+64*(63+#),x
        sta $1000+40*(30+#),y
      .endr
      lda #0
      .rept 30
        sta $1000+40*(47+#),y
      .endr
      lda #0
      sta $1000+40*77,y
      dex
      dey
      cpy xb
      bcc body_done
      jmp body_other
body_done:
      pla
      tax
    };
    Exit;
  end;
  { Most ground actors occupy only the black band and the horizon. Once
    below row 102, both buffers have consecutive 40-byte scan lines. }
  rowLimit := yb + hb;
  if (yb >= 102) and (rowLimit <= GY + 1) then
  begin
    zpDst := ROW_ADDR[bufOff + yb] + xb;
    lastByte := wb - 1;
    blackRows := hb;
    hasHorizon := 0;
    if rowLimit = GY + 1 then
    begin
      Dec(blackRows);
      hasHorizon := 1;
    end;
    asm {
      txa
      pha
      ldx blackRows
      beq restore_fast_horizon
restore_fast_row:
      ldy lastByte
      lda #0
restore_fast_byte:
      sta ($E2),y
      dey
      bpl restore_fast_byte
      clc
      lda $E2
      adc #40
      sta $E2
      bcc restore_fast_next
      inc $E3
restore_fast_next:
      dex
      bne restore_fast_row
restore_fast_horizon:
      lda hasHorizon
      beq restore_fast_done
      lda #0
      ldy lastByte
restore_fast_horizon_byte:
      sta ($E2),y
      dey
      bpl restore_fast_horizon_byte
restore_fast_done:
      pla
      tax
    };
    Exit;
  end;
  { A rectangle entirely inside the skyline has no fill transitions. }
  if (yb >= BG_TOP_Y) and (rowLimit <= BG_TOP_Y + BG_H) then
  begin
    if skipSky then Exit;
    zpDst := ROW_ADDR[bufOff + yb] + xb;
    lastByte := wb - 1;
    skyX := (scrollX + xb) and 63;
    if curBuf = 1 then splitY := 51 else splitY := $FF;
    asm {
      lda yb
      sec
      sbc #BG_TOP_Y
      lsr
      ror $E0
      lsr
      ror $E0
      sta $E1
      lda $E0
      and #$C0
      clc
      adc #<adr.BG_BERLIN_DATA
      sta $E0
      lda $E1
      adc #>adr.BG_BERLIN_DATA
      sta $E1
      clc
      lda $E0
      adc skyX
      sta $E0
      bcc restore_fast_sky_setup
      inc $E1
restore_fast_sky_setup:
      txa
      pha
      ldx hb
restore_fast_sky_row:
      ldy lastByte
restore_fast_sky_byte:
      lda ($E0),y
      sta ($E2),y
      dey
      bpl restore_fast_sky_byte
      dex
      beq restore_fast_sky_done
      clc
      lda $E0
      adc #64
      sta $E0
      bcc restore_fast_sky_src_ok
      inc $E1
restore_fast_sky_src_ok:
      clc
      lda $E2
      adc #40
      sta $E2
      bcc restore_fast_sky_dst_ok
      inc $E3
restore_fast_sky_dst_ok:
      inc yb
      lda yb
      cmp splitY
      bne restore_fast_sky_row
      clc
      lda $E2
      adc #8
      sta $E2
      bcc restore_fast_sky_row
      inc $E3
      jmp restore_fast_sky_row
restore_fast_sky_done:
      pla
      tax
    };
    Exit;
  end;
  zpDst := ROW_ADDR[bufOff + yb] + xb;
  if curBuf <> 1 then begin splitY := 102; splitGap := 16; end
  else begin splitY := 51; splitGap := 8; end;
  lastByte := wb - 1;
  skyX := (scrollX + xb) and 63;
  asm {
    ; Every wave uses offsets 0, 8, 16 or 24, and rectangles are
    ; clipped to 40 columns. Therefore no panorama row can wrap.
    ; Calculate the first source row once, then advance by 64 bytes.
    lda yb
    sec
    sbc #BG_TOP_Y
    bcs restore_source_y
    lda #0
restore_source_y:
    lsr
    ror $E0
    lsr
    ror $E0
    sta $E1
    lda $E0
    and #$C0
    clc
    adc #<adr.BG_BERLIN_DATA
    sta $E0
    lda $E1
    adc #>adr.BG_BERLIN_DATA
    sta $E1
    clc
    lda $E0
    adc skyX
    sta $E0
    bcc restore_row
    inc $E1
restore_row:
    lda yb
    cmp #BG_TOP_Y
    bcc restore_black
    cmp #BG_TOP_Y+BG_H
    bcc restore_sky
    ; Hide WSYNC variance in a blank guard row after the road DLI.
    cmp #GY+2
    bcc restore_black
    lda #$FF
    bne restore_fill
restore_black:
    lda #0
restore_fill:
    ldy lastByte
restore_fill_byte:
    sta ($E2),y
    dey
    bpl restore_fill_byte
    jmp restore_next
restore_sky:
    lda skipSky
    bne restore_next
    ldy lastByte
restore_copy_byte:
    lda ($E0),y
    sta ($E2),y
    dey
    bpl restore_copy_byte
    clc
    lda $E0
    adc #64
    sta $E0
    bcc restore_next
    inc $E1
restore_next:
    inc yb
    lda yb
    cmp rowLimit
    beq restore_done
    ; Rows are 40 bytes apart except at the ANTIC 4K split.
    clc
    lda $E2
    adc #40
    sta $E2
    bcc restore_stride_ok
    inc $E3
restore_stride_ok:
    lda yb
    cmp splitY
    bne restore_row
    clc
    lda $E2
    adc splitGap
    sta $E2
    bcc restore_gap_carry
    inc $E3
restore_gap_carry:
    lda curBuf
    lsr
    beq restore_again
    ; Buffer 2 continues at $D800, above the I/O area.
    clc
    lda $E3
    adc #8
    sta $E3
restore_again:
    jmp restore_row
restore_done:
  };
end;

procedure DrawBackground;
var
  i, idx: Byte;
  moved: Boolean;
begin
  moved := bufScrollX[curBuf] <> scrollX;
  if bufScrollX[curBuf] = $FF then
    RestoreRect(0, 0, SCR_WB, SCR_H, False)
  else
  begin
    if dirtyCnt[curBuf] > 0 then
      for i := 0 to dirtyCnt[curBuf] - 1 do
      begin
        idx := dirtyOff + i;
        RestoreRect(dirtyX[idx], dirtyY[idx], dirtyW[idx], dirtyH[idx], moved);
      end;
    if moved then RestoreRect(0, BG_TOP_Y, SCR_WB, BG_H, False);
  end;

  if moved then
    FastFillN(ROW_ADDR[bufOff + GY + 6], SCR_WB, $FF);
  { All four screens advance in multiples of eight bytes. Restore
    lane markings after objects have been erased from the road. }
  asm {
    lda curBuf
    beq lane_first
    lsr
    beq lane_second
    lda #0
    .rept 10
      sta BUF2_P2+32*40+4*#
    .endr
    jmp lane_done
lane_first:
    .rept 10
      sta $B000+32*40+4*#
    .endr
    jmp lane_done
lane_second:
    lda #0
    .rept 10
      sta $1000+83*40+4*#
    .endr
lane_done:
  };
  bufScrollX[curBuf] := scrollX;
  dirtyCnt[curBuf] := 0;
end;

procedure BlitMasked(xByte, topY, wb, h: Byte; dataPtr, maskPtr: PByte);
var
  rows, lastByte: Byte;

begin
  if (wb > 7) or (xByte >= SCR_WB) or (topY >= SCR_H) or (wb = 0) or (h = 0) then Exit;
  rows := SCR_H - topY;
  if rows > h then rows := h;
  lastByte := SCR_WB - xByte;
  if lastByte > wb then lastByte := wb;
  AddDirty(xByte, topY, lastByte, rows);
  zpSrc := Word(dataPtr);
  zpMsk := Word(maskPtr);
  zpDst := ROW_ADDR[bufOff + topY] + xByte;
  { Y advances through the packed sprite. Adjust only the destination
    base between rows. The longest sprite (Walker) needs a page carry.
    Enter the unrolled loop at the first visible byte, even when clipped. }
  asm {
    txa
    pha
    lda #40
    sec
    sbc wb
    sta $E6
    lda wb
    sec
    sbc lastByte
    sta $E7
    ldx lastByte
    lda blit_offsets-1,x
    sta blit_jump+1
    lda #102
    ldx curBuf
    dex
    bne blit_split
    lda #51
blit_split:
    sec
    sbc topY
    sta topY
    ldx rows
    ldy #0
blit_enter:
    clv
blit_jump:
    bvc blit_7
blit_7:
    lda ($E2),y
    and ($E4),y
    ora ($E0),y
    sta ($E2),y
    iny
blit_6:
    lda ($E2),y
    and ($E4),y
    ora ($E0),y
    sta ($E2),y
    iny
blit_5:
    lda ($E2),y
    and ($E4),y
    ora ($E0),y
    sta ($E2),y
    iny
blit_4:
    lda ($E2),y
    and ($E4),y
    ora ($E0),y
    sta ($E2),y
    iny
blit_3:
    lda ($E2),y
    and ($E4),y
    ora ($E0),y
    sta ($E2),y
    iny
blit_2:
    lda ($E2),y
    and ($E4),y
    ora ($E0),y
    sta ($E2),y
    iny
blit_1:
    lda ($E2),y
    and ($E4),y
    ora ($E0),y
    sta ($E2),y
    iny
    dex
    beq blit_done
    clc
    lda $E2
    adc $E6
    sta $E2
    bcc blit_stride_ok
    inc $E3
blit_stride_ok:
    dec topY
    bne blit_skip
    lda curBuf
    cmp #1
    bne blit_gap16
    lda #8
    bne blit_gap
blit_gap16:
    lda #16
blit_gap:
    clc
    adc $E2
    sta $E2
    bcc blit_gap_carry
    inc $E3
blit_gap_carry:
    lda curBuf
    lsr
    beq blit_skip
    ; Buffer 2 continues at $D800, above the I/O area.
    clc
    lda $E3
    adc #8
    sta $E3
blit_skip:
    lda $E7
    beq blit_check
    tya
    clc
    adc $E7
    tay
blit_check:
    ; Rebase all three pointers before a row could wrap Y.
    cpy #250
    bcs blit_rebase
    jmp blit_enter
blit_rebase:
    tya
    clc
    adc $E0
    sta $E0
    bcc blit_src_ok
    inc $E1
blit_src_ok:
    tya
    clc
    adc $E4
    sta $E4
    bcc blit_mask_ok
    inc $E5
blit_mask_ok:
    tya
    clc
    adc $E2
    sta $E2
    bcc blit_dst_ok
    inc $E3
blit_dst_ok:
    ldy #0
    jmp blit_enter
blit_offsets:
    .byte blit_1-blit_7,blit_2-blit_7,blit_3-blit_7,blit_4-blit_7,blit_5-blit_7,blit_6-blit_7,0
blit_done:
    pla
    tax
  };
end;

procedure PlotPixel(x, y, col: Byte);
const
  PixelKeep: array[0..3] of Byte = ($3F, $CF, $F3, $FC);
  PixelInk: array[0..15] of Byte = (
    $00,$00,$00,$00, $40,$10,$04,$01, $80,$20,$08,$02, $C0,$30,$0C,$03
  );
begin
  if (x >= SCR_W) or (y >= SCR_H) then Exit;
  zpDst := ROW_ADDR[bufOff + y];
  asm {
    lda x
    lsr
    lsr
    sta $E6
    lda x
    and #3
    tay
    lda adr.PixelKeep,y
    sta $E7
    tya
    sta $E0
    lda col
    asl
    asl
    ora $E0
    tay
    lda adr.PixelInk,y
    ldy $E6
    sta $E0
    lda ($E2),y
    and $E7
    ora $E0
    sta ($E2),y
  };
end;

procedure AimGun;
var
  i: Byte;
  dx, dy, fx, fy, ox, oy: SmallInt;
  cab: Byte;
begin
  { The cab is blitted on byte columns. Mount the gun on the drawn cab,
    not on wx, or the barrel slides in and out on every step. }
  cab := wx and $FC;
  if (gunPrevWX <> cab) or (gunPrevCX <> cx) or (gunPrevCY <> cy) or (gunPrevDrop <> cabDrop) then
  begin
    gunPrevWX := cab;
    gunPrevDrop := cabDrop;
    gunPrevCX := cx;
    gunPrevCY := cy;
    ox := cab + 9;
    oy := GY - 29 + cabDrop;
    dx := SmallInt(cx) - ox;
    dy := SmallInt(cy) - oy;
    while (dx > 20) or (dx < -20) or (dy > 20) or (dy < -20) do
    begin
      if dx < 0 then dx := -((-dx) shr 1) else dx := dx shr 1;
      if dy < 0 then dy := -((-dy) shr 1) else dy := dy shr 1;
    end;
    fx := ox shl 4;
    fy := oy shl 4;
    for i := 0 to 7 do
    begin
      fx := fx + dx;
      fy := fy + dy;
      gunX[i] := Byte(fx shr 4);
      gunY[i] := Byte(fy shr 4);
    end;
  end;
end;

procedure DrawWalkerGun;
const
  GunInk: array[0..3] of Byte = ($C0, $30, $0C, $03);
begin
  AimGun;
  { All points are inside the playfield, and y*2 fits in a byte. }
  zpMsk := Word(@ROW_ADDR[bufOff]);
  asm {
    ; Mad-Pascal uses X as its expression-stack pointer.
    txa
    pha
    ldx #0
gun_plot_loop:
    lda adr.gunY,x
    asl
    tay
    lda ($E4),y
    sta $E2
    iny
    lda ($E4),y
    sta $E3
    lda adr.gunX,x
    lsr
    lsr
    clc
    adc $E2
    sta $E2
    bcc gun_plot_address_ok
    inc $E3
gun_plot_address_ok:
    lda adr.gunX,x
    and #3
    tay
    lda adr.GunInk,y
    ldy #0
    ora ($E2),y
    sta ($E2),y
    inx
    cpx #8
    bne gun_plot_loop
    pla
    tax
  };
  if (gunX[7] shr 2) < (wx shr 2) then
    AddDirty((wx shr 2) - 1, GY - 40, 1, 22);
end;

procedure DrawSniperWindow(sx, sy, flash: Byte);
var
  xb, splitGap: Byte;
begin
  { SpawnWave places snipers on aligned, fully visible windows. }
  xb := sx shr 2;
  if flash = 0 then AddDirty(xb, sy - 6, 2, 11)
  else AddDirty(xb, sy - 6, 3, 11);
  { SpawnWave uses y=54 or y=68. Only the y=54 window in buffer 1
    crosses the row-51 gap. The recess is black, so masked sprite data
    can be written directly after clearing the first row. }
  splitGap := 0;
  if (curBuf = 1) and (sy = 54) then splitGap := 8;
  zpDst := ROW_ADDR[bufOff + sy - 6] + xb;
  asm {
    txa
    pha
    ldy #0
    lda #0
    sta ($E2),y
    iny
    sta ($E2),y
    clc
    lda $E2
    adc #40
    sta $E2
    bcc sn_first_row_done
    inc $E3
sn_first_row_done:
    ldx #0
sn_window_row:
    ldy #0
    lda adr.SPR_SOL_0_D,x
    sta ($E2),y
    inx
    iny
    lda adr.SPR_SOL_0_D,x
    sta ($E2),y
    inx
    clc
    lda $E2
    adc #40
    sta $E2
    bcc sn_stride_done
    inc $E3
sn_stride_done:
    cpx #4
    bne sn_split_done
    clc
    lda $E2
    adc splitGap
    sta $E2
    bcc sn_split_done
    inc $E3
sn_split_done:
    cpx #18
    bne sn_window_row
    ldy #0
    lda #$AA
    sta ($E2),y
    iny
    sta ($E2),y
    pla
    tax
  };
  { Window sill + rifle barrel + muzzle flash }
  zpSrc := ROW_ADDR[bufOff + sy - 2] + xb + 1;
  asm {
    ldy #0
    lda ($E0),y
    ora #$0F
    sta ($E0),y
  };
  if flash > 0 then
  begin
    zpDst := ROW_ADDR[bufOff + sy - 3] + xb + 2;
    asm {
      ldy #0
      lda ($E2),y
      ora #$C0
      sta ($E2),y
      iny
      lda ($E0),y
      ora #$30
      sta ($E0),y
    };
  end;
end;

{ Double-size caption, 12 cells of the OS ROM font. Bytes are the low
  halves of glyph addresses in page $E1 (A..Z), 0 skips a cell. All rows
  used are above the ANTIC split, so they are 40 bytes apart. }
procedure DrawCaption(ofs, y: Byte);
const
  Wide: array[0..15] of Byte = (
    $00,$03,$0C,$0F,$30,$33,$3C,$3F,$C0,$C3,$CC,$CF,$F0,$F3,$FC,$FF);
  Caption: array[0..35] of Byte = (   { STAGE CLEAR, GAME OVER, PRESS RETURN }
    $98,$A0,$08,$38,$28,$00,$18,$60,$28,$08,$90,$00,
    $00,$38,$08,$68,$28,$00,$78,$B0,$28,$90,$00,$00,
    $80,$90,$28,$98,$98,$00,$90,$28,$A0,$A8,$90,$70);
begin
  zpDst := ROW_ADDR[bufOff + y] + 8;
  asm {
    txa
    pha
    lda #$E1
    sta $E1
    lda #12
    sta $E6
cap_next:
    ldx ofs
    lda adr.Caption,x
    beq cap_skip
    sta $E0
    lda $E2
    sta $E4
    lda $E3
    sta $E5
    lda #0
    sta $E7
cap_row:
    lda $E7
    lsr
    tay
    lda ($E0),y
    pha
    lsr
    lsr
    lsr
    lsr
    tax
    lda adr.Wide,x
    ldy #0
    sta ($E4),y
    pla
    and #15
    tax
    lda adr.Wide,x
    iny
    sta ($E4),y
    clc
    lda $E4
    adc #40
    sta $E4
    bcc cap_same_page
    inc $E5
cap_same_page:
    inc $E7
    lda $E7
    cmp #16
    bne cap_row
cap_skip:
    inc ofs
    inc $E2
    inc $E2
    dec $E6
    bne cap_next
    pla
    tax
  };
end;

procedure DrawEntities;
const
  ShotInk: array[0..3] of Byte = ($F0, $3C, $0F, $03);
var
  i, wf, sxb, r: Byte;
  ry: SmallInt;
begin
  { Window snipers (drawn on ruins background before foreground entities) }
  for i := 0 to MAX_SNIPER - 1 do
    if snAct[i] <> 0 then
      DrawSniperWindow(snX[i], snY[i], snFlash[i]);

  { Gun Tower }
  if towerAct <> 0 then
    BlitMasked(towerX shr 2, GY - TOWER_H + 1, TOWER_WB, TOWER_H,
               @SPR_TOWER_D[0], @SPR_TOWER_M[0]);

  { Mines }
  for i := 0 to MAX_MINE - 1 do
    if mineAct[i] <> 0 then
      BlitMasked(mineX[i] shr 2, GY - MINE_H + 1, MINE_WB, MINE_H,
                 @SPR_MINE_D[0], @SPR_MINE_M[0]);

  { Supply crate }
  if crateAct <> 0 then
    BlitMasked(crateX shr 2, crateY - CRATE_H, CRATE_WB, CRATE_H,
               @SPR_CRATE_D[0], @SPR_CRATE_M[0]);

  { Plane }
  if planeAct <> 0 then
  begin
    if (frameCnt and 2) = 0 then
      BlitMasked(planeX shr 2, planeY, PLANE_WB, PLANE_H, @SPR_PLANE_0_D[0], @SPR_PLANE_0_M[0])
    else
      BlitMasked(planeX shr 2, planeY, PLANE_WB, PLANE_H, @SPR_PLANE_1_D[0], @SPR_PLANE_1_M[0]);
  end;

  { Bomber }
  if bomberAct <> 0 then
  begin
    if (frameCnt and 2) = 0 then
      BlitMasked(bomberX shr 2, bomberY, BOMBER_WB, BOMBER_H, @SPR_BOMBER_0_D[0], @SPR_BOMBER_0_M[0])
    else
      BlitMasked(bomberX shr 2, bomberY, BOMBER_WB, BOMBER_H, @SPR_BOMBER_1_D[0], @SPR_BOMBER_1_M[0]);
  end;

  { Paratroopers }
  for i := 0 to MAX_PARA - 1 do
    if paraAct[i] <> 0 then
    begin
      if ((frameCnt + i * 4) and 8) = 0 then
        BlitMasked(paraX[i] shr 2, paraY[i], PARA_WB, PARA_H, @SPR_PARA_0_D[0], @SPR_PARA_0_M[0])
      else
        BlitMasked(paraX[i] shr 2, paraY[i], PARA_WB, PARA_H, @SPR_PARA_1_D[0], @SPR_PARA_1_M[0]);
    end;

  { Helicopter }
  if heliAct <> 0 then
  begin
    if (frameCnt and 4) = 0 then
      BlitMasked(heliX shr 2, heliY, HELI_WB, HELI_H, @SPR_HELI_0_D[0], @SPR_HELI_0_M[0])
    else
      BlitMasked(heliX shr 2, heliY, HELI_WB, HELI_H, @SPR_HELI_1_D[0], @SPR_HELI_1_M[0]);
  end;

  { Truck }
  if truckAct <> 0 then
    BlitMasked(truckX shr 2, GY - TRUCK_H + 1, TRUCK_WB, TRUCK_H,
               @SPR_TRUCK_D[0], @SPR_TRUCK_M[0]);

  { Tanks }
  for i := 0 to MAX_TANK - 1 do
    if tankAct[i] <> 0 then
      BlitMasked(tankX[i] shr 2, GY - TANK_H + 1, TANK_WB, TANK_H,
                 @SPR_TANK_D[0], @SPR_TANK_M[0]);

  { Infantry }
  for i := 0 to MAX_SOL - 1 do
    if solAct[i] <> 0 then
    begin
      if ((frameCnt + i) and 4) = 0 then
        BlitMasked(solX[i] shr 2, GY - SOL_H + 1, SOL_WB, SOL_H,
                   @SPR_SOL_0_D[0], @SPR_SOL_0_M[0])
      else
        BlitMasked(solX[i] shr 2, GY - SOL_H + 1, SOL_WB, SOL_H,
                   @SPR_SOL_1_D[0], @SPR_SOL_1_M[0]);
    end;

  { Armored Train Boss (5 cars) }
  if trainAct <> 0 then
  begin
    for i := 0 to MAX_CAR - 1 do
      if carHp[i] > 0 then
      begin
        sxb := carSx[i] shr 2;
        if sxb < SCR_WB then
          BlitMasked(sxb, GY - CAR_H + 1, CAR_WB, CAR_H,
                     @SPR_CAR_D[0], @SPR_CAR_M[0]);
        if (carArmed[i] <> 0) and (carSx[i] < SCR_W - 8) then
        begin
          AddDirty((carSx[i] + 8) shr 2, GY - CAR_H - 1, 1, 1);
          PlotPixel(carSx[i] + 8, GY - CAR_H - 1, 3);
        end;
      end;
  end;

  { Walker body }
  sxb := wx shr 2;
  cabDrop := 0;
  if (gameState = ST_OVER) and (overTimer < WRECK_TICK) then
    BlitMasked(sxb, 105, 6, 24, @SPR_WALKER_0_D[144], @SPR_WALKER_0_M[144])
  else if walkMoved = 0 then
    BlitMasked(sxb, 81, 6, 48, @SPR_WALKER_0_D[0], @SPR_WALKER_0_M[0])
  else
  begin
    wf := walkerFrame and 7;
    { Lower the cab one line during weight transfer. }
    r := Byte((wf and 2) shr 1);
    cabDrop := r;
    BlitMasked(sxb, 81+r, 6, 24-r, @SPR_WALKER_0_D[0], @SPR_WALKER_0_M[0]);
    if (wf and 1) = 0 then r := 0 else r := 144;
    case wf shr 1 of
      0: BlitMasked(sxb, 105, 6, 24, @SPR_WALKER_1_D[r], @SPR_WALKER_1_M[r]);
      1: BlitMasked(sxb, 105, 6, 24, @SPR_WALKER_2_D[r], @SPR_WALKER_2_M[r]);
      2: BlitMasked(sxb, 105, 6, 24, @SPR_WALKER_3_D[r], @SPR_WALKER_3_M[r]);
      3: BlitMasked(sxb, 105, 6, 24, @SPR_WALKER_4_D[r], @SPR_WALKER_4_M[r]);
    end;
  end;
  if (gameState <> ST_OVER) or (overTimer >= WRECK_TICK) then DrawWalkerGun;

  { Climber & rope + attached bomb }
  if climberAct <> 0 then
  begin
    if climberPhase = 1 then
    begin
      AddDirty((wx + 12) shr 2, GY - 34, 1, 26);
      ry := SmallInt(GY - 34);
      while ry < SmallInt(climberY + 4) do
      begin
        PlotPixel(wx + 12, Byte(ry), 3);
        Inc(ry, 2);
      end;
    end;
    BlitMasked(climberX shr 2, climberY, SOL_WB, SOL_H, @SPR_SOL_FLIP_D[0], @SPR_SOL_FLIP_M[0]);
  end;

  if bombTimer > 0 then
  begin
    AddDirty((wx + 11) shr 2, GY - 34, 2, 2);
    r := 2;
    if (frameCnt and 8) = 0 then r := 3;
    PlotPixel(wx + 11, GY - 34, r);
    PlotPixel(wx + 12, GY - 34, r);
    PlotPixel(wx + 11, GY - 33, r);
    PlotPixel(wx + 12, GY - 33, r);
  end;

  { Falling bomber bombs }
  for i := 0 to MAX_BOMB - 1 do
    if bombAct[i] <> 0 then
    begin
      AddDirty(bombX[i] shr 2, bombY[i], 1, 3);
      PlotPixel(bombX[i], bombY[i], 2);
      PlotPixel(bombX[i], bombY[i] + 1, 3);
      PlotPixel(bombX[i], bombY[i] + 2, 1);
    end;

  { Animated sprite explosions }
  for i := 0 to MAX_EXP - 1 do
    if expAct[i] <> 0 then
    begin
      case Byte((expTimer[i]-1) shr 1) of
        5: BlitMasked(expX[i] shr 2, expY[i], EXP_WB, EXP_H, @SPR_EXP_0_D[0], @SPR_EXP_0_M[0]);
        4: BlitMasked(expX[i] shr 2, expY[i], EXP_WB, EXP_H, @SPR_EXP_1_D[0], @SPR_EXP_1_M[0]);
        3: BlitMasked(expX[i] shr 2, expY[i], EXP_WB, EXP_H, @SPR_EXP_2_D[0], @SPR_EXP_2_M[0]);
        2: BlitMasked(expX[i] shr 2, expY[i], EXP_WB, EXP_H, @SPR_EXP_3_D[0], @SPR_EXP_3_M[0]);
        1: BlitMasked(expX[i] shr 2, expY[i], EXP_WB, EXP_H, @SPR_EXP_4_D[0], @SPR_EXP_4_M[0]);
        0: BlitMasked(expX[i] shr 2, expY[i], EXP_WB, EXP_H, @SPR_EXP_5_D[0], @SPR_EXP_5_M[0]);
      end;
    end;

  { Projectiles }
  for i := 0 to MAX_SH - 1 do
    if pshAct[i] <> 0 then
    begin
      sxb := pshX[i] shr 2;
      r := pshX[i] and 3;
      if r = 3 then AddDirty(sxb, pshY[i], 2, 1)
      else AddDirty(sxb, pshY[i], 1, 1);
      zpDst := ROW_ADDR[bufOff + pshY[i]] + sxb;
      asm {
        ldy r
        lda adr.ShotInk,y
        ldy #0
        ora ($E2),y
        sta ($E2),y
      };
      if (r = 3) and (sxb < SCR_WB - 1) then
        asm {
          ldy #1
          lda ($E2),y
          ora #$C0
          sta ($E2),y
        };
    end;

  { Restart clears both buffers, so the caption needs no dirty rectangle. }
  if (gameState <> ST_PLAY) and (overTimer < WRECK_TICK) then
  begin
    if gameState = ST_CLEAR then DrawCaption(0, 3) else DrawCaption(12, 3);
    DrawCaption(24, 22);
  end;
end;

{ =========================================================================
  3x5 Pixel HUD Renderer (16-bit Word font indexing!)
  ========================================================================= }

procedure HudChar(ch: Char; x, y: Byte);
const
  First: array[0..31] of Byte = (
    $00, $0C, $30, $3C, $C0, $CC, $F0, $FC,
    $00, $03, $0C, $0F, $30, $33, $3C, $3F,
    $00, $00, $03, $03, $0C, $0C, $0F, $0F,
    $00, $00, $00, $00, $03, $03, $03, $03
  );
  Second: array[0..31] of Byte = (
    $00, $00, $00, $00, $00, $00, $00, $00,
    $00, $00, $00, $00, $00, $00, $00, $00,
    $00, $C0, $00, $C0, $00, $C0, $00, $C0,
    $00, $30, $C0, $F0, $00, $30, $C0, $F0
  );
var
  glyph: Word;
  r, index, alignment: Byte;
  p: PByte;
begin
  if (Ord(ch) < 32) or (Ord(ch) > 95) then Exit;
  glyph := Word(Ord(ch) - 32) * 5;
  alignment := (x and 3) shl 3;
  p := Pointer(HUD_ADDR + Word(y) * SCR_WB + (x shr 2));
  for r := 0 to 4 do
  begin
    index := alignment + HUD_FONT_DATA[glyph + r];
    p^ := p^ or First[index];
    if Second[index] <> 0 then
      Poke(Word(p) + 1, Peek(Word(p) + 1) or Second[index]);
    Inc(p, SCR_WB);
  end;
end;

procedure HudText(s: string[17]; x, y: Byte);
var
  i: Byte;
begin
  for i := 1 to Length(s) do
  begin
    HudChar(s[i], x, y);
    Inc(x, 4);
  end;
end;

procedure HudScore6(val: Word; x, y: Byte);
const
  POW10: array[0..3] of Word = (10000, 1000, 100, 10);
var
  k, d: Byte;
  stepVal: Word;
begin
  HudChar('0', x, y);
  Inc(x, 4);
  for k := 0 to 3 do
  begin
    d := 0;
    stepVal := POW10[k];
    while val >= stepVal do
    begin
      val := val - stepVal;
      Inc(d);
    end;
    HudChar(Chr(48 + d), x, y);
    Inc(x, 4);
  end;
  HudChar(Chr(48 + Byte(val)), x, y);
end;

procedure HudBar(x, width, val, col: Byte);
const
  Prefix: array[0..4] of Byte = ($00, $C0, $F0, $FC, $FF);
var
  first, last, edge, i, mask, onBits, ink: Byte;
  p: PByte;
begin
  first := x shr 2;
  last := (x + width - 1) shr 2;
  edge := x + (Word(width) * val) div 100;
  if col = 2 then ink := $AA else ink := $FF;
  p := Pointer(HUD_ADDR + 11 * SCR_WB + first);
  for i := first to last do
  begin
    mask := $FF;
    if i = first then mask := mask and not Prefix[x and 3];
    if i = last then mask := mask and Prefix[((x + width - 1) and 3) + 1];
    if i < (edge shr 2) then onBits := $FF
    else if i = (edge shr 2) then onBits := Prefix[edge and 3]
    else onBits := 0;
    onBits := ($55 and not mask) or (ink and onBits and mask);
    p^ := onBits;
    Poke(Word(p) + SCR_WB, onBits);
    Poke(Word(p) + 2 * SCR_WB, onBits);
    Inc(p);
  end;
end;

procedure ClearHudField(x, y, width: Byte);
var
  r: Byte;
  p: PByte;
begin
  p := Pointer(HUD_ADDR + Word(y) * SCR_WB + x);
  for r := 0 to 4 do
  begin
    FastFillN(Word(p), width, $55);
    Inc(p, SCR_WB);
  end;
end;

procedure DrawHud;
var
  messageId: Byte;
begin
  if hudLeg <> zoneLeg then
  begin
    ClearHudField(7, 3, 2);
    HudChar(Chr(49 + zoneLeg), 31, 3);
    HudChar('/', 35, 3);
    hudLeg := zoneLeg;
  end;
  if hudWave <> waveNum then
  begin
    ClearHudField(14, 3, 2);
    HudChar('W', 54, 3);
    HudChar(Chr(48 + waveNum), 58, 3);
    HudChar('/', 62, 3);
    hudWave := waveNum;
  end;
  if hudLives <> lives then
  begin
    ClearHudField(30, 3, 2);
    HudChar(Chr(48 + lives), 122, 3);
    hudLives := lives;
  end;

  if (hudHeat <> heat) or (hudOverheat <> overheated) then
  begin
    HudBar(22, 36, Byte(heat), 2 + overheated);
    hudHeat := heat;
    hudOverheat := overheated;
  end;
  if hudShield <> shield then
  begin
    HudBar(85, 44, Byte(shield), 3);
    hudShield := shield;
  end;

  if gameState = ST_CLEAR then messageId := 1
  else if gameState = ST_OVER then messageId := 2
  else if (bombTimer > 0) or (climberAct <> 0) then messageId := 3
  else if trainAct <> 0 then messageId := 4
  else if overheated <> 0 then messageId := 5
  else messageId := 0;

  if hudMessage <> messageId then
  begin
    ClearHudField(0, 17, 18);
    case messageId of
      0: HudText('Z/X MOVE FIRE', 3, 17);
      1: HudText('STAGE 1 CLEAR-RET', 3, 17);
      2: HudText('GAME OVER-RET', 3, 17);
      3: HudText('SHAKE Z/X-BOMB!', 3, 17);
      4: HudText('ARMORED TRAIN', 3, 17);
      5: HudText('OVERHEATED', 3, 17);
    end;
    hudMessage := messageId;
  end;
  if hudScore <> score then
  begin
    ClearHudField(29, 17, 7);
    HudScore6(score, 118, 17);
    hudScore := score;
  end;
  hudDirty := 0;
end;

procedure InitHud;
begin
  FillChar(Pointer(HUD_ADDR), 40, $AA);
  FillChar(Pointer(HUD_ADDR + 40), 880, $55);
  FillChar(Pointer(HUD_ADDR + 920), 40, $00);
  HudText('BERLIN', 3, 3);
  HudText('/2', 35, 3);
  HudText('W', 54, 3);
  HudText('/4', 62, 3);
  HudText('LIVES ', 98, 3);
  HudText('HEAT', 3, 10);
  HudText('SHD', 70, 10);
  HudText('PTS ', 102, 17);
  hudLeg := 255;
  hudWave := 255;
  hudLives := 255;
  hudHeat := 255;
  hudShield := 255;
  hudOverheat := 255;
  hudMessage := 255;
  hudScore := score xor $FFFF;
  DrawHud;
end;

{ Both panoramas stay in RAM. Exchange them when the leg changes. }
procedure SelectPanorama(pano: Byte);
begin
  if pano <> panoNow then
  begin
    panoNow := pano;
    zpSrc := Word(@BG_BERLIN_DATA[0]);
    zpDst := PANO_B;
    asm {
      txa
      pha
      ldx #20
      ldy #0
pano_byte:
      lda ($E0),y
      pha
      lda ($E2),y
      sta ($E0),y
      pla
      sta ($E2),y
      iny
      bne pano_byte
      inc $E1
      inc $E3
      dex
      bne pano_byte
      pla
      tax
    };
  end;
  bufScrollX[0] := $FF;
  bufScrollX[1] := $FF;
  bufScrollX[2] := $FF;
end;

{ =========================================================================
  Gameplay Logic
  ========================================================================= }

procedure SpawnExplosion(ex, ey: Byte);
var
  i: Byte;
begin
  for i := 0 to MAX_EXP - 1 do
    if expAct[i] = 0 then
    begin
      expAct[i] := 1;
      if ex > 4 then expX[i] := ex - 4 else expX[i] := 0;
      if ey > 6 then expY[i] := ey - 6 else expY[i] := 0;
      expTimer[i] := 12;
      Exit;
    end;
end;

procedure SpawnTrain;
var
  i: Byte;
begin
  trainAct := 1;
  for i := 0 to MAX_CAR - 1 do
  begin
    carHp[i] := TRAIN_HP_INIT[i];
    if i < 3 then carArmed[i] := 1 else carArmed[i] := 0;
    carCd[i] := 35 + i * 14;
    carSx[i] := 4 + i * 20;
  end;
  hudDirty := 1;
  PokeyPlay(SFX_TRAIN, 5);
end;

procedure LimitActiveEnemies; forward;

procedure SpawnWave(leg, num: Byte);
var
  i, solCnt: Byte;
begin
  solCnt := 2 + num + leg;
  if solCnt > MAX_SOL then solCnt := MAX_SOL;
  for i := 0 to solCnt - 1 do
  begin
    solAct[i] := 1;
    solX[i] := 8 + i * 13;
    solCd[i] := 25 + i * 10;
  end;

  { Window snipers (1 per wave, 2 in Leg 2 W3..W4) }
  snAct[0] := 1;
  snX[0] := 28 + (num * 16);
  snY[0] := 54 + ((num and 1) * 14);
  snCd[0] := 75;
  snFlash[0] := 0;
  if (leg = 1) and (num >= 3) then
  begin
    snAct[1] := 1;
    snX[1] := 76;
    snY[1] := 68;
    snCd[1] := 110;
    snFlash[1] := 0;
  end;

  { Supply crate on W2 of each leg }
  if num = 2 then
  begin
    crateAct := 1;
    crateX := 104;
    crateY := 16;
  end;

  { Truck unloading infantry on W2 & W4 of each leg }
  if (num = 2) or (num = 4) then
  begin
    truckAct := 1;
    truckX := 0;
    { Keep the vanguard ahead of the convoy. }
    solX[0] := 52;
    solX[1] := 64;
    truckHp := 3;
    truckParked := 0;
    truckCargo := 3;
    truckCd := 25;
  end;

  { Plane + paratroopers on Leg 1 W3, Leg 2 W1 & W4 }
  if ((leg = 0) and (num = 3)) or ((leg = 1) and ((num = 1) or (num = 4))) then
  begin
    planeAct := 1;
    planeX := 0;
    planeY := 24;
    planeHp := 3;
    planeDrop := 24;
  end;

  { Climber with bomb on Leg 1 W3, Leg 2 W1/W3/W4 }
  if ((leg = 0) and (num = 3)) or ((leg = 1) and (num <> 2)) then
  begin
    climberAct := 1;
    climberPhase := 0;
    climberX := 150;
    climberY := GY - 10;
    climberDir := 0;
    climberShakes := 0;
    climberLastShake := 0;
  end;

  { Bomber on Leg 1 W4, Leg 2 W2 & W4 }
  if ((leg = 0) and (num = 4)) or ((leg = 1) and ((num = 2) or (num = 4))) then
  begin
    bomberAct := 1;
    bomberX := 0;
    bomberY := 34;
    bomberHp := 4;
    bomberCd := 28;
  end;

  { Tanks & Mines }
  if ((leg = 0) and (num >= 2)) or (leg = 1) then
  begin
    tankAct[0] := 1;
    if truckAct <> 0 then tankX[0] := 28 else tankX[0] := 8;
    tankHp[0] := 4;
    tankCd[0] := 55;
    mineAct[0] := 1;
    mineX[0] := 84 + (num * 6);
  end;
  if (leg = 1) and (num = 4) then
  begin
    tankAct[1] := 1;
    tankX[1] := 72;
    tankHp[1] := 4;
    tankCd[1] := 85;
  end;

  { Helicopter on Leg 1 W3..W4, Leg 2 W3 }
  if ((leg = 0) and (num >= 3)) or ((leg = 1) and (num = 3)) then
  begin
    heliAct := 1;
    heliX := 10;
    heliY := 28;
    heliHp := 3;
    heliCd := 45;
  end;

  { Gun Tower on Leg 2 W3 }
  if (leg = 1) and (num = 3) then
  begin
    towerAct := 1;
    towerX := 20;
    towerHp := 6;
    towerCd := 55;
  end;

  LimitActiveEnemies;
  hudDirty := 1;
end;

procedure ResetGame;
var
  i: Byte;
begin
  gameState := ST_PLAY;
  zoneLeg := 0;
  waveNum := 1;
  waveTimer := 20;
  score := 0;
  lives := 3;
  overTimer := 0;
  shield := 100;
  heat := 0;
  overheated := 0;
  fireCool := 0;
  walkDir := 0;
  walkMoved := 0;
  walkerFrame := 0;
  stepTimer := 0;
  flashTimer := 0;
  scrollX := 0;
  gunPrevWX := $FF;
  cabDrop := 0;
  wx := 124;
  cx := 52;
  cy := 120;
  crateAct := 0;
  heliAct := 0;
  trainAct := 0;
  climberAct := 0;
  bombTimer := 0;
  bomberAct := 0;
  planeAct := 0;
  truckAct := 0;
  towerAct := 0;

  pendingCnt := 0;
  for i := 0 to MAX_SOL - 1 do
  begin
    solAct[i] := 0;
    solReserved[i] := 0;
  end;
  for i := 0 to MAX_TANK - 1 do tankAct[i] := 0;
  for i := 0 to MAX_MINE - 1 do mineAct[i] := 0;
  for i := 0 to MAX_SNIPER - 1 do snAct[i] := 0;
  for i := 0 to MAX_BOMB - 1 do bombAct[i] := 0;
  for i := 0 to MAX_PARA - 1 do
  begin
    paraAct[i] := 0;
    paraReserved[i] := 0;
  end;
  for i := 0 to MAX_EXP - 1 do expAct[i] := 0;
  for i := 0 to MAX_SH - 1 do pshAct[i] := 0;
  for i := 0 to MAX_ES - 1 do eshAct[i] := 0;

  for i := 0 to 2 do
  begin
    bufScrollX[i] := $FF;
    dirtyCnt[i] := 0;
  end;

  { Immediately deploy Wave 1 so action begins right on boot! }
  SpawnWave(0, 1);
  hudDirty := 1;
end;

procedure CountAlive;
begin
  { Active flags are 0/1. Even a full set cannot overflow A.
    bombTimer is a duration, count it separately. }
  asm {
    clc
    lda heliAct
    adc climberAct
    adc bomberAct
    adc planeAct
    adc truckAct
    adc towerAct
    .rept MAX_SOL
      adc adr.solAct+#
    .endr
    .rept MAX_TANK
      adc adr.tankAct+#
    .endr
    .rept MAX_SNIPER
      adc adr.snAct+#
    .endr
    .rept MAX_PARA
      adc adr.paraAct+#
    .endr
    sta aliveCnt
  };
  if bombTimer > 0 then Inc(aliveCnt);
end;

{ Keep the wave's initialized state while waiting for an enemy slot. }
procedure QueueEnemy(id: Byte);
begin
  if pendingCnt < MAX_PENDING then
  begin
    pendingEnemy[pendingCnt] := id;
    Inc(pendingCnt);
  end;
end;

procedure DeferEnemy(id: Byte);
begin
  QueueEnemy(id);
  Dec(aliveCnt);
end;

procedure LimitActiveEnemies;
var
  i, j: Byte;
begin
  CountAlive;
  { Keep a mixture of ground infantry and other threats on the first screen. }
  if (aliveCnt > MAX_ENEMIES) and (snAct[1] <> 0) then begin snAct[1] := 0; DeferEnemy(13); end;
  if (aliveCnt > MAX_ENEMIES) and (tankAct[1] <> 0) then begin tankAct[1] := 0; DeferEnemy(15); end;
  for i := 0 to MAX_SOL - 3 do
  begin
    j := MAX_SOL - 1 - i;
    if (aliveCnt > MAX_ENEMIES) and (solAct[j] <> 0) then
    begin
      solAct[j] := 0;
      solReserved[j] := 1;
      DeferEnemy(j);
    end;
  end;
  { If special units alone exceed the budget, hold them for later too. }
  if (aliveCnt > MAX_ENEMIES) and (climberAct <> 0) then begin climberAct := 0; DeferEnemy(6); end;
  if (aliveCnt > MAX_ENEMIES) and (bomberAct <> 0) then begin bomberAct := 0; DeferEnemy(7); end;
  if (aliveCnt > MAX_ENEMIES) and (planeAct <> 0) then begin planeAct := 0; DeferEnemy(8); end;
  if (aliveCnt > MAX_ENEMIES) and (heliAct <> 0) then begin heliAct := 0; DeferEnemy(9); end;
  if (aliveCnt > MAX_ENEMIES) and (truckAct <> 0) then begin truckAct := 0; DeferEnemy(10); end;
  if (aliveCnt > MAX_ENEMIES) and (towerAct <> 0) then begin towerAct := 0; DeferEnemy(11); end;
  { A future wave with more special units can also defer the last infantry. }
  for i := 0 to 1 do
  begin
    j := 1 - i;
    if (aliveCnt > MAX_ENEMIES) and (solAct[j] <> 0) then
    begin
      solAct[j] := 0;
      solReserved[j] := 1;
      DeferEnemy(j);
    end;
  end;
  for i := 0 to MAX_SNIPER - 1 do
    if (aliveCnt > MAX_ENEMIES) and (snAct[i] <> 0) then begin snAct[i] := 0; DeferEnemy(12 + i); end;
  for i := 0 to MAX_TANK - 1 do
    if (aliveCnt > MAX_ENEMIES) and (tankAct[i] <> 0) then begin tankAct[i] := 0; DeferEnemy(14 + i); end;
end;

procedure ReleasePendingEnemy;
var
  id: Byte;
begin
  if (pendingCnt = 0) or (aliveCnt >= MAX_ENEMIES) then Exit;
  Dec(pendingCnt);
  id := pendingEnemy[pendingCnt];
  case id of
    0..5: begin solReserved[id] := 0; solAct[id] := 1; end;
    6: climberAct := 1;
    7: bomberAct := 1;
    8: planeAct := 1;
    9: heliAct := 1;
    10: truckAct := 1;
    11: towerAct := 1;
    12..13: snAct[id - 12] := 1;
    14..15: tankAct[id - 14] := 1;
    16..18: begin paraReserved[id - 16] := 0; paraAct[id - 16] := 1; end;
  end;
  Inc(aliveCnt);
end;

procedure DamageWalker(dmg: Byte);
begin
  shield := shield - SmallInt(dmg);
  flashTimer := 6;
  hudDirty := 1;
  PokeyPlay(SFX_HIT, 8);
  if shield <= 0 then
  begin
    if lives > 1 then
    begin
      Dec(lives);
      shield := 100;
      heat := 0;
      overheated := 0;
    end
    else
    begin
      lives := 0;
      shield := 0;
      if gameState = ST_PLAY then overTimer := OVER_TICKS;
      gameState := ST_OVER;
    end;
  end;
end;

procedure FirePlayerShot;
var
  i: Byte;
  ddx, ddy: SmallInt;
begin
  if (fireCool > 0) or (overheated <> 0) then Exit;
  for i := 0 to MAX_SH - 1 do
    if pshAct[i] = 0 then
    begin
      pshAct[i] := 1;
      AimGun;
      pshX[i] := gunX[7];
      pshY[i] := gunY[7];
      ddx := SmallInt(cx) - SmallInt(pshX[i]);
      ddy := SmallInt(cy) - SmallInt(pshY[i]);
      { Round towards the target instead of truncating shallow shots. }
      if ddx < 0 then Dec(ddx, 3) else Inc(ddx, 3);
      if ddy < 0 then Dec(ddy, 3) else Inc(ddy, 3);
      pshDx[i] := ddx div 7;
      pshDy[i] := ddy div 7;
      if (pshDx[i] = 0) and (pshDy[i] = 0) then pshDx[i] := -4;
      pshLife[i] := 26;
      fireCool := 5;
      heat := heat + 10;
      hudDirty := 1;
      if heat >= 100 then
      begin
        heat := 100;
        overheated := 1;
        PokeyPlay(SFX_OVERHEAT, 9);
      end
      else
        PokeyPlay(SFX_GUN, 7);
      Exit;
    end;
end;

procedure SpawnEnemyShot(ex, ey: Byte);
var
  i: Byte;
  ddx, ddy: SmallInt;
begin
  for i := 0 to MAX_ES - 1 do
    if eshAct[i] = 0 then
    begin
      eshAct[i] := 1;
      eshX[i] := ex;
      eshY[i] := ey;
      ddx := SmallInt(wx + 8) - SmallInt(ex);
      ddy := SmallInt(GY - 20) - SmallInt(ey);
      eshDx[i] := ddx div 16;
      if eshDx[i] = 0 then eshDx[i] := 2;
      eshDy[i] := ddy div 16;
      eshLife[i] := 55;
      PokeyPlay(SFX_RIFLE, 4);
      Exit;
    end;
end;

procedure UpdateInput;
var
  heldKey, latchKey: Byte;
begin
  if (STICK0 and 4) = 0 then if cx > 6 then Dec(cx, 3);
  if (STICK0 and 8) = 0 then if cx < 152 then Inc(cx, 3);
  if (STICK0 and 1) = 0 then if cy > 12 then Dec(cy, 3);
  if (STICK0 and 2) = 0 then if cy < GY - 4 then Inc(cy, 3);

  walkDir := 0;

  if (SKSTAT and 4) = 0 then
  begin
    heldKey := KBCODE and $3F;
    if heldKey = KEY_Z then walkDir := -1
    else if heldKey = KEY_X then walkDir := 1
    else if (heldKey = KEY_SPACE) and (gameState = ST_PLAY) then FirePlayerShot
    else if (heldKey = KEY_J) or (heldKey = KEY_PLUS) then begin if cx > 6 then Dec(cx, 3); end
    else if (heldKey = KEY_L) or (heldKey = KEY_STAR) then begin if cx < 152 then Inc(cx, 3); end
    else if (heldKey = KEY_I) or (heldKey = KEY_MINUS) then begin if cy > 12 then Dec(cy, 3); end
    else if (heldKey = KEY_K) or (heldKey = KEY_EQUAL) then begin if cy < GY - 4 then Inc(cy, 3); end;
  end;

  latchKey := CH;
  if latchKey <> KEY_NONE then
  begin
    CH := KEY_NONE;
    if (latchKey and $3F) = KEY_RETURN then
      if gameState <> ST_PLAY then
      begin
        SelectPanorama(0);
        ResetGame;
        Exit;
      end;
  end;

  if (STRIG0 = 0) and (gameState = ST_PLAY) then
    FirePlayerShot;
end;

{ For screen coordinates (0..175) and radii up to 16,
  abs(a-b)<r iff Byte(a-b+r-1)<2*r-1. Inline each constant
  bound so 6502 uses a single unsigned comparison. }
procedure TickExplosions;
var
  i: Byte;
begin
  for i := 0 to MAX_EXP - 1 do
    if expAct[i] <> 0 then
    begin
      Dec(expTimer[i]);
      if expTimer[i] = 0 then expAct[i] := 0;
    end;
end;

{ The rest of the world stays frozen after the last life or a cleared
  stage, but blasts finish and a lost walker falls apart. }
procedure UpdateEnd;
const
  OverDX: array[0..3] of Byte = (4, 16, 10, 7);
  OverDY: array[0..3] of Byte = (40, 26, 33, 12);
var
  i: Byte;
begin
  TickExplosions;
  if (gameState <> ST_OVER) or (overTimer = 0) then Exit;
  if overTimer = OVER_TICKS then
  begin
    for i := 0 to MAX_SH - 1 do pshAct[i] := 0;
    for i := 0 to MAX_ES - 1 do eshAct[i] := 0;
    climberAct := 0;
    bombTimer := 0;
    fireCool := 0;
    flashTimer := 0;
    walkMoved := 0;
  end;
  Dec(overTimer);
  if (overTimer >= WRECK_TICK) and ((overTimer and 7) = 6) then
  begin
    i := (overTimer shr 3) and 3;
    SpawnExplosion(wx + OverDX[i], GY - OverDY[i]);
    PokeyPlay(SFX_BLAST, 10);
  end;
end;

procedure UpdateGame;
var
  i, j, deadCars, shotX, shotY: Byte;
  nx, ny: SmallInt;
begin
  if gameState <> ST_PLAY then
  begin
    UpdateEnd;
    Exit;
  end;

  if fireCool > 0 then Dec(fireCool);
  if flashTimer > 0 then Dec(flashTimer);
  if heat > 0 then
  begin
    Dec(heat);
    if (heat and 3) = 0 then hudDirty := 1;
    if (overheated <> 0) and (heat <= 30) then
    begin
      overheated := 0;
      hudDirty := 1;
    end;
  end;

  TickExplosions;

  { Walker movement on the current screen + stomp infantry + mine step }
  walkMoved := 0;
  if walkDir <> 0 then
  begin
    if walkDir < 0 then
    begin
      if wx > 88 then begin Dec(wx, 2); Inc(walkerFrame); walkMoved := 1; end;
    end
    else
    begin
      if wx < 136 then begin Inc(wx, 2); Dec(walkerFrame); walkMoved := 1; end;
    end;

    if (stepTimer <> walkerFrame) and ((walkerFrame and 3) = 0) then
      PokeyPlay(SFX_STEP, 3);
    stepTimer := walkerFrame;

    for i := 0 to MAX_SOL - 1 do
      if solAct[i] <> 0 then
        if (Byte(solX[i] + 11 - (wx + 8)) < 23) then
      begin
        solAct[i] := 0;
        Inc(score, 100);
        hudDirty := 1;
        PokeyPlay(SFX_SOLDIER, 6);
      end;

    for i := 0 to MAX_MINE - 1 do
      if mineAct[i] <> 0 then
        if (Byte(mineX[i] + 9 - (wx + 8)) < 19) then
      begin
        mineAct[i] := 0;
        SpawnExplosion(mineX[i], GY - 4);
        PokeyPlay(SFX_BLAST, 9);
        DamageWalker(20);
      end;
  end;

  { Climber & attached bomb AI }
  if bombTimer > 0 then
  begin
    Dec(bombTimer);
    if bombTimer = 0 then
    begin
      hudDirty := 1;
      SpawnExplosion(wx + 10, GY - 34);
      PokeyPlay(SFX_BLAST, 10);
      DamageWalker(24);
    end;
  end;

  if climberAct <> 0 then
  begin
    if climberPhase = 0 then
    begin
      if climberX > wx + 13 then Dec(climberX, 2)
      else if climberX < wx + 11 then Inc(climberX, 2)
      else
      begin
        climberPhase := 1;
        climberX := wx + 12;
        climberY := GY - 10;
        hudDirty := 1;
      end;
    end
    else
    begin
      climberX := wx + 12;
      if (walkDir <> 0) and (walkDir <> climberDir) then
      begin
        if climberDir <> 0 then
        begin
          if Byte(frameCnt - climberLastShake) < 55 then
            Inc(climberShakes)
          else
            climberShakes := 1;
          climberLastShake := frameCnt;
        end;
        climberDir := walkDir;
        if climberShakes >= 2 then
        begin
          climberAct := 0;
          Inc(score, 100);
          hudDirty := 1;
          SpawnExplosion(climberX, climberY);
          PokeyPlay(SFX_SOLDIER, 6);
        end;
      end;
      if climberAct <> 0 then
      begin
        if (frameCnt and 1) = 0 then Dec(climberY);
        if climberY <= GY - 34 then
        begin
          climberAct := 0;
          bombTimer := 78;
          hudDirty := 1;
          PokeyPlay(SFX_CHARGE, 9);
        end;
      end;
    end;
  end;

  { Supply crate drop & pickup }
  if crateAct <> 0 then
  begin
    if crateY < GY then Inc(crateY);
    if (Byte(crateX + 13 - (wx + 8)) < 27) then
    begin
      crateAct := 0;
      Inc(score, 100);
      shield := shield + 40;
      if shield > 100 then shield := 100;
      heat := 0;
      overheated := 0;
      hudDirty := 1;
      PokeyPlay(SFX_CHARGE, 8);
    end;
  end;

  { Window Snipers AI }
  for i := 0 to MAX_SNIPER - 1 do
    if snAct[i] <> 0 then
    begin
      if snFlash[i] > 0 then Dec(snFlash[i]);
      if snCd[i] = 0 then
      begin
        SpawnEnemyShot(snX[i] + 6, snY[i]);
        snFlash[i] := 6;
        snCd[i] := 95 + i * 25;
      end
      else
        Dec(snCd[i]);
    end;

  { Plane + Paratroopers AI }
  if planeAct <> 0 then
  begin
    Inc(planeX, 2);
    if planeX >= SCR_W - 12 then
      planeAct := 0
    else
    begin
      if planeDrop > 0 then Dec(planeDrop)
      else if planeX < 108 then
      begin
        if pendingCnt = 0 then CountAlive else aliveCnt := MAX_ENEMIES;
        for i := 0 to MAX_PARA - 1 do
          if (paraAct[i] = 0) and (paraReserved[i] = 0) then
          begin
            paraX[i] := planeX + 6;
            paraY[i] := planeY + 8;
            if aliveCnt < MAX_ENEMIES then
              paraAct[i] := 1
            else
            begin
              paraReserved[i] := 1;
              QueueEnemy(16 + i);
            end;
            planeDrop := 38;
            Break;
          end;
      end;
    end;
  end;

  for i := 0 to MAX_PARA - 1 do
    if paraAct[i] <> 0 then
    begin
      Inc(paraY[i]);
      if (frameCnt and 3) = 0 then
      begin
        if (frameCnt and 16) = 0 then begin if paraX[i] < 130 then Inc(paraX[i]); end
        else begin if paraX[i] > 8 then Dec(paraX[i]); end;
      end;
      if paraY[i] >= GY - 10 then
      begin
        { Wait on the ground if every infantry slot is in use or reserved. }
        paraY[i] := GY - 10;
        for j := 0 to MAX_SOL - 1 do
          if (solAct[j] = 0) and (solReserved[j] = 0) then
          begin
            paraAct[i] := 0;
            solAct[j] := 1;
            solX[j] := paraX[i];
            solCd[j] := 45;
            Break;
          end;
      end;
    end;

  { Bomber + Falling Bombs AI }
  if bomberAct <> 0 then
  begin
    Inc(bomberX, 2);
    if bomberX >= SCR_W - 16 then
      bomberAct := 0
    else
    begin
      if bomberCd > 0 then Dec(bomberCd)
      else
      begin
        bomberCd := 34;
        if (bomberX >= 20) and (bomberX <= 136) then
          for i := 0 to MAX_BOMB - 1 do
            if bombAct[i] = 0 then
            begin
              bombAct[i] := 1;
              bombX[i] := bomberX + 10;
              bombY[i] := bomberY + 10;
              bombVy[i] := 1;
              Break;
            end;
      end;
    end;
  end;

  for i := 0 to MAX_BOMB - 1 do
    if bombAct[i] <> 0 then
    begin
      if (frameCnt and 3) = 0 then if bombVy[i] < 4 then Inc(bombVy[i]);
      bombY[i] := bombY[i] + bombVy[i];
      if ((Byte(bombX[i] + 11 - (wx + 10)) < 23))
         and (bombY[i] >= GY - WALKER_H) and (bombY[i] < GY) then
      begin
        bombAct[i] := 0;
        SpawnExplosion(bombX[i], GY - 16);
        PokeyPlay(SFX_BLAST, 9);
        DamageWalker(20);
      end
      else if bombY[i] >= GY then
      begin
        bombAct[i] := 0;
        SpawnExplosion(bombX[i], GY - 6);
        PokeyPlay(SFX_BLAST, 7);
      end;
    end;

  { Truck AI }
  if truckAct <> 0 then
  begin
    if truckParked = 0 then
    begin
      if truckX < 20 then Inc(truckX)
      else
      begin
        truckParked := 1;
        truckCd := 15;
      end;
    end
    else if truckCargo > 0 then
    begin
      if truckCd > 0 then Dec(truckCd)
      else if pendingCnt = 0 then
      begin
        CountAlive;
        if aliveCnt < MAX_ENEMIES then
          for i := 0 to MAX_SOL - 1 do
            if (solAct[i] = 0) and (solReserved[i] = 0) then
            begin
              solAct[i] := 1;
              solX[i] := truckX + 16;
              solCd[i] := 50;
              Dec(truckCargo);
              truckCd := 28;
              Break;
            end;
      end;
    end;
  end;

  { Gun Tower AI }
  if towerAct <> 0 then
  begin
    if towerCd = 0 then
    begin
      SpawnEnemyShot(towerX + 12, GY - 22);
      PokeyPlay(SFX_CANNON, 6);
      towerCd := 75;
    end
    else
      Dec(towerCd);
  end;

  { Helicopter AI }
  if heliAct <> 0 then
  begin
    if heliX < 72 then Inc(heliX);
    if heliCd = 0 then
    begin
      SpawnEnemyShot(heliX + 8, heliY + 8);
      heliCd := 45;
    end
    else
      Dec(heliCd);
  end;

  { Infantry AI }
  for i := 0 to MAX_SOL - 1 do
    if solAct[i] <> 0 then
    begin
      if solX[i] + 24 < wx then solX[i] := solX[i] + 1;
      if solCd[i] = 0 then
      begin
        SpawnEnemyShot(solX[i] + 4, GY - 6);
        solCd[i] := 55;
      end
      else
        solCd[i] := solCd[i] - 1;
    end;

  { Tank AI }
  for i := 0 to MAX_TANK - 1 do
    if tankAct[i] <> 0 then
    begin
      if tankX[i] < 52 then tankX[i] := tankX[i] + 1;
      if tankCd[i] = 0 then
      begin
        SpawnEnemyShot(tankX[i] + 12, GY - 9);
        PokeyPlay(SFX_CANNON, 6);
        tankCd[i] := 65;
      end
      else
        tankCd[i] := tankCd[i] - 1;
    end;

  { Train boss AI }
  if trainAct <> 0 then
  begin
    deadCars := 0;
    for i := 0 to MAX_CAR - 1 do
    begin
      if carHp[i] = 0 then
        Inc(deadCars)
      else if carArmed[i] <> 0 then
      begin
        if carCd[i] = 0 then
        begin
          SpawnEnemyShot(carSx[i] + 10, GY - CAR_H);
          PokeyPlay(SFX_CANNON, 6);
          carCd[i] := 60;
        end
        else
          carCd[i] := carCd[i] - 1;
      end;
    end;
    if (deadCars = MAX_CAR) and (gameState = ST_PLAY) then
    begin
      trainAct := 0;
      Inc(score, 1000);
      hudDirty := 1;
      PokeyPlay(SFX_BLAST, 10);
      gameState := ST_CLEAR;
    end;
  end;

  { Update player shots }
  for i := 0 to MAX_SH - 1 do
    if pshAct[i] <> 0 then
    begin
      nx := SmallInt(pshX[i]) + pshDx[i];
      ny := SmallInt(pshY[i]) + pshDy[i];
      if (nx < 0) or (nx >= SCR_W) or (ny < 0) or (ny >= SCR_H) then
        pshAct[i] := 0
      else
      begin
        pshX[i] := Byte(nx);
        pshY[i] := Byte(ny);
        pshLife[i] := pshLife[i] - 1;
        if pshLife[i] = 0 then pshAct[i] := 0;

        shotX := pshX[i];
        shotY := pshY[i];
        { Hit infantry }
        if (Byte(shotY + 9 - (GY - 5)) < 19) then
          for j := 0 to MAX_SOL - 1 do
            if solAct[j] <> 0 then
              if (Byte(shotX + 7 - (solX[j] + 4)) < 15) then
              begin
                solAct[j] := 0;
                pshAct[i] := 0;
                Inc(score, 100);
                hudDirty := 1;
                PokeyPlay(SFX_SOLDIER, 6);
                Break;
              end;

        { Sniper windows at Y=54 or 68, hit radius 8 inclusive. }
        if (pshAct[i] <> 0) and (shotY <= 76) then
          for j := 0 to MAX_SNIPER - 1 do
            if snAct[j] <> 0 then
              if (Byte(shotX + 7 - (snX[j] + 4)) < 15) and (Byte(shotY + 8 - (snY[j])) < 17) then
            begin
              snAct[j] := 0;
              pshAct[i] := 0;
              Inc(score, 150);
              hudDirty := 1;
              SpawnExplosion(snX[j] + 4, snY[j]);
              PokeyPlay(SFX_SOLDIER, 6);
              Break;
            end;

        { Hit climber }
        if (pshAct[i] <> 0) and (climberAct <> 0) then
          if ((Byte(shotX + 7 - (climberX + 4)) < 15))
           and ((Byte(shotY + 9 - (climberY + 5)) < 19)) then
        begin
          climberAct := 0;
          pshAct[i] := 0;
          Inc(score, 100);
          hudDirty := 1;
          SpawnExplosion(climberX + 4, climberY + 4);
          PokeyPlay(SFX_SOLDIER, 6);
        end;

        { Hit paratroopers }
        if pshAct[i] <> 0 then
          for j := 0 to MAX_PARA - 1 do
            if paraAct[j] <> 0 then
              if ((Byte(shotX + 7 - (paraX[j] + 4)) < 15))
               and ((Byte(shotY + 9 - (paraY[j] + 6)) < 19)) then
            begin
              paraAct[j] := 0;
              pshAct[i] := 0;
              Inc(score, 100);
              hudDirty := 1;
              PokeyPlay(SFX_SOLDIER, 6);
              Break;
            end;

        { Hit plane }
        if (pshAct[i] <> 0) and (planeAct <> 0) then
          if ((Byte(shotX + 11 - (planeX + 10)) < 23))
           and ((Byte(shotY + 7 - (planeY + 4)) < 15)) then
        begin
          pshAct[i] := 0;
          Dec(planeHp);
          if planeHp = 0 then
          begin
            planeAct := 0;
            Inc(score, 300);
            hudDirty := 1;
            SpawnExplosion(planeX + 10, planeY + 4);
            PokeyPlay(SFX_BLAST, 10);
          end
          else
            PokeyPlay(SFX_HIT, 6);
        end;

        { Hit bomber }
        if (pshAct[i] <> 0) and (bomberAct <> 0) then
          if ((Byte(shotX + 15 - (bomberX + 14)) < 31))
           and ((Byte(shotY + 9 - (bomberY + 6)) < 19)) then
        begin
          pshAct[i] := 0;
          Dec(bomberHp);
          if bomberHp = 0 then
          begin
            bomberAct := 0;
            Inc(score, 500);
            hudDirty := 1;
            SpawnExplosion(bomberX + 14, bomberY + 6);
            PokeyPlay(SFX_BLAST, 10);
          end
          else
            PokeyPlay(SFX_HIT, 6);
        end;

        { Hit helicopter }
        if (pshAct[i] <> 0) and (heliAct <> 0) then
          if ((Byte(shotX + 9 - (heliX + 8)) < 19))
           and ((Byte(shotY + 9 - (heliY + 6)) < 19)) then
        begin
          pshAct[i] := 0;
          Dec(heliHp);
          if heliHp = 0 then
          begin
            heliAct := 0;
            Inc(score, 400);
            hudDirty := 1;
            SpawnExplosion(heliX + 8, heliY + 6);
            PokeyPlay(SFX_BLAST, 10);
          end
          else
            PokeyPlay(SFX_HIT, 6);
        end;

        { Hit truck }
        if (pshAct[i] <> 0) and (truckAct <> 0) then
          if ((Byte(shotX + 13 - (truckX + 12)) < 27))
           and ((Byte(shotY + 9 - (GY - 6)) < 19)) then
        begin
          pshAct[i] := 0;
          Dec(truckHp);
          if truckHp = 0 then
          begin
            truckAct := 0;
            Inc(score, 200);
            hudDirty := 1;
            SpawnExplosion(truckX + 12, GY - 6);
            PokeyPlay(SFX_BLAST, 10);
          end
          else
            PokeyPlay(SFX_HIT, 6);
        end;

        { Hit gun tower }
        if (pshAct[i] <> 0) and (towerAct <> 0) then
          if ((Byte(shotX + 9 - (towerX + 8)) < 19))
           and (shotY >= GY - TOWER_H) then
        begin
          pshAct[i] := 0;
          Dec(towerHp);
          if towerHp = 0 then
          begin
            towerAct := 0;
            Inc(score, 400);
            hudDirty := 1;
            SpawnExplosion(towerX + 8, GY - 14);
            PokeyPlay(SFX_BLAST, 10);
          end
          else
            PokeyPlay(SFX_HIT, 6);
        end;

        { Hit tanks }
        if (pshAct[i] <> 0) and (Byte(shotY + 9 - (GY - 6)) < 19) then
          for j := 0 to MAX_TANK - 1 do
            if tankAct[j] <> 0 then
              if ((Byte(shotX + 11 - (tankX[j] + 8)) < 23)) then
            begin
              pshAct[i] := 0;
              tankHp[j] := tankHp[j] - 1;
              if tankHp[j] = 0 then
              begin
                tankAct[j] := 0;
                Inc(score, 500);
                hudDirty := 1;
                SpawnExplosion(tankX[j] + 8, GY - 6);
                PokeyPlay(SFX_BLAST, 10);
              end
              else
                PokeyPlay(SFX_HIT, 6);
              Break;
            end;

        { Hit mines }
        if (pshAct[i] <> 0) and (shotY >= GY - 10) then
          for j := 0 to MAX_MINE - 1 do
            if mineAct[j] <> 0 then
              if ((Byte(shotX + 7 - (mineX[j] + 4)) < 15)) then
            begin
              mineAct[j] := 0;
              pshAct[i] := 0;
              Inc(score, 25);
              hudDirty := 1;
              SpawnExplosion(mineX[j] + 4, GY - 4);
              PokeyPlay(SFX_BLAST, 8);
              Break;
            end;

        { Shoot supply crate }
        if (pshAct[i] <> 0) and (crateAct <> 0) then
          if ((Byte(shotX + 9 - (crateX + 4)) < 19))
           and ((Byte(shotY + 11 - (crateY - 6)) < 23)) then
        begin
          crateAct := 0;
          pshAct[i] := 0;
          Inc(score, 100);
          shield := shield + 40;
          if shield > 100 then shield := 100;
          heat := 0;
          overheated := 0;
          hudDirty := 1;
          PokeyPlay(SFX_CHARGE, 8);
        end;

        { Hit train boss cars }
        if (pshAct[i] <> 0) and (trainAct <> 0) then
          for j := 0 to MAX_CAR - 1 do
            if (carHp[j] > 0)
               and (shotX >= carSx[j])
               and (shotX < carSx[j] + 20)
               and (shotY >= GY - CAR_H - 4) then
            begin
              pshAct[i] := 0;
              carHp[j] := carHp[j] - 1;
              if carHp[j] = 0 then
              begin
                Inc(score, 250);
                hudDirty := 1;
                SpawnExplosion(carSx[j] + 10, GY - 8);
                PokeyPlay(SFX_BLAST, 10);
              end
              else
                PokeyPlay(SFX_RICOCHET, 5);
            end;
      end;
    end;

  { Update enemy shots }
  for i := 0 to MAX_ES - 1 do
    if eshAct[i] <> 0 then
    begin
      nx := SmallInt(eshX[i]) + eshDx[i];
      ny := SmallInt(eshY[i]) + eshDy[i];
      if (nx < 0) or (nx >= SCR_W) or (ny < 0) or (ny >= SCR_H) then
        eshAct[i] := 0
      else
      begin
        eshX[i] := Byte(nx);
        eshY[i] := Byte(ny);
        eshLife[i] := eshLife[i] - 1;
        if eshLife[i] = 0 then eshAct[i] := 0;
        if (eshX[i] >= wx) and (eshX[i] < wx + 20) and (eshY[i] >= GY - WALKER_H) then
        begin
          eshAct[i] := 0;
          DamageWalker(8);
        end;
      end;
    end;

  { Wave / Leg / Armored Train progression }
  if (trainAct = 0) and (gameState = ST_PLAY) then
  begin
    CountAlive;
    if pendingCnt <> 0 then ReleasePendingEnemy;
    if (aliveCnt = 0) and (pendingCnt = 0) then
    begin
      if waveTimer > 0 then
        Dec(waveTimer)
      else if waveNum < 4 then
      begin
        Inc(waveNum);
        { Advance the backdrop only when the previous wave is cleared. }
        scrollX := (waveNum - 1) shl 3;
        SpawnWave(zoneLeg, waveNum);
        waveTimer := 20;
      end
      else if zoneLeg = 0 then
      begin
        zoneLeg := 1;
        waveNum := 1;
        scrollX := 0;
        SelectPanorama(1);
        SpawnWave(1, 1);
        waveTimer := 20;
      end
      else
        SpawnTrain;
    end;
  end;
end;

{ =========================================================================
  Main Program
  ========================================================================= }

begin
  sdmctl := 0;
  Pause;

  InstallKernel;

  color4 := ZONE_PAL_BERLIN[0];
  color0 := ZONE_PAL_BERLIN[1];
  color1 := $0E;
  color2 := 0;

  InitRowTable;
  ClearVideoRAM;
  BuildDisplayList;
  sdlstl := DL_ADDR;
  InitPMG;
  InstallDLI;
  PokeyInit;
  ResetGame;

  curBuf := 0;
  bufOff := 0;
  dirtyOff := 0;
  DrawBackground;
  DrawEntities;
  InitHud;
  SnapshotPMG;
  UpdateCrosshairPMG;

  sdlstl := DL_ADDR;
  Pause;
  sdmctl := $3E;

  curBuf := 1;
  bufOff := 144;
  dirtyOff := MAX_DIRTY;
  frameCnt := 0;
  repeat
    frameStart := Peek($14);
    Inc(frameCnt);
    PokeyTick;
    UpdateInput;
    UpdateGame;

    DrawBackground;
    DrawEntities;
    if hudDirty <> 0 then DrawHud;
    { Three buffers: one is on screen, one may wait for its VBL and
      one is free. The VBI flips no more often than every second VBL,
      which keeps the 25 ticks/s limit. A busy tick starts the next one
      at once instead of idling until the beam returns. A light tick
      waits for the flip, so input is read as late as possible. }
    asm {
submit_wait:
      lda readyBuf
      bpl submit_wait
    };
    SnapshotPMG;
    readyBuf := curBuf;
    asm {
      lda $14
      sec
      sbc frameStart
      cmp #2
      bcs tick_go
flip_wait:
      lda readyBuf
      bpl flip_wait
tick_go:
    };
    if curBuf = 2 then
    begin
      curBuf := 0;
      bufOff := 0;
      dirtyOff := 0;
    end
    else
    begin
      Inc(curBuf);
      bufOff := bufOff + 144;
      Inc(dirtyOff, MAX_DIRTY);
    end;
  until False;
end.
