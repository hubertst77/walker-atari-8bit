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
    $2000 - $97FF : Program code + embedded Stage 1 2bpp assets
    $9800 - $9FFF : PMG Base (2 KB aligned, single-line PMG)
    $A000 - $AFEF : Playfield Buffer 0 rows 0..101  (102 * 40 = 4080 B)
    $B000 - $B68F : Playfield Buffer 0 rows 102..143 (42 * 40 = 1680 B)
    $B800 - $BBBF : HUD ANTIC Mode E        ( 24 * 40 =  960 B)
    $BC00 - $BCFF : Display List 0 (Buffer 0)
    $BD00 - $BDFF : Display List 1 (Buffer 1)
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
  DL1_ADDR    = $BCB4;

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
  MAX_DIRTY   = 28;
  SIO_DIR     = $0700;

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

  { 26-byte DLI handler: black border ($00), brown/copper/cream HUD panel }
  DLI_CODE: array[0..25] of Byte = (
    $48,                     { PHA                    }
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
  ROW_ADDR: array[0..287] of Word absolute $BD68;
  curBuf: Byte;
  bufOff: Word;
  dirtyOff: Byte;
  bufScrollX: array[0..1] of Byte;
  dirtyCnt:   array[0..1] of Byte;
  dirtyX:     array[0..55] of Byte absolute $1E88;
  dirtyY:     array[0..55] of Byte absolute $1EC0;
  dirtyW:     array[0..55] of Byte absolute $1EF8;
  dirtyH:     array[0..55] of Byte absolute $1F30;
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
  shield:      SmallInt;
  heat:        SmallInt;
  overheated:  Byte;       { 0 or 1 }
  hudDirty:    Byte;       { 0 or 1 }
  fireCool:    Byte;
  walkDir:     SmallInt;   { -1 left, 0 idle, 1 right }
  walkerFrame: Byte;
  stepTimer:   Byte;
  flashTimer:  Byte;
  scrollX:     Byte;       { 0..63 byte scroll into BG_BERLIN_DATA }
  frameCnt:    Byte;
  aliveCnt:    Byte;

  { Walker & crosshair screen coordinates }
  wx:      Byte;           { Walker left X in pixels (88..136) }
  cx, cy:  Byte;           { Crosshair screen coords (6..152, 12..124) }
  prevP0Y: Byte;

  { Flat parallel entity arrays (fast 6502 LDA abs,X & zero struct-array bugs!) }
  solAct:  array[0..MAX_SOL-1] of Byte;
  solX:    array[0..MAX_SOL-1] of Byte;
  solCd:   array[0..MAX_SOL-1] of Byte;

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
  DlEmit($4E); DlEmitWord(p1Addr);         { rows 0..splitRow-1 }
  for i := 1 to splitRow - 1 do
    DlEmit($0E);
  DlEmit($4E); DlEmitWord(p2Addr);         { rows splitRow..143 }
  for i := splitRow + 1 to 143 do
    DlEmit($0E);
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
end;

procedure InstallDLI;
var
  dst: PByte;
  i: Byte;
begin
  dst := Pointer(DLI_ADDR);
  for i := 0 to 25 do
  begin
    dst^ := DLI_CODE[i];
    Inc(dst);
  end;
  VDSLST := DLI_ADDR;
  NMIEN_HW := $C0;
end;

procedure InitRowTable;
var
  y: Byte;
begin
  for y := 0 to 101 do
    ROW_ADDR[y] := SCREEN_ADDR + Word(y) * SCR_WB;
  for y := 102 to 143 do
    ROW_ADDR[y] := SCREEN_P2 + Word(y - 102) * SCR_WB;
  for y := 0 to 50 do
    ROW_ADDR[144 + y] := BUF1_P1 + Word(y) * SCR_WB;
  for y := 51 to 143 do
    ROW_ADDR[144 + y] := BUF1_P2 + Word(y - 51) * SCR_WB;
end;

procedure ClearVideoRAM;
begin
  FillChar(Pointer(SCREEN_ADDR), 102 * 40, 0);
  FillChar(Pointer(SCREEN_P2), 42 * 40, 0);
  FillChar(Pointer(BUF1_P1), 51 * 40, 0);
  FillChar(Pointer(BUF1_P2), 93 * 40, 0);
  FillChar(Pointer(HUD_ADDR), 24 * 40, 0);
end;

procedure InitPMG;
begin
  FillChar(Pointer(PMG_BASE), $0800, 0);
  pmbase := Hi(PMG_BASE);
  gractl := 3;
  pcolr0 := $1E;    { bright gold crosshair }
  pcolr1 := $36;
  sizep0 := 0;
  gprior := $01;    { players above playfield }
  prevP0Y := 80;
end;

procedure UpdateCrosshairPMG;
var
  p0: PByte;
  i, py: Byte;
begin
  p0 := Pointer(PMG_BASE + $0400 + prevP0Y);
  for i := 0 to 8 do
  begin
    p0^ := 0;
    Inc(p0);
  end;

  py := cy + 28;
  p0 := Pointer(PMG_BASE + $0400 + py);
  for i := 0 to 8 do
  begin
    p0^ := CROSS[i];
    Inc(p0);
  end;
  prevP0Y := py;
  hposp0 := cx + 45;
end;

{ =========================================================================
  Fast 6502 ASM 2bpp Rendering + Dirty-Rect Restore
  ========================================================================= }

procedure FastCopyN(src, dst: Word; n: Byte);
begin
  if n = 0 then Exit;
  zpSrc := src;
  zpDst := dst;
  zpCnt := n - 1;
  asm {
    ldy $E6
fcp_lp:
    lda ($E0),y
    sta ($E2),y
    dey
    bpl fcp_lp
  };
end;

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

procedure FastBlitRow(src, msk, dst: Word; wb: Byte);
begin
  if wb = 0 then Exit;
  zpSrc := src;
  zpMsk := msk;
  zpDst := dst;
  zpCnt := wb - 1;
  asm {
    ldy $E6
fbl_lp:
    lda ($E2),y
    and ($E4),y
    ora ($E0),y
    sta ($E2),y
    dey
    bpl fbl_lp
  };
end;

procedure AddDirty(xb, yb, wb, hb: Byte);
var
  idx, maxw, maxh: Byte;
begin
  if (xb >= SCR_WB) or (yb >= SCR_H) or (wb = 0) or (hb = 0) then Exit;
  if dirtyCnt[curBuf] >= MAX_DIRTY then
  begin
    bufScrollX[curBuf] := $FF;
    Exit;
  end;
  maxw := SCR_WB - xb;
  if wb > maxw then wb := maxw;
  maxh := SCR_H - yb;
  if hb > maxh then hb := maxh;
  idx := dirtyOff + dirtyCnt[curBuf];
  dirtyX[idx] := xb;
  dirtyY[idx] := yb;
  dirtyW[idx] := wb;
  dirtyH[idx] := hb;
  Inc(dirtyCnt[curBuf]);
end;

procedure DrawBackground;
var
  y, len1, dashOff, k, idx, xb, yb, wb, hb, r, sx: Byte;
  rowOff: Word;
  p: PByte;
begin
  if bufScrollX[curBuf] <> scrollX then
  begin
    for y := 0 to BG_TOP_Y - 1 do
      FastFillN(ROW_ADDR[bufOff + y], SCR_WB, $00);

    rowOff := 0;
    if scrollX <= (BG_STRIDE - SCR_WB) then
    begin
      for y := 0 to BG_H - 1 do
      begin
        FastCopyN(Word(@BG_BERLIN_DATA[rowOff + scrollX]), ROW_ADDR[bufOff + BG_TOP_Y + y], SCR_WB);
        Inc(rowOff, BG_STRIDE);
      end;
    end
    else
    begin
      len1 := BG_STRIDE - scrollX;
      for y := 0 to BG_H - 1 do
      begin
        FastCopyN(Word(@BG_BERLIN_DATA[rowOff + scrollX]), ROW_ADDR[bufOff + BG_TOP_Y + y], len1);
        FastCopyN(Word(@BG_BERLIN_DATA[rowOff]), ROW_ADDR[bufOff + BG_TOP_Y + y] + len1, SCR_WB - len1);
        Inc(rowOff, BG_STRIDE);
      end;
    end;

    for y := BG_TOP_Y + BG_H to GY - 1 do
      FastFillN(ROW_ADDR[bufOff + y], SCR_WB, $00);

    FastFillN(ROW_ADDR[bufOff + GY], SCR_WB, $AA);

    for y := GY + 1 to SCR_H - 1 do
      FastFillN(ROW_ADDR[bufOff + y], SCR_WB, $55);

    dashOff := (4 - (scrollX and 3)) and 3;
    p := Pointer(ROW_ADDR[bufOff + GY + 6] + dashOff);
    for y := 0 to 9 do
    begin
      p^ := $AA;
      Inc(p, 4);
    end;

    bufScrollX[curBuf] := scrollX;
    dirtyCnt[curBuf] := 0;
  end
  else if dirtyCnt[curBuf] > 0 then
  begin
    dashOff := (4 - (scrollX and 3)) and 3;
    for k := 0 to dirtyCnt[curBuf] - 1 do
    begin
      idx := dirtyOff + k;
      xb := dirtyX[idx];
      yb := dirtyY[idx];
      wb := dirtyW[idx];
      hb := dirtyH[idx];
      for r := yb to yb + hb - 1 do
      begin
        if (r < BG_TOP_Y) or ((r >= BG_TOP_Y + BG_H) and (r < GY)) then
          FastFillN(ROW_ADDR[bufOff + r] + xb, wb, $00)
        else if r = GY then
          FastFillN(ROW_ADDR[bufOff + r] + xb, wb, $AA)
        else if r > GY then
        begin
          FastFillN(ROW_ADDR[bufOff + r] + xb, wb, $55);
          if r = GY + 6 then
            for sx := xb to xb + wb - 1 do
              if (sx and 3) = dashOff then
                Poke(ROW_ADDR[bufOff + r] + sx, $AA);
        end
        else
        begin
          rowOff := Word(r - BG_TOP_Y) * BG_STRIDE;
          sx := (scrollX + xb) and 63;
          if sx + wb <= BG_STRIDE then
            FastCopyN(Word(@BG_BERLIN_DATA[rowOff + sx]), ROW_ADDR[bufOff + r] + xb, wb)
          else
          begin
            len1 := BG_STRIDE - sx;
            FastCopyN(Word(@BG_BERLIN_DATA[rowOff + sx]), ROW_ADDR[bufOff + r] + xb, len1);
            FastCopyN(Word(@BG_BERLIN_DATA[rowOff]), ROW_ADDR[bufOff + r] + xb + len1, wb - len1);
          end;
        end;
      end;
    end;
    dirtyCnt[curBuf] := 0;
  end;
end;

procedure BlitMasked(xByte, topY, wb, h: Byte; dataPtr, maskPtr: PByte);
var
  r, cwb: Byte;
  yy: SmallInt;
  srcA, mskA: Word;
begin
  if xByte >= SCR_WB then Exit;
  cwb := wb;
  if xByte + cwb > SCR_WB then cwb := SCR_WB - xByte;
  AddDirty(xByte, topY, cwb, h);
  srcA := Word(dataPtr);
  mskA := Word(maskPtr);
  for r := 0 to h - 1 do
  begin
    yy := SmallInt(topY) + SmallInt(r);
    if (yy >= 0) and (yy < SCR_H) then
      FastBlitRow(srcA, mskA, ROW_ADDR[bufOff + Byte(yy)] + xByte, cwb);
    Inc(srcA, wb);
    Inc(mskA, wb);
  end;
end;

procedure PlotPixel(x, y, col: Byte);
var
  p: PByte;
  sh, msk: Byte;
begin
  if (x >= SCR_W) or (y >= SCR_H) then Exit;
  p := Pointer(ROW_ADDR[bufOff + y] + (x shr 2));
  sh := (3 - (x and 3)) shl 1;
  msk := not (3 shl sh);
  p^ := (p^ and msk) or ((col and 3) shl sh);
end;

procedure DrawWalkerGun;
var
  i: Byte;
  dx, dy, fx, fy, ox, oy: SmallInt;
  px, py: Byte;
begin
  ox := SmallInt(wx) + 9;
  oy := GY - 29;
  dx := SmallInt(cx) - ox;
  dy := SmallInt(cy) - oy;
  while (dx > 20) or (dx < -20) or (dy > 20) or (dy < -20) do
  begin
    if dx < 0 then dx := -((-dx) shr 1) else dx := dx shr 1;
    if dy < 0 then dy := -((-dy) shr 1) else dy := dy shr 1;
  end;
  fx := ox shl 4;
  fy := oy shl 4;
  px := Byte(ox);
  py := Byte(oy);
  for i := 1 to 8 do
  begin
    fx := fx + dx;
    fy := fy + dy;
    if (fx >= 0) and (fy >= 0) then
    begin
      px := Byte(fx shr 4);
      py := Byte(fy shr 4);
      PlotPixel(px, py, 3);
    end;
  end;
  if fireCool >= 4 then
  begin
    PlotPixel(px, py, 3);
    if px > 0 then PlotPixel(px - 1, py, 2);
    if py > 0 then PlotPixel(px, py - 1, 3);
  end;
  if wx >= 16 then AddDirty((wx - 16) shr 2, GY - 48, 12, 32)
  else AddDirty(0, GY - 48, 12, 32);
end;

procedure DrawSniperWindow(sx, sy, flash: Byte);
var
  r, c: Byte;
  p: PByte;
begin
  AddDirty(sx shr 2, sy - 6, 3, 12);
  { Dark window recess (8x10) }
  for r := 0 to 9 do
  begin
    if (sy - 6 + r) < SCR_H then
    begin
      p := Pointer(ROW_ADDR[bufOff + sy - 6 + r] + (sx shr 2));
      for c := 0 to 1 do
      begin
        if ((sx shr 2) + c) < SCR_WB then p^ := $00;
        Inc(p);
      end;
    end;
  end;
  BlitMasked(sx shr 2, sy - 5, SOL_WB, SOL_H, @SPR_SOL_0_D[0], @SPR_SOL_0_M[0]);
  { Window sill + rifle barrel + muzzle flash }
  for c := 0 to 7 do PlotPixel(sx + c, sy + 4, 2);
  PlotPixel(sx + 6, sy - 2, 3);
  PlotPixel(sx + 7, sy - 2, 3);
  if flash > 0 then
  begin
    PlotPixel(sx + 8, sy - 3, 3);
    PlotPixel(sx + 9, sy - 2, 3);
  end;
end;

procedure DrawEntities;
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
        if carArmed[i] <> 0 then
          PlotPixel(carSx[i] + 8, GY - CAR_H - 1, 3);
      end;
  end;

  { Walker body }
  wf := 0;
  if walkDir <> 0 then
    wf := 1 + ((walkerFrame shr 1) and 3);
  if flashTimer > 0 then
    color2 := $38
  else
    color2 := ZONE_PAL_BERLIN[3];

  case wf of
    0: BlitMasked(wx shr 2, GY - WALKER_H + 1, WALKER_WB, WALKER_H, @SPR_WALKER_0_D[0], @SPR_WALKER_0_M[0]);
    1: BlitMasked(wx shr 2, GY - WALKER_H + 1, WALKER_WB, WALKER_H, @SPR_WALKER_1_D[0], @SPR_WALKER_1_M[0]);
    2: BlitMasked(wx shr 2, GY - WALKER_H + 1, WALKER_WB, WALKER_H, @SPR_WALKER_2_D[0], @SPR_WALKER_2_M[0]);
    3: BlitMasked(wx shr 2, GY - WALKER_H + 1, WALKER_WB, WALKER_H, @SPR_WALKER_3_D[0], @SPR_WALKER_3_M[0]);
    4: BlitMasked(wx shr 2, GY - WALKER_H + 1, WALKER_WB, WALKER_H, @SPR_WALKER_4_D[0], @SPR_WALKER_4_M[0]);
  end;
  DrawWalkerGun;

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
      if expTimer[i] > 6 then
        BlitMasked(expX[i] shr 2, expY[i], EXP_WB, EXP_H, @SPR_EXP_0_D[0], @SPR_EXP_0_M[0])
      else if expTimer[i] > 3 then
        BlitMasked(expX[i] shr 2, expY[i], EXP_WB, EXP_H, @SPR_EXP_1_D[0], @SPR_EXP_1_M[0])
      else
        BlitMasked(expX[i] shr 2, expY[i], EXP_WB, EXP_H, @SPR_EXP_2_D[0], @SPR_EXP_2_M[0]);
    end;

  { Projectiles }
  for i := 0 to MAX_SH - 1 do
    if pshAct[i] <> 0 then
    begin
      AddDirty(pshX[i] shr 2, pshY[i], 2, 1);
      PlotPixel(pshX[i], pshY[i], 3);
      PlotPixel(pshX[i] + 1, pshY[i], 3);
    end;
  for i := 0 to MAX_ES - 1 do
    if eshAct[i] <> 0 then
    begin
      AddDirty(eshX[i] shr 2, eshY[i], 1, 2);
      PlotPixel(eshX[i], eshY[i], 3);
      PlotPixel(eshX[i], eshY[i] + 1, 2);
    end;
end;

{ =========================================================================
  3x5 Pixel HUD Renderer (16-bit Word font indexing!)
  ========================================================================= }

procedure HudPixel(x, y, col: Byte);
var
  p: PByte;
  sh, msk: Byte;
begin
  if (x >= SCR_W) or (y >= 24) then Exit;
  p := Pointer(HUD_ADDR + Word(y) * SCR_WB + (x shr 2));
  sh := (3 - (x and 3)) shl 1;
  msk := not (3 shl sh);
  p^ := (p^ and msk) or ((col and 3) shl sh);
end;

procedure HudChar(ch: Char; x, y, col: Byte);
var
  idx: Word;
  r, c, bits: Byte;
begin
  if (Ord(ch) < 32) or (Ord(ch) > 95) then Exit;
  idx := Word(Ord(ch) - 32) * 5;
  for r := 0 to 4 do
  begin
    bits := HUD_FONT_DATA[idx + r];
    for c := 0 to 2 do
      if (bits and (4 shr c)) <> 0 then
        HudPixel(x + c, y + r, col);
  end;
end;

procedure HudText(s: string; x, y, col: Byte);
var
  i: Byte;
begin
  for i := 1 to Length(s) do
  begin
    HudChar(s[i], x, y, col);
    Inc(x, 4);
  end;
end;

procedure HudScore6(val: Word; x, y, col: Byte);
const
  POW10: array[0..3] of Word = (10000, 1000, 100, 10);
var
  k, d: Byte;
  stepVal: Word;
begin
  HudChar('0', x, y, col);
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
    HudChar(Chr(48 + d), x, y, col);
    Inc(x, 4);
  end;
  HudChar(Chr(48 + Byte(val)), x, y, col);
end;

procedure HudBar(x, y, width, val, col: Byte);
var
  i, filled: Byte;
begin
  filled := (Word(width) * val) div 100;
  for i := 0 to width - 1 do
  begin
    if i < filled then
    begin
      HudPixel(x + i, y, col);
      HudPixel(x + i, y + 1, col);
      HudPixel(x + i, y + 2, col);
    end
    else
    begin
      HudPixel(x + i, y, 0);
      HudPixel(x + i, y + 1, 0);
      HudPixel(x + i, y + 2, 0);
    end;
  end;
end;

procedure DrawHud;
begin
  FillChar(Pointer(HUD_ADDR), 40, $AA);
  FillChar(Pointer(HUD_ADDR + 40), 880, $55);
  FillChar(Pointer(HUD_ADDR + 920), 40, $00);

  HudText('BERLIN', 3, 3, 3);
  HudChar(Chr(49 + zoneLeg), 31, 3, 3);
  HudText('/2', 35, 3, 3);

  HudText('W', 54, 3, 3);
  HudChar(Chr(48 + waveNum), 58, 3, 3);
  HudText('/4', 62, 3, 3);

  HudText('LIVES ', 98, 3, 3);
  HudChar(Chr(48 + lives), 122, 3, 3);

  HudText('HEAT', 3, 10, 3);
  if overheated <> 0 then
    HudBar(22, 11, 36, Byte(heat), 3)
  else
    HudBar(22, 11, 36, Byte(heat), 2);

  HudText('SHD', 70, 10, 3);
  HudBar(85, 11, 44, Byte(shield), 3);

  if gameState = ST_CLEAR then
    HudText('STAGE 1 CLEAR-RET', 3, 17, 3)
  else if gameState = ST_OVER then
    HudText('GAME OVER-RET', 3, 17, 3)
  else if (bombTimer > 0) or (climberAct <> 0) then
    HudText('SHAKE Z/X-BOMB!', 3, 17, 3)
  else if trainAct <> 0 then
    HudText('ARMORED TRAIN', 3, 17, 3)
  else if overheated <> 0 then
    HudText('OVERHEATED', 3, 17, 3)
  else
    HudText('Z/X MOVE FIRE', 3, 17, 3);

  HudText('PTS ', 102, 17, 3);
  HudScore6(score, 118, 17, 3);
  hudDirty := 0;
end;

{ =========================================================================
  SIOV Disk Loader (reads BERLINB 256x96 strip from ATR WLK1 catalog)
  ========================================================================= }

function ReadSector256(sec, bufAddr: Word): Boolean;
begin
  Poke($0300, $31);          { DDEVIC = D1: }
  Poke($0301, $01);          { DUNIT = 1 }
  Poke($0302, $52);          { DCOMND = 'R' }
  Poke($0303, $40);          { DSTATS = read }
  Poke($0304, Lo(bufAddr));  { DBUFLO }
  Poke($0305, Hi(bufAddr));  { DBUFHI }
  Poke($0306, $07);          { DTIMLO }
  Poke($0308, $00);          { DBYTLO }
  Poke($0309, $01);          { DBYTHI = 256 bytes }
  Poke($030A, Lo(sec));      { DAUX1 }
  Poke($030B, Hi(sec));      { DAUX2 }
  asm { jsr $E459 };
  Result := Peek($0303) < $80;
end;

procedure LoadZoneStripFromATR(tag7: string);
var
  cnt, i, k, scnt: Byte;
  entOff, startSec, dstAddr: Word;
  matched: Boolean;
begin
  NMIEN_HW := $40;
  sdmctl := 0;
  if ReadSector256(4, SIO_DIR) then
  begin
    if (Peek(SIO_DIR) = Ord('W')) and (Peek(SIO_DIR + 1) = Ord('L'))
       and (Peek(SIO_DIR + 2) = Ord('K')) and (Peek(SIO_DIR + 3) = Ord('1')) then
    begin
      cnt := Peek(SIO_DIR + 4);
      if cnt > 15 then cnt := 15;
      for i := 0 to cnt - 1 do
      begin
        entOff := SIO_DIR + 8 + Word(i) * 16;
        matched := True;
        for k := 1 to 7 do
          if Peek(entOff + k - 1) <> Ord(tag7[k]) then
            matched := False;
        if matched then
        begin
          startSec := Peek(entOff + 8) + (Word(Peek(entOff + 9)) shl 8);
          scnt := Peek(entOff + 10);
          if scnt > 24 then scnt := 24;
          dstAddr := Word(@BG_BERLIN_DATA[0]);
          for k := 0 to scnt - 1 do
          begin
            if not ReadSector256(startSec + k, dstAddr) then Break;
            Inc(dstAddr, 256);
          end;
          Break;
        end;
      end;
    end;
  end;
  sdmctl := $3E;
  NMIEN_HW := $C0;
  bufScrollX[0] := $FF;
  bufScrollX[1] := $FF;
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
      if ey > 4 then expY[i] := ey - 4 else expY[i] := 0;
      expTimer[i] := 9;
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
    tankX[0] := 8;
    tankHp[0] := 4;
    tankCd[0] := 55;
    mineAct[0] := 1;
    mineX[0] := 84 + (num * 6);
  end;
  if (leg = 1) and (num = 4) then
  begin
    tankAct[1] := 1;
    tankX[1] := 28;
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
  shield := 100;
  heat := 0;
  overheated := 0;
  fireCool := 0;
  walkDir := 0;
  walkerFrame := 0;
  stepTimer := 0;
  flashTimer := 0;
  scrollX := 0;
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

  for i := 0 to MAX_SOL - 1 do solAct[i] := 0;
  for i := 0 to MAX_TANK - 1 do tankAct[i] := 0;
  for i := 0 to MAX_MINE - 1 do mineAct[i] := 0;
  for i := 0 to MAX_SNIPER - 1 do snAct[i] := 0;
  for i := 0 to MAX_BOMB - 1 do bombAct[i] := 0;
  for i := 0 to MAX_PARA - 1 do paraAct[i] := 0;
  for i := 0 to MAX_EXP - 1 do expAct[i] := 0;
  for i := 0 to MAX_SH - 1 do pshAct[i] := 0;
  for i := 0 to MAX_ES - 1 do eshAct[i] := 0;

  bufScrollX[0] := $FF;
  bufScrollX[1] := $FF;
  dirtyCnt[0] := 0;
  dirtyCnt[1] := 0;

  { Immediately deploy Wave 1 so action begins right on boot! }
  SpawnWave(0, 1);
  hudDirty := 1;
end;

procedure CountAlive;
var
  i: Byte;
begin
  aliveCnt := 0;
  for i := 0 to MAX_SOL - 1 do
    if solAct[i] <> 0 then Inc(aliveCnt);
  for i := 0 to MAX_TANK - 1 do
    if tankAct[i] <> 0 then Inc(aliveCnt);
  for i := 0 to MAX_SNIPER - 1 do
    if snAct[i] <> 0 then Inc(aliveCnt);
  for i := 0 to MAX_PARA - 1 do
    if paraAct[i] <> 0 then Inc(aliveCnt);
  if heliAct <> 0 then Inc(aliveCnt);
  if climberAct <> 0 then Inc(aliveCnt);
  if bombTimer > 0 then Inc(aliveCnt);
  if bomberAct <> 0 then Inc(aliveCnt);
  if planeAct <> 0 then Inc(aliveCnt);
  if truckAct <> 0 then Inc(aliveCnt);
  if towerAct <> 0 then Inc(aliveCnt);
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
      pshX[i] := wx + 5;
      pshY[i] := GY - 29;
      ddx := SmallInt(cx) - SmallInt(pshX[i]);
      ddy := SmallInt(cy) - SmallInt(pshY[i]);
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
        if zoneLeg <> 0 then LoadZoneStripFromATR('BERLINA');
        ResetGame;
        Exit;
      end;
  end;

  if (STRIG0 = 0) and (gameState = ST_PLAY) then
    FirePlayerShot;
end;

procedure UpdateGame;
var
  i, j, deadCars: Byte;
  nx, ny: SmallInt;
begin
  if gameState <> ST_PLAY then Exit;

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

  { Animated explosion timers }
  for i := 0 to MAX_EXP - 1 do
    if expAct[i] <> 0 then
    begin
      Dec(expTimer[i]);
      if expTimer[i] = 0 then expAct[i] := 0;
    end;

  { Walker movement + scroll + stomp infantry + mine step }
  if walkDir <> 0 then
  begin
    Inc(walkerFrame);
    if walkDir < 0 then
    begin
      scrollX := (scrollX - 1) and 63;
      if wx > 88 then Dec(wx, 2);
    end
    else
    begin
      scrollX := (scrollX + 1) and 63;
      if wx < 136 then Inc(wx, 2);
    end;

    if stepTimer = 0 then
    begin
      PokeyPlay(SFX_STEP, 3);
      stepTimer := 8;
    end
    else
      Dec(stepTimer);

    for i := 0 to MAX_SOL - 1 do
      if (solAct[i] <> 0) and (Abs(SmallInt(solX[i]) - SmallInt(wx + 8)) < 12) then
      begin
        solAct[i] := 0;
        Inc(score, 100);
        hudDirty := 1;
        PokeyPlay(SFX_SOLDIER, 6);
      end;

    for i := 0 to MAX_MINE - 1 do
      if (mineAct[i] <> 0) and (Abs(SmallInt(mineX[i]) - SmallInt(wx + 8)) < 10) then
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
    if Abs(SmallInt(crateX) - SmallInt(wx + 8)) < 14 then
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
      else
      begin
        planeDrop := 38;
        if planeX < 108 then
          for i := 0 to MAX_PARA - 1 do
            if paraAct[i] = 0 then
            begin
              paraAct[i] := 1;
              paraX[i] := planeX + 6;
              paraY[i] := planeY + 8;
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
        paraAct[i] := 0;
        for j := 0 to MAX_SOL - 1 do
          if solAct[j] = 0 then
          begin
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
      if (Abs(SmallInt(bombX[i]) - SmallInt(wx + 10)) < 12)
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
      if truckX < 28 then Inc(truckX)
      else
      begin
        truckParked := 1;
        truckCd := 15;
      end;
    end
    else if truckCargo > 0 then
    begin
      if truckCd > 0 then Dec(truckCd)
      else
      begin
        truckCd := 28;
        for i := 0 to MAX_SOL - 1 do
          if solAct[i] = 0 then
          begin
            solAct[i] := 1;
            solX[i] := truckX + 16;
            solCd[i] := 50;
            Dec(truckCargo);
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
      if tankX[i] < 56 then tankX[i] := tankX[i] + 1;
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
    if deadCars = MAX_CAR then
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

        { Hit infantry }
        for j := 0 to MAX_SOL - 1 do
          if (solAct[j] <> 0) and (Abs(SmallInt(pshX[i]) - SmallInt(solX[j] + 4)) < 8)
             and (Abs(SmallInt(pshY[i]) - SmallInt(GY - 5)) < 10) then
          begin
            solAct[j] := 0;
            pshAct[i] := 0;
            Inc(score, 100);
            hudDirty := 1;
            PokeyPlay(SFX_SOLDIER, 6);
          end;

        { Hit snipers }
        if pshAct[i] <> 0 then
          for j := 0 to MAX_SNIPER - 1 do
            if (snAct[j] <> 0) and (Abs(SmallInt(pshX[i]) - SmallInt(snX[j] + 4)) < 8)
               and (Abs(SmallInt(pshY[i]) - SmallInt(snY[j])) < 9) then
            begin
              snAct[j] := 0;
              pshAct[i] := 0;
              Inc(score, 150);
              hudDirty := 1;
              SpawnExplosion(snX[j] + 4, snY[j]);
              PokeyPlay(SFX_SOLDIER, 6);
            end;

        { Hit climber }
        if (pshAct[i] <> 0) and (climberAct <> 0)
           and (Abs(SmallInt(pshX[i]) - SmallInt(climberX + 4)) < 8)
           and (Abs(SmallInt(pshY[i]) - SmallInt(climberY + 5)) < 10) then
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
            if (paraAct[j] <> 0) and (Abs(SmallInt(pshX[i]) - SmallInt(paraX[j] + 4)) < 8)
               and (Abs(SmallInt(pshY[i]) - SmallInt(paraY[j] + 6)) < 10) then
            begin
              paraAct[j] := 0;
              pshAct[i] := 0;
              Inc(score, 100);
              hudDirty := 1;
              PokeyPlay(SFX_SOLDIER, 6);
            end;

        { Hit plane }
        if (pshAct[i] <> 0) and (planeAct <> 0)
           and (Abs(SmallInt(pshX[i]) - SmallInt(planeX + 10)) < 12)
           and (Abs(SmallInt(pshY[i]) - SmallInt(planeY + 4)) < 8) then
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
        if (pshAct[i] <> 0) and (bomberAct <> 0)
           and (Abs(SmallInt(pshX[i]) - SmallInt(bomberX + 14)) < 16)
           and (Abs(SmallInt(pshY[i]) - SmallInt(bomberY + 6)) < 10) then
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
        if (pshAct[i] <> 0) and (heliAct <> 0)
           and (Abs(SmallInt(pshX[i]) - SmallInt(heliX + 8)) < 10)
           and (Abs(SmallInt(pshY[i]) - SmallInt(heliY + 6)) < 10) then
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
        if (pshAct[i] <> 0) and (truckAct <> 0)
           and (Abs(SmallInt(pshX[i]) - SmallInt(truckX + 12)) < 14)
           and (Abs(SmallInt(pshY[i]) - SmallInt(GY - 6)) < 10) then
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
        if (pshAct[i] <> 0) and (towerAct <> 0)
           and (Abs(SmallInt(pshX[i]) - SmallInt(towerX + 8)) < 10)
           and (pshY[i] >= GY - TOWER_H) then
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
        if pshAct[i] <> 0 then
          for j := 0 to MAX_TANK - 1 do
            if (tankAct[j] <> 0) and (Abs(SmallInt(pshX[i]) - SmallInt(tankX[j] + 8)) < 12)
               and (Abs(SmallInt(pshY[i]) - SmallInt(GY - 6)) < 10) then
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
            end;

        { Hit mines }
        if pshAct[i] <> 0 then
          for j := 0 to MAX_MINE - 1 do
            if (mineAct[j] <> 0) and (Abs(SmallInt(pshX[i]) - SmallInt(mineX[j] + 4)) < 8)
               and (pshY[i] >= GY - 10) then
            begin
              mineAct[j] := 0;
              pshAct[i] := 0;
              Inc(score, 25);
              hudDirty := 1;
              SpawnExplosion(mineX[j] + 4, GY - 4);
              PokeyPlay(SFX_BLAST, 8);
            end;

        { Shoot supply crate }
        if (pshAct[i] <> 0) and (crateAct <> 0)
           and (Abs(SmallInt(pshX[i]) - SmallInt(crateX + 4)) < 10)
           and (Abs(SmallInt(pshY[i]) - SmallInt(crateY - 6)) < 12) then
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
               and (pshX[i] >= carSx[j])
               and (pshX[i] < carSx[j] + 20)
               and (pshY[i] >= GY - CAR_H - 4) then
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
  if trainAct = 0 then
  begin
    CountAlive;
    if aliveCnt = 0 then
    begin
      if waveTimer > 0 then
        Dec(waveTimer)
      else if waveNum < 4 then
      begin
        Inc(waveNum);
        SpawnWave(zoneLeg, waveNum);
        waveTimer := 20;
      end
      else if zoneLeg = 0 then
      begin
        zoneLeg := 1;
        waveNum := 1;
        LoadZoneStripFromATR('BERLINB');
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

  { Disable internal Atari BASIC ROM ($A000..$BFFF becomes RAM!) }
  Poke($D301, Peek($D301) or $02);
  Poke($03F8, 1);
  Poke($0244, 0);

  color4 := ZONE_PAL_BERLIN[0];
  color0 := ZONE_PAL_BERLIN[1];
  color1 := ZONE_PAL_BERLIN[2];
  color2 := ZONE_PAL_BERLIN[3];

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
  DrawHud;
  UpdateCrosshairPMG;

  sdlstl := DL_ADDR;
  Pause;
  sdmctl := $3E;

  curBuf := 1;
  bufOff := 144;
  dirtyOff := MAX_DIRTY;
  frameCnt := 0;
  repeat
    Inc(frameCnt);
    PokeyTick;
    UpdateInput;
    UpdateGame;

    DrawBackground;
    DrawEntities;
    if curBuf = 0 then sdlstl := DL_ADDR else sdlstl := DL1_ADDR;
    Pause;
    UpdateCrosshairPMG;
    if hudDirty <> 0 then
      DrawHud;
    if curBuf = 0 then
    begin
      curBuf := 1;
      bufOff := 144;
      dirtyOff := MAX_DIRTY;
    end
    else
    begin
      curBuf := 0;
      bufOff := 0;
      dirtyOff := 0;
    end;
  until False;
end.
