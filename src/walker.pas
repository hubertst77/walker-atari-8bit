{
  Walker Atari 8-bit - Playable Stage 1: BERLIN 1944
  Compiler: Mad-Pascal 1.7.x + MADS
  Target:   Atari 800XL / 65XE / 130XE (64 KB RAM), PAL/NTSC

  Controls:
    Joystick Port 1 (STICK0/STRIG0) : Move crosshair & FIRE
    Z / X (continuous hold!)        : Walk left / right (stomp infantry!)
    SPACE (continuous hold!)        : Fire (alternative to joystick button)
    RETURN                          : Restart after Game Over / Stage Clear

  Memory map (BASIC ROM explicitly disabled via PORTB $D301 bit 1 = 1):
    $0680 - $069F : DLI routine (switches palette to copper/cream HUD)
    $2000 - $7FFF : Program code + embedded Stage 1 2bpp assets
    $8800 - $8FFF : PMG Base (2 KB aligned, single-line PMG)
    $9000 - $A67F : Playfield ANTIC Mode E (144 * 40 = 5760 B, split LMS across $A000)
    $A800 - $ABBF : HUD ANTIC Mode E       ( 24 * 40 =  960 B)
    $AC00 - $ACB0 : Display List
}
program Walker;

uses atari, pokey;

{$i generated/tables.inc}
{$i generated/stage1_assets.inc}

const
  DLI_ADDR    = $0680;
  PMG_BASE    = $8800;   { 2 KB aligned PMG area ($8800..$8FFF) }
  SCREEN_ADDR = $9000;   { 144 * 40 = 5760 bytes ($9000..$A67F) }
  SCREEN_P2   = $9FC8;   { row 100 * 40 = 4000 -> second LMS before $A000 4KB boundary }
  HUD_ADDR    = $A800;   {  24 * 40 =  960 bytes ($A800..$ABBF) }
  DL_ADDR     = $AC00;   { Display List ($AC00..$ACB0) }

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
  MAX_SH      = 3;       { player shots }
  MAX_ES      = 4;       { enemy shots }
  MAX_CAR     = 5;       { armored train cars }

  { Atari POKEY KBCODE ($D209 and $3F) scan codes }
  KEY_Z       = 23;
  KEY_X       = 22;
  KEY_SPACE   = 33;
  KEY_RETURN  = 12;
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

  { 26-byte DLI handler switching playfield colors to copper/cream HUD palette }
  DLI_CODE: array[0..25] of Byte = (
    $48,                   { PHA              }
    $8D, $0A, $D4,         { STA WSYNC        }
    $A9, $10, $8D, $1A, $D0, { LDA #$10; STA COLBK  }
    $A9, $22, $8D, $16, $D0, { LDA #$22; STA COLPF0 }
    $A9, $28, $8D, $17, $D0, { LDA #$28; STA COLPF1 }
    $A9, $1E, $8D, $18, $D0, { LDA #$1E; STA COLPF2 }
    $68,                   { PLA              }
    $40                    { RTI              }
  );

  TRAIN_HP_INIT: array[0..4] of Byte = (10, 11, 9, 5, 8);

type
  TEntity = record
    active: Boolean;
    x, y: Byte;
    hp: Byte;
    cd: Byte;
  end;

  TShot = record
    active: Boolean;
    px, py: Byte;
    dx, dy: SmallInt;
    life: Byte;
  end;

  TTrainCar = record
    hp: Byte;
    armed: Boolean;
    cd: Byte;
    sx: Byte;
  end;

var
  STICK0: Byte absolute $0278;
  STRIG0: Byte absolute $0284;
  CH:     Byte absolute $02FC;
  KBCODE: Byte absolute $D209;
  SKSTAT: Byte absolute $D20F;
  VDSLST: Word absolute $0200;
  NMIEN_HW: Byte absolute $D40E;

  dlPtr: PByte;
  ROW_ADDR: array[0..143] of Word;

  { Game state }
  gameState: Byte;
  zoneLeg: Byte;       { 0 = 1/2, 1 = 2/2 }
  waveNum: Byte;       { 0..4 }
  waveTimer: Byte;
  score: Word;
  lives: Byte;
  shield: SmallInt;
  heat: SmallInt;
  overheated: Boolean;
  fireCool: Byte;
  walkDir: SmallInt;   { -1 left, 0 idle, 1 right }
  walkerFrame: Byte;
  stepTimer: Byte;
  flashTimer: Byte;
  scrollX: Byte;       { 0..63 byte scroll into BG_BERLIN_DATA }
  frameCnt: Byte;

  { Walker & crosshair screen coordinates }
  wx: Byte;            { Walker left X in pixels (92..136) }
  cx, cy: Byte;        { Crosshair screen coords (6..152, 12..124) }
  prevP0Y: Byte;

  { Entities }
  sols:  array[0..MAX_SOL-1] of TEntity;
  tanks: array[0..MAX_TANK-1] of TEntity;
  mines: array[0..MAX_MINE-1] of TEntity;
  heli:  TEntity;
  crateActive: Boolean;
  crateX, crateY: Byte;

  pshots: array[0..MAX_SH-1] of TShot;
  eshots: array[0..MAX_ES-1] of TShot;

  trainActive: Boolean;
  trainCars: array[0..MAX_CAR-1] of TTrainCar;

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
  DlEmit($4E); DlEmitWord(SCREEN_ADDR);    { playfield rows 0..99 (4000 B, no 4KB wrap) }
  for i := 1 to 99 do
    DlEmit($0E);
  DlEmit($4E); DlEmitWord(SCREEN_P2);      { playfield rows 100..143 (1760 B) }
  for i := 101 to 143 do
    DlEmit($0E);
  DlEmit($90);                             { 2 blank separator lines + DLI ($80 | $10) }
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
  NMIEN_HW := $C0;   { Enable VBI + DLI }
end;

procedure InitRowTable;
var
  y: Byte;
begin
  for y := 0 to 143 do
    ROW_ADDR[y] := SCREEN_ADDR + Word(y) * SCR_WB;
end;

procedure ClearVideoRAM;
var
  p: PByte;
  i: Word;
begin
  p := Pointer(SCREEN_ADDR);
  for i := 0 to (144 * 40) - 1 do
  begin
    p^ := 0;
    Inc(p);
  end;
  p := Pointer(HUD_ADDR);
  for i := 0 to (24 * 40) - 1 do
  begin
    p^ := 0;
    Inc(p);
  end;
end;

procedure InitPMG;
var
  p: PByte;
  i: Word;
begin
  p := Pointer(PMG_BASE);
  for i := 0 to $07FF do
  begin
    p^ := 0;
    Inc(p);
  end;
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
  Fast 2bpp Software Rendering
  ========================================================================= }

procedure DrawBackground;
var
  y, bx, srcIdx: Byte;
  dst: PByte;
begin
  dst := Pointer(SCREEN_ADDR);
  for y := 0 to BG_TOP_Y - 1 do
    for bx := 0 to SCR_WB - 1 do
    begin
      dst^ := $00;
      Inc(dst);
    end;

  for y := 0 to BG_H - 1 do
  begin
    dst := Pointer(ROW_ADDR[BG_TOP_Y + y]);
    for bx := 0 to SCR_WB - 1 do
    begin
      srcIdx := (scrollX + bx) and 63;
      dst^ := BG_BERLIN_DATA[Word(y) * BG_STRIDE + srcIdx];
      Inc(dst);
    end;
  end;

  for y := BG_TOP_Y + BG_H to SCR_H - 1 do
  begin
    dst := Pointer(ROW_ADDR[y]);
    for bx := 0 to SCR_WB - 1 do
    begin
      if y = GY then
        dst^ := $AA
      else if (y > GY) and ((y and 3) = 0) and (((bx + scrollX) and 3) = 0) then
        dst^ := $50
      else if y >= GY then
        dst^ := $55
      else
        dst^ := $00;
      Inc(dst);
    end;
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
  dx, dy, px, py: SmallInt;
  ox, oy: SmallInt;
begin
  ox := SmallInt(wx) + 8;
  oy := GY - 22;
  dx := SmallInt(cx) - ox;
  dy := SmallInt(cy) - oy;
  for i := 1 to 6 do
  begin
    px := ox + ((dx * SmallInt(i)) div 20);
    py := oy + ((dy * SmallInt(i)) div 20);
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
    if mines[i].active then
      BlitMasked(mines[i].x shr 2, GY - MINE_H + 1, MINE_WB, MINE_H,
                 @SPR_MINE_D[0], @SPR_MINE_M[0]);

  { Supply crate }
  if crateActive then
    BlitMasked(crateX shr 2, crateY - CRATE_H, CRATE_WB, CRATE_H,
               @SPR_CRATE_D[0], @SPR_CRATE_M[0]);

  { Helicopter }
  if heli.active then
  begin
    if (frameCnt and 4) = 0 then
      BlitMasked(heli.x shr 2, heli.y, HELI_WB, HELI_H, @SPR_HELI_0_D[0], @SPR_HELI_0_M[0])
    else
      BlitMasked(heli.x shr 2, heli.y, HELI_WB, HELI_H, @SPR_HELI_1_D[0], @SPR_HELI_1_M[0]);
  end;

  { Tanks }
  for i := 0 to MAX_TANK - 1 do
    if tanks[i].active then
      BlitMasked(tanks[i].x shr 2, GY - TANK_H + 1, TANK_WB, TANK_H,
                 @SPR_TANK_D[0], @SPR_TANK_M[0]);

  { Infantry }
  for i := 0 to MAX_SOL - 1 do
    if sols[i].active then
    begin
      if ((frameCnt + i) and 8) = 0 then
        BlitMasked(sols[i].x shr 2, GY - SOL_H + 1, SOL_WB, SOL_H,
                   @SPR_SOL_0_D[0], @SPR_SOL_0_M[0])
      else
        BlitMasked(sols[i].x shr 2, GY - SOL_H + 1, SOL_WB, SOL_H,
                   @SPR_SOL_1_D[0], @SPR_SOL_1_M[0]);
    end;

  { Armored Train Boss (5 cars) }
  if trainActive then
  begin
    for i := 0 to MAX_CAR - 1 do
      if trainCars[i].hp > 0 then
      begin
        sxb := trainCars[i].sx shr 2;
        if sxb < SCR_WB then
          BlitMasked(sxb, GY - CAR_H + 1, CAR_WB, CAR_H,
                     @SPR_CAR_D[0], @SPR_CAR_M[0]);
        if trainCars[i].armed then
          PlotPixel(trainCars[i].sx + 8, GY - CAR_H - 1, 3);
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
    if pshots[i].active then
    begin
      PlotPixel(pshots[i].px, pshots[i].py, 3);
      PlotPixel(pshots[i].px + 1, pshots[i].py, 3);
    end;
  for i := 0 to MAX_ES - 1 do
    if eshots[i].active then
    begin
      PlotPixel(eshots[i].px, eshots[i].py, 3);
      PlotPixel(eshots[i].px, eshots[i].py + 1, 2);
    end;
end;

{ =========================================================================
  3x5 Pixel HUD Renderer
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
  idx, r, c, bits: Byte;
begin
  if (Ord(ch) < 32) or (Ord(ch) > 95) then Exit;
  idx := (Ord(ch) - 32) * 5;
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

procedure HudNum(val: Word; digits, x, y, col: Byte);
var
  i: SmallInt;
  d: Byte;
begin
  for i := SmallInt(digits) - 1 downto 0 do
  begin
    d := val mod 10;
    val := val div 10;
    HudChar(Chr(48 + d), x + Byte(i) * 4, y, col);
  end;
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
var
  p: PByte;
  i: Word;
begin
  p := Pointer(HUD_ADDR);
  for i := 0 to 39 do begin p^ := $AA; Inc(p); end;    { top border }
  for i := 0 to 879 do begin p^ := $55; Inc(p); end;   { fill }
  for i := 0 to 39 do begin p^ := $00; Inc(p); end;    { bottom border }

  HudText('BERLIN', 3, 3, 3);
  HudChar(Chr(49 + zoneLeg), 31, 3, 3);
  HudText('/2', 35, 3, 3);

  HudText('W', 54, 3, 3);
  HudChar(Chr(48 + waveNum), 58, 3, 3);
  HudText('/4', 62, 3, 3);

  HudText('LIVES ', 98, 3, 3);
  HudChar(Chr(48 + lives), 122, 3, 3);

  HudText('HEAT', 3, 10, 3);
  if overheated and ((frameCnt and 8) <> 0) then
    HudBar(22, 11, 36, Byte(heat), 3)
  else
    HudBar(22, 11, 36, Byte(heat), 2);

  HudText('SHD', 70, 10, 3);
  HudBar(85, 11, 44, Byte(shield), 3);

  if gameState = ST_CLEAR then
    HudText('STAGE 1 CLEAR-RET', 3, 17, 3)
  else if gameState = ST_OVER then
    HudText('GAME OVER-RET', 3, 17, 3)
  else if trainActive then
    HudText('ARMORED TRAIN', 3, 17, 3)
  else if overheated then
    HudText('OVERHEATED', 3, 17, 3)
  else
    HudText('Z/X MOVE FIRE', 3, 17, 2);

  HudText('PTS ', 102, 17, 3);
  HudNum(score, 6, 118, 17, 3);
end;

{ =========================================================================
  Gameplay Logic
  ========================================================================= }

procedure SpawnTrain;
var
  i: Byte;
begin
  trainActive := True;
  for i := 0 to MAX_CAR - 1 do
  begin
    trainCars[i].hp := TRAIN_HP_INIT[i];
    trainCars[i].armed := (i < 3);
    trainCars[i].cd := 40 + i * 16;
    trainCars[i].sx := 4 + i * 20;
  end;
  PokeyPlay(SFX_TRAIN, 5);
end;

procedure ResetGame;
var
  i: Byte;
begin
  gameState := ST_PLAY;
  zoneLeg := 0;
  waveNum := 0;
  waveTimer := 8;
  score := 0;
  lives := 3;
  shield := 100;
  heat := 0;
  overheated := False;
  fireCool := 0;
  walkDir := 0;
  walkerFrame := 0;
  stepTimer := 0;
  flashTimer := 0;
  scrollX := 0;
  wx := 124;
  cx := 70;
  cy := 80;
  crateActive := False;
  heli.active := False;
  trainActive := False;

  for i := 0 to MAX_SOL - 1 do sols[i].active := False;
  for i := 0 to MAX_TANK - 1 do tanks[i].active := False;
  for i := 0 to MAX_MINE - 1 do mines[i].active := False;
  for i := 0 to MAX_SH - 1 do pshots[i].active := False;
  for i := 0 to MAX_ES - 1 do eshots[i].active := False;
end;

function EnemiesAlive: Byte;
var
  i, cnt: Byte;
begin
  cnt := 0;
  for i := 0 to MAX_SOL - 1 do if sols[i].active then Inc(cnt);
  for i := 0 to MAX_TANK - 1 do if tanks[i].active then Inc(cnt);
  if heli.active then Inc(cnt);
  Result := cnt;
end;

procedure SpawnWave(num: Byte);
var
  i: Byte;
begin
  for i := 0 to MAX_SOL - 1 do
    if i < (2 + num) then
    begin
      sols[i].active := True;
      sols[i].x := 4 + i * 14;
      sols[i].y := GY;
      sols[i].hp := 1;
      sols[i].cd := 35 + i * 12;
    end;

  if num >= 2 then
  begin
    tanks[0].active := True;
    tanks[0].x := 8;
    tanks[0].y := GY;
    tanks[0].hp := 4;
    tanks[0].cd := 70;
  end;

  if num >= 3 then
  begin
    heli.active := True;
    heli.x := 8;
    heli.y := 28;
    heli.hp := 3;
    heli.cd := 60;
  end;

  if num >= 2 then
  begin
    mines[0].active := True;
    mines[0].x := 88 + (num * 6);
    mines[0].y := GY;
  end;

  if num = 2 then
  begin
    crateActive := True;
    crateX := 104;
    crateY := 16;
  end;
end;

procedure DamageWalker(dmg: Byte);
begin
  shield := shield - SmallInt(dmg);
  flashTimer := 6;
  PokeyPlay(SFX_HIT, 8);
  if shield <= 0 then
  begin
    if lives > 1 then
    begin
      Dec(lives);
      shield := 100;
      heat := 0;
      overheated := False;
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
  if (fireCool > 0) or overheated then Exit;
  for i := 0 to MAX_SH - 1 do
    if not pshots[i].active then
    begin
      pshots[i].active := True;
      pshots[i].px := wx + 4;
      pshots[i].py := GY - 22;
      ddx := SmallInt(cx) - SmallInt(pshots[i].px);
      ddy := SmallInt(cy) - SmallInt(pshots[i].py);
      pshots[i].dx := ddx div 7;
      pshots[i].dy := ddy div 7;
      if (pshots[i].dx = 0) and (pshots[i].dy = 0) then pshots[i].dx := -4;
      pshots[i].life := 26;
      fireCool := 6;
      heat := heat + 10;
      if heat >= 100 then
      begin
        heat := 100;
        overheated := True;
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
    if not eshots[i].active then
    begin
      eshots[i].active := True;
      eshots[i].px := ex;
      eshots[i].py := ey;
      ddx := SmallInt(wx + 8) - SmallInt(ex);
      ddy := SmallInt(GY - 20) - SmallInt(ey);
      eshots[i].dx := ddx div 18;
      if eshots[i].dx = 0 then eshots[i].dx := 2;
      eshots[i].dy := ddy div 18;
      eshots[i].life := 60;
      PokeyPlay(SFX_RIFLE, 4);
      Exit;
    end;
end;

procedure UpdateInput;
var
  heldKey, latchKey: Byte;
begin
  { Joystick 0 crosshair }
  if (STICK0 and 4) = 0 then if cx > 6 then Dec(cx, 3);
  if (STICK0 and 8) = 0 then if cx < 152 then Inc(cx, 3);
  if (STICK0 and 1) = 0 then if cy > 12 then Dec(cy, 3);
  if (STICK0 and 2) = 0 then if cy < GY - 4 then Inc(cy, 3);

  walkDir := 0;

  { Continuous held-key check via POKEY SKSTAT ($D20F bit 2 = 0 when key down) }
  if (SKSTAT and 4) = 0 then
  begin
    heldKey := KBCODE and $3F;
    if heldKey = KEY_Z then walkDir := -1
    else if heldKey = KEY_X then walkDir := 1
    else if (heldKey = KEY_SPACE) and (gameState = ST_PLAY) then FirePlayerShot;
  end;

  { Single-press key check via OS CH ($02FC) + silence OS key buffer }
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
    if overheated and (heat <= 30) then overheated := False;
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
      stepTimer := 9;
    end
    else
      Dec(stepTimer);

    for i := 0 to MAX_SOL - 1 do
      if sols[i].active and (Abs(SmallInt(sols[i].x) - SmallInt(wx + 8)) < 12) then
      begin
        sols[i].active := False;
        Inc(score, 100);
        PokeyPlay(SFX_SOLDIER, 6);
      end;

    for i := 0 to MAX_MINE - 1 do
      if mines[i].active and (Abs(SmallInt(mines[i].x) - SmallInt(wx + 8)) < 10) then
      begin
        mines[i].active := False;
        PokeyPlay(SFX_BLAST, 9);
        DamageWalker(20);
      end;
  end;

  { Supply crate drop & pickup }
  if crateActive then
  begin
    if crateY < GY then Inc(crateY);
    if Abs(SmallInt(crateX) - SmallInt(wx + 8)) < 14 then
    begin
      crateActive := False;
      Inc(score, 100);
      shield := shield + 40;
      if shield > 100 then shield := 100;
      heat := 0;
      overheated := False;
      PokeyPlay(SFX_CHARGE, 8);
    end;
  end;

  { Helicopter AI }
  if heli.active then
  begin
    if heli.x < 72 then heli.x := heli.x + 1;
    if heli.cd = 0 then
    begin
      SpawnEnemyShot(heli.x + 8, heli.y + 8);
      heli.cd := 65;
    end
    else
      heli.cd := heli.cd - 1;
  end;

  { Infantry AI }
  for i := 0 to MAX_SOL - 1 do
    if sols[i].active then
    begin
      if sols[i].x + 24 < wx then sols[i].x := sols[i].x + 1;
      if sols[i].cd = 0 then
      begin
        SpawnEnemyShot(sols[i].x + 4, GY - 6);
        sols[i].cd := 75;
      end
      else
        sols[i].cd := sols[i].cd - 1;
    end;

  { Tank AI }
  for i := 0 to MAX_TANK - 1 do
    if tanks[i].active then
    begin
      if tanks[i].x < 56 then tanks[i].x := tanks[i].x + 1;
      if tanks[i].cd = 0 then
      begin
        SpawnEnemyShot(tanks[i].x + 12, GY - 9);
        PokeyPlay(SFX_CANNON, 6);
        tanks[i].cd := 90;
      end
      else
        tanks[i].cd := tanks[i].cd - 1;
    end;

  { Train boss AI }
  if trainActive then
  begin
    deadCars := 0;
    for i := 0 to MAX_CAR - 1 do
    begin
      if trainCars[i].hp = 0 then
        Inc(deadCars)
      else if trainCars[i].armed then
      begin
        if trainCars[i].cd = 0 then
        begin
          SpawnEnemyShot(trainCars[i].sx + 10, GY - CAR_H);
          PokeyPlay(SFX_CANNON, 6);
          trainCars[i].cd := 85;
        end
        else
          trainCars[i].cd := trainCars[i].cd - 1;
      end;
    end;
    if deadCars = MAX_CAR then
    begin
      trainActive := False;
      Inc(score, 1000);
      PokeyPlay(SFX_BLAST, 10);
      gameState := ST_CLEAR;
    end;
  end;

  { Update player shots (16-bit SmallInt math prevents x>=128 overflow!) }
  for i := 0 to MAX_SH - 1 do
    if pshots[i].active then
    begin
      nx := SmallInt(pshots[i].px) + pshots[i].dx;
      ny := SmallInt(pshots[i].py) + pshots[i].dy;
      if (nx < 0) or (nx >= SCR_W) or (ny < 0) or (ny >= SCR_H) then
        pshots[i].active := False
      else
      begin
        pshots[i].px := Byte(nx);
        pshots[i].py := Byte(ny);
        pshots[i].life := pshots[i].life - 1;
        if pshots[i].life = 0 then pshots[i].active := False;

        { Hit infantry }
        for j := 0 to MAX_SOL - 1 do
          if sols[j].active and (Abs(SmallInt(pshots[i].px) - SmallInt(sols[j].x + 4)) < 8)
             and (Abs(SmallInt(pshots[i].py) - SmallInt(GY - 5)) < 10) then
          begin
            sols[j].active := False;
            pshots[i].active := False;
            Inc(score, 100);
            PokeyPlay(SFX_SOLDIER, 6);
          end;

        { Hit helicopter }
        if pshots[i].active and heli.active
           and (Abs(SmallInt(pshots[i].px) - SmallInt(heli.x + 8)) < 10)
           and (Abs(SmallInt(pshots[i].py) - SmallInt(heli.y + 6)) < 10) then
        begin
          pshots[i].active := False;
          heli.hp := heli.hp - 1;
          if heli.hp = 0 then
          begin
            heli.active := False;
            Inc(score, 400);
            PokeyPlay(SFX_BLAST, 10);
          end
          else
            PokeyPlay(SFX_HIT, 6);
        end;

        { Hit tanks }
        if pshots[i].active then
          for j := 0 to MAX_TANK - 1 do
            if tanks[j].active and (Abs(SmallInt(pshots[i].px) - SmallInt(tanks[j].x + 8)) < 12)
               and (Abs(SmallInt(pshots[i].py) - SmallInt(GY - 6)) < 10) then
            begin
              pshots[i].active := False;
              tanks[j].hp := tanks[j].hp - 1;
              if tanks[j].hp = 0 then
              begin
                tanks[j].active := False;
                Inc(score, 500);
                PokeyPlay(SFX_BLAST, 10);
              end
              else
                PokeyPlay(SFX_HIT, 6);
            end;

        { Hit mines }
        if pshots[i].active then
          for j := 0 to MAX_MINE - 1 do
            if mines[j].active and (Abs(SmallInt(pshots[i].px) - SmallInt(mines[j].x + 4)) < 8)
               and (pshots[i].py >= GY - 10) then
            begin
              mines[j].active := False;
              pshots[i].active := False;
              Inc(score, 25);
              PokeyPlay(SFX_BLAST, 8);
            end;

        { Shoot supply crate }
        if pshots[i].active and crateActive
           and (Abs(SmallInt(pshots[i].px) - SmallInt(crateX + 4)) < 10)
           and (Abs(SmallInt(pshots[i].py) - SmallInt(crateY - 6)) < 12) then
        begin
          crateActive := False;
          pshots[i].active := False;
          Inc(score, 100);
          shield := shield + 40;
          if shield > 100 then shield := 100;
          heat := 0;
          overheated := False;
          PokeyPlay(SFX_CHARGE, 8);
        end;

        { Hit train boss cars }
        if pshots[i].active and trainActive then
          for j := 0 to MAX_CAR - 1 do
            if (trainCars[j].hp > 0)
               and (pshots[i].px >= trainCars[j].sx)
               and (pshots[i].px < trainCars[j].sx + 20)
               and (pshots[i].py >= GY - CAR_H - 4) then
            begin
              pshots[i].active := False;
              trainCars[j].hp := trainCars[j].hp - 1;
              if trainCars[j].hp = 0 then
              begin
                Inc(score, 250);
                PokeyPlay(SFX_BLAST, 10);
              end
              else
                PokeyPlay(SFX_RICOCHET, 5);
            end;
      end;
    end;

  { Update enemy shots }
  for i := 0 to MAX_ES - 1 do
    if eshots[i].active then
    begin
      nx := SmallInt(eshots[i].px) + eshots[i].dx;
      ny := SmallInt(eshots[i].py) + eshots[i].dy;
      if (nx < 0) or (nx >= SCR_W) or (ny < 0) or (ny >= SCR_H) then
        eshots[i].active := False
      else
      begin
        eshots[i].px := Byte(nx);
        eshots[i].py := Byte(ny);
        eshots[i].life := eshots[i].life - 1;
        if eshots[i].life = 0 then eshots[i].active := False;
        if (eshots[i].px >= wx) and (eshots[i].px < wx + 20) and (eshots[i].py >= GY - WALKER_H) then
        begin
          eshots[i].active := False;
          DamageWalker(8);
        end;
      end;
    end;

  { Wave / Leg / Armored Train progression }
  if (not trainActive) and (EnemiesAlive = 0) then
  begin
    if waveTimer > 0 then
      Dec(waveTimer)
    else if waveNum < 4 then
    begin
      Inc(waveNum);
      SpawnWave(waveNum);
      waveTimer := 25;
    end
    else if zoneLeg = 0 then
    begin
      zoneLeg := 1;
      waveNum := 0;
      waveTimer := 30;
    end
    else
      SpawnTrain;
  end;
end;

{ =========================================================================
  Main Program
  ========================================================================= }

begin
  { 1. Safely disable ANTIC DMA before switching memory/Display List }
  sdmctl := 0;
  Pause;

  { 2. Explicitly disable internal Atari BASIC ROM ($A000..$BFFF becomes RAM!) }
  Poke($D301, Peek($D301) or $02);
  Poke($03F8, 1);
  Poke($0244, 0);

  { 3. Configure Berlin 1944 playfield palette }
  color4 := ZONE_PAL_BERLIN[0];
  color0 := ZONE_PAL_BERLIN[1];
  color1 := ZONE_PAL_BERLIN[2];
  color2 := ZONE_PAL_BERLIN[3];

  { 4. Initialize video buffers, Display List, DLI, PMG, POKEY, and game state }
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

  { 5. Re-enable ANTIC DMA (normal playfield + single-line PMG) }
  Pause;
  sdmctl := $3E;

  frameCnt := 0;
  repeat
    Pause;
    Inc(frameCnt);
    PokeyTick;
    UpdateInput;
    UpdateGame;

    if (frameCnt and 1) = 0 then
    begin
      DrawBackground;
      DrawEntities;
      DrawHud;
    end;
    UpdateCrosshairPMG;
  until False;
end.
