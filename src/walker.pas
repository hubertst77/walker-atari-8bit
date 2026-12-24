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
    $0680 - $069F : DLI routine (switches palette to copper/cream HUD)
    $2000 - $7FFF : Program code + embedded Stage 1 2bpp assets
    $8800 - $8FFF : PMG Base (2 KB aligned, single-line PMG)
    $9000 - $9FEF : Playfield rows 0..101   (102 * 40 = 4080 B, before $A000!)
    $A000 - $A68F : Playfield rows 102..143 ( 42 * 40 = 1680 B, at $A000 4KB boundary!)
    $A800 - $ABBF : HUD ANTIC Mode E        ( 24 * 40 =  960 B)
    $AC00 - $ACB0 : Display List
}
program Walker;

uses atari, wsound;

{$i generated/tables.inc}
{$i generated/stage1_assets.inc}

const
  DLI_ADDR    = $0680;
  PMG_BASE    = $8800;
  SCREEN_ADDR = $9000;   { rows 0..101: 4080 B ($9000..$9FEF) }
  SCREEN_P2   = $A000;   { rows 102..143: 1680 B ($A000..$A68F) }
  HUD_ADDR    = $A800;   { 24 * 40 = 960 B ($A800..$ABBF) }
  DL_ADDR     = $AC00;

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
  ROW_ADDR: array[0..143] of Word;
  hudBuf: array[0..959] of Byte;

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

procedure BuildDisplayList;
var
  i: Byte;
begin
  dlPtr := Pointer(DL_ADDR);
  DlEmit($70); DlEmit($70); DlEmit($70);   { 24 blank top lines }
  DlEmit($4E); DlEmitWord(SCREEN_ADDR);    { rows 0..101 (4080 B: $9000..$9FEF) }
  for i := 1 to 101 do
    DlEmit($0E);
  DlEmit($4E); DlEmitWord(SCREEN_P2);      { rows 102..143 (1680 B: $A000..$A68F) }
  for i := 103 to 143 do
    DlEmit($0E);
  DlEmit($90);                             { 2 blank separator lines + DLI }
  DlEmit($4E); DlEmitWord(HUD_ADDR);       { HUD 24 lines Mode E }
  for i := 1 to 23 do
    DlEmit($0E);
  DlEmit($41); DlEmitWord(DL_ADDR);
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
end;

procedure ClearVideoRAM;
begin
  FillChar(Pointer(SCREEN_ADDR), 102 * 40, 0);
  FillChar(Pointer(SCREEN_P2), 42 * 40, 0);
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
  Fast 2bpp Software Rendering (Move + FillChar)
  ========================================================================= }

procedure DrawBackground;
var
  y, len1, dashOff: Byte;
  rowOff: Word;
  p: PByte;
begin
  FillChar(Pointer(SCREEN_ADDR), BG_TOP_Y * SCR_WB, $00);

  rowOff := 0;
  if scrollX <= (BG_STRIDE - SCR_WB) then
  begin
    for y := 0 to BG_H - 1 do
    begin
      Move(@BG_BERLIN_DATA[rowOff + scrollX], Pointer(ROW_ADDR[BG_TOP_Y + y]), SCR_WB);
      Inc(rowOff, BG_STRIDE);
    end;
  end
  else
  begin
    len1 := BG_STRIDE - scrollX;
    for y := 0 to BG_H - 1 do
    begin
      Move(@BG_BERLIN_DATA[rowOff + scrollX], Pointer(ROW_ADDR[BG_TOP_Y + y]), len1);
      Move(@BG_BERLIN_DATA[rowOff], Pointer(ROW_ADDR[BG_TOP_Y + y] + len1), SCR_WB - len1);
      Inc(rowOff, BG_STRIDE);
    end;
  end;

  for y := BG_TOP_Y + BG_H to GY - 1 do
    FillChar(Pointer(ROW_ADDR[y]), SCR_WB, $00);

  FillChar(Pointer(ROW_ADDR[GY]), SCR_WB, $AA);

  for y := GY + 1 to SCR_H - 1 do
    FillChar(Pointer(ROW_ADDR[y]), SCR_WB, $55);

  dashOff := (4 - (scrollX and 3)) and 3;
  p := Pointer(ROW_ADDR[GY + 6] + dashOff);
  for y := 0 to 9 do
  begin
    p^ := $AA;
    Inc(p, 4);
  end;
end;

procedure BlitMasked(xByte, topY, wb, h: Byte; dataPtr, maskPtr: PByte);
var
  r, c: Byte;
  dst: PByte;
  yy: SmallInt;
begin
  for r := 0 to h - 1 do
  begin
    yy := SmallInt(topY) + SmallInt(r);
    if (yy >= 0) and (yy < SCR_H) then
    begin
      dst := Pointer(ROW_ADDR[Byte(yy)] + xByte);
      for c := 0 to wb - 1 do
      begin
        if (xByte + c) < SCR_WB then
          dst^ := (dst^ and maskPtr^) or dataPtr^;
        Inc(dst);
        Inc(dataPtr);
        Inc(maskPtr);
      end;
    end
    else
    begin
      Inc(dataPtr, wb);
      Inc(maskPtr, wb);
    end;
  end;
end;

procedure PlotPixel(x, y, col: Byte);
var
  p: PByte;
  sh, msk: Byte;
begin
  if (x >= SCR_W) or (y >= SCR_H) then Exit;
  p := Pointer(ROW_ADDR[y] + (x shr 2));
  sh := (3 - (x and 3)) shl 1;
  msk := not (3 shl sh);
  p^ := (p^ and msk) or ((col and 3) shl sh);
end;

procedure DrawWalkerGun;
var
  i: Byte;
  dx, dy, px, py, ox, oy: SmallInt;
begin
  ox := SmallInt(wx) + 9;
  oy := GY - 29;
  dx := SmallInt(cx) - ox;
  dy := SmallInt(cy) - oy;
  for i := 1 to 8 do
  begin
    px := ox + ((dx * SmallInt(i)) div 22);
    py := oy + ((dy * SmallInt(i)) div 22);
    if (px >= 0) and (px < SCR_W) and (py >= 0) and (py < SCR_H) then
      PlotPixel(Byte(px), Byte(py), 3);
  end;
end;

procedure DrawEntities;
var
  i, wf, sxb: Byte;
begin
  { Mines }
  for i := 0 to MAX_MINE - 1 do
    if mineAct[i] <> 0 then
      BlitMasked(mineX[i] shr 2, GY - MINE_H + 1, MINE_WB, MINE_H,
                 @SPR_MINE_D[0], @SPR_MINE_M[0]);

  { Supply crate }
  if crateAct <> 0 then
    BlitMasked(crateX shr 2, crateY - CRATE_H, CRATE_WB, CRATE_H,
               @SPR_CRATE_D[0], @SPR_CRATE_M[0]);

  { Helicopter }
  if heliAct <> 0 then
  begin
    if (frameCnt and 4) = 0 then
      BlitMasked(heliX shr 2, heliY, HELI_WB, HELI_H, @SPR_HELI_0_D[0], @SPR_HELI_0_M[0])
    else
      BlitMasked(heliX shr 2, heliY, HELI_WB, HELI_H, @SPR_HELI_1_D[0], @SPR_HELI_1_M[0]);
  end;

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

  { Projectiles }
  for i := 0 to MAX_SH - 1 do
    if pshAct[i] <> 0 then
    begin
      PlotPixel(pshX[i], pshY[i], 3);
      PlotPixel(pshX[i] + 1, pshY[i], 3);
    end;
  for i := 0 to MAX_ES - 1 do
    if eshAct[i] <> 0 then
    begin
      PlotPixel(eshX[i], eshY[i], 3);
      PlotPixel(eshX[i], eshY[i] + 1, 2);
    end;
end;

{ =========================================================================
  3x5 Pixel HUD Renderer (16-bit Word font indexing!)
  ========================================================================= }

procedure HudPixel(x, y, col: Byte);
var
  off: Word;
  sh, msk: Byte;
begin
  if (x >= SCR_W) or (y >= 24) then Exit;
  off := Word(y) * SCR_WB + (x shr 2);
  sh := (3 - (x and 3)) shl 1;
  msk := not (3 shl sh);
  hudBuf[off] := (hudBuf[off] and msk) or ((col and 3) shl sh);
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
  FillChar(@hudBuf[0], 40, $AA);
  FillChar(@hudBuf[40], 880, $55);
  FillChar(@hudBuf[920], 40, $00);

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
  else if trainAct <> 0 then
    HudText('ARMORED TRAIN', 3, 17, 3)
  else if overheated <> 0 then
    HudText('OVERHEATED', 3, 17, 3)
  else
    HudText('Z/X MOVE FIRE', 3, 17, 2);

  HudText('PTS ', 102, 17, 3);
  HudScore6(score, 118, 17, 3);
  Move(@hudBuf[0], Pointer(HUD_ADDR), 960);
  hudDirty := 0;
end;

{ =========================================================================
  Gameplay Logic
  ========================================================================= }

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

procedure SpawnWave(num: Byte);
var
  i: Byte;
begin
  for i := 0 to MAX_SOL - 1 do
    if i < (2 + num) then
    begin
      solAct[i] := 1;
      solX[i] := 8 + i * 14;
      solCd[i] := 25 + i * 10;
    end;

  if num >= 2 then
  begin
    tankAct[0] := 1;
    tankX[0] := 8;
    tankHp[0] := 4;
    tankCd[0] := 55;
  end;

  if num >= 3 then
  begin
    heliAct := 1;
    heliX := 10;
    heliY := 28;
    heliHp := 3;
    heliCd := 45;
  end;

  if num >= 2 then
  begin
    mineAct[0] := 1;
    mineX[0] := 84 + (num * 6);
  end;

  if num = 2 then
  begin
    crateAct := 1;
    crateX := 104;
    crateY := 16;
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

  for i := 0 to MAX_SOL - 1 do solAct[i] := 0;
  for i := 0 to MAX_TANK - 1 do tankAct[i] := 0;
  for i := 0 to MAX_MINE - 1 do mineAct[i] := 0;
  for i := 0 to MAX_SH - 1 do pshAct[i] := 0;
  for i := 0 to MAX_ES - 1 do eshAct[i] := 0;

  { Immediately deploy Wave 1 so action begins right on boot! }
  SpawnWave(1);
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
  if heliAct <> 0 then Inc(aliveCnt);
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
    else if (heldKey = KEY_SPACE) and (gameState = ST_PLAY) then FirePlayerShot;
  end;

  latchKey := CH;
  if latchKey <> KEY_NONE then
  begin
    CH := KEY_NONE;
    if (latchKey and $3F) = KEY_RETURN then
      if gameState <> ST_PLAY then
      begin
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
        PokeyPlay(SFX_BLAST, 9);
        DamageWalker(20);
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
        SpawnWave(waveNum);
        waveTimer := 20;
      end
      else if zoneLeg = 0 then
      begin
        zoneLeg := 1;
        waveNum := 1;
        SpawnWave(1);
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

  DrawBackground;
  DrawEntities;
  DrawHud;
  UpdateCrosshairPMG;

  Pause;
  sdmctl := $3E;

  frameCnt := 0;
  repeat
    Pause;
    Inc(frameCnt);
    PokeyTick;
    UpdateInput;
    UpdateGame;

    DrawBackground;
    DrawEntities;
    if hudDirty <> 0 then
      DrawHud;
    UpdateCrosshairPMG;
  until False;
end.
