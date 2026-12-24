{
  Walker Atari 8-bit - Playable Stage 1: BERLIN 1944
  Compiler: Mad-Pascal 1.7.x + MADS
  Target:   Atari 800XL / 65XE / 130XE (64 KB RAM), PAL/NTSC

  Controls:
    Joystick Port 1 (STICK0/STRIG0) : Move crosshair & FIRE
    Z / X                           : Walk left / right (stomp infantry!)
    SPACE                           : Fire (alternative to joystick button)
    RETURN                          : Restart after Game Over / Stage Clear

  Memory map (safely above Mad-Pascal code at $2000..$7FFF and below OS/BASIC $BC00+):
    $8800 - $8FFF : PMG Base (2 KB aligned, single-line PMG)
    $9000 - $A67F : Playfield ANTIC Mode E (144 * 40 = 5760 B, split LMS across 4KB)
    $A800 - $ABBF : HUD ANTIC Mode E       ( 24 * 40 =  960 B)
    $AC00 - $ACB0 : Display List
}
program Walker;

uses atari, pokey;

{$i generated/tables.inc}
{$i generated/stage1_assets.inc}

const
  PMG_BASE    = $8800;   { 2 KB aligned PMG area ($8800..$8FFF) }
  SCREEN_ADDR = $9000;   { 144 * 40 = 5760 bytes ($9000..$A67F) }
  SCREEN_P2   = $9FC8;   { row 100 * 40 = 4000 -> second LMS before 4KB boundary ($A000) }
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
  MAX_SH      = 3;       { player shots (rendered with Missile 0..2) }
  MAX_ES      = 4;       { enemy shots }
  MAX_CAR     = 5;       { armored train cars }

  { Atari keyboard scan codes (CH register $02FC) }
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

  TRAIN_HP_INIT: array[0..4] of Byte = (10, 11, 9, 5, 8);

type
  TEntity = record
    active: Boolean;
    x, y: Byte;        { screen coords (0..159, 0..143) }
    hp: Byte;
    cd: Byte;
  end;

  TShot = record
    active: Boolean;
    x, y: ShortInt;    { integer pixel pos (stored as Byte via helpers) }
    px, py: Byte;
    tx, ty: Byte;      { captured target at fire time }
    dx, dy: ShortInt;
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

  dlPtr: PByte;
  ROW_ADDR: array[0..143] of Word;

  { Game state }
  gameState: Byte;
  zoneLeg: Byte;       { 0 = 1/2, 1 = 2/2 }
  waveNum: Byte;       { 0..4 }
  waveTimer: Byte;
  score: Word;
  lives: Byte;
  shield: ShortInt;
  heat: ShortInt;
  overheated: Boolean;
  fireCool: Byte;
  walkDir: ShortInt;   { -1 left, 0 idle, 1 right }
  walkerFrame: Byte;
  stepTimer: Byte;
  flashTimer: Byte;
  scrollX: Byte;       { 0..63 byte scroll into BG_BERLIN_DATA }
  frameCnt: Byte;

  { Walker position on screen (bytes-aligned horizontally for fast blit) }
  wx: Byte;            { screen X in pixels (fixed near right side) }
  cx, cy: Byte;        { crosshair screen coords (0..159, 8..126) }
  prevP0Y: Byte;

  { Entities }
  sols:  array[0..MAX_SOL-1] of TEntity;
  tanks: array[0..MAX_TANK-1] of TEntity;
  mines: array[0..MAX_MINE-1] of TEntity;
  crateActive: Boolean;
  crateX, crateY: Byte;

  pshots: array[0..MAX_SH-1] of TShot;
  eshots: array[0..MAX_ES-1] of TShot;

  trainActive: Boolean;
  trainOffset: ShortInt; { slide-in offset }
  trainCars: array[0..MAX_CAR-1] of TTrainCar;

  { =========================================================================
    Display List & PMG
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
  DlEmit($10);                             { 2 blank separator lines }
  DlEmit($4E); DlEmitWord(HUD_ADDR);       { HUD 24 lines Mode E }
  for i := 1 to 23 do
    DlEmit($0E);
  DlEmit($41); DlEmitWord(DL_ADDR);
end;

procedure InitRowTable;
var
  y: Byte;
begin
  for y := 0 to 143 do
    ROW_ADDR[y] := SCREEN_ADDR + Word(y) * SCR_WB;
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
  sdmctl := $3E;    { normal playfield + single-line PMG DMA }
  gractl := 3;
  pcolr0 := $1E;    { gold crosshair }
  pcolr1 := $36;    { tracer accent }
  sizep0 := 0;
  gprior := $01;    { players above playfield }
  prevP0Y := 80;
end;

procedure UpdateCrosshairPMG;
var
  p0: PByte;
  i, py: Byte;
begin
  { Erase previous crosshair rows }
  p0 := Pointer(PMG_BASE + $0400 + prevP0Y);
  for i := 0 to 8 do
  begin
    p0^ := 0;
    Inc(p0);
  end;

  { Draw new crosshair (PMG Y = screenY + 24 + 24 top margin - 4 center) }
  py := cy + 44;
  p0 := Pointer(PMG_BASE + $0400 + py);
  for i := 0 to 8 do
  begin
    p0^ := CROSS[i];
    Inc(p0);
  end;
  prevP0Y := py;
  hposp0 := cx + 44;
end;

{ =========================================================================
  Fast 2bpp Software Rendering
  ========================================================================= }

procedure DrawBackground;
var
  y, bx, srcIdx: Byte;
  dst: PByte;
begin
  { Sky strip above skyline }
  dst := Pointer(SCREEN_ADDR);
  for y := 0 to BG_TOP_Y - 1 do
    for bx := 0 to SCR_WB - 1 do
    begin
      dst^ := $00;
      Inc(dst);
    end;

  { Scrolling Berlin skyline from BG_BERLIN_DATA }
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

  { Ground plane below skyline (horizon line + textured road) }
  for y := BG_TOP_Y + BG_H to SCR_H - 1 do
  begin
    dst := Pointer(ROW_ADDR[y]);
    for bx := 0 to SCR_WB - 1 do
    begin
      if y = GY then
        dst^ := $AA                 { bright horizon/road line }
      else if (y > GY) and ((y and 3) = 0) and (((bx + scrollX) and 3) = 0) then
        dst^ := $50                 { scrolling road dash }
      else if y >= GY then
        dst^ := $55                 { dark gray ground }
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
  yy: ShortInt;
begin
  for r := 0 to h - 1 do
  begin
    yy := ShortInt(topY) + ShortInt(r);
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
  i, px, py: Byte;
  dx, dy: ShortInt;
  ox, oy: Byte;
begin
  ox := wx + 8;
  oy := GY - 22;
  dx := ShortInt(cx) - ShortInt(ox);
  dy := ShortInt(cy) - ShortInt(oy);
  { Simple 6-step barrel pointing toward crosshair }
  for i := 1 to 6 do
  begin
    px := Byte(ShortInt(ox) + ((ShortInt(dx) * ShortInt(i)) div 24));
    py := Byte(ShortInt(oy) + ((ShortInt(dy) * ShortInt(i)) div 24));
    PlotPixel(px, py, 3);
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

  { Walker body (flash white on hit) }
  wf := 0;
  if walkDir <> 0 then
    wf := 1 + ((walkerFrame shr 2) and 3);
  if flashTimer > 0 then
    color2 := $0F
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

  { Projectiles (drawn bright color 3 for maximum contrast) }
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
  i: ShortInt;
  d: Byte;
begin
  for i := digits - 1 downto 0 do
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

  { Row 1: Zone / Wave / Lives }
  HudText('BERLIN', 3, 3, 3);
  HudChar(Chr(49 + zoneLeg), 31, 3, 3);
  HudText('/2', 35, 3, 3);

  HudText('W', 54, 3, 3);
  HudChar(Chr(48 + waveNum), 58, 3, 3);
  HudText('/4', 62, 3, 3);

  HudText('LIVES ', 98, 3, 3);
  HudChar(Chr(48 + lives), 122, 3, 3);

  { Row 2: Heat & Shield bars }
  HudText('HEAT', 3, 10, 3);
  if overheated and ((frameCnt and 8) <> 0) then
    HudBar(22, 11, 36, Byte(heat), 3)
  else
    HudBar(22, 11, 36, Byte(heat), 2);

  HudText('SHD', 70, 10, 3);
  HudBar(85, 11, 44, Byte(shield), 3);

  { Row 3: Status & Score }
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
  trainOffset := 0;
  for i := 0 to MAX_CAR - 1 do
  begin
    trainCars[i].hp := TRAIN_HP_INIT[i];
    trainCars[i].armed := (i < 3);
    trainCars[i].cd := 40 + i * 16;
    trainCars[i].sx := 4 + i * 21;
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
  waveTimer := 10;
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
  Result := cnt;
end;

procedure SpawnWave(num: Byte);
var
  i: Byte;
begin
  { Infantry }
  for i := 0 to MAX_SOL - 1 do
    if i < (2 + num) then
    begin
      sols[i].active := True;
      sols[i].x := i * 14;
      sols[i].y := GY;
      sols[i].hp := 1;
      sols[i].cd := 35 + i * 12;
    end;

  { Tanks on wave >= 2 }
  if num >= 2 then
  begin
    tanks[0].active := True;
    tanks[0].x := 8;
    tanks[0].y := GY;
    tanks[0].hp := 4;
    tanks[0].cd := 70;
  end;

  { Mines on wave >= 2 }
  if num >= 2 then
  begin
    mines[0].active := True;
    mines[0].x := 56 + (num * 8);
    mines[0].y := GY;
  end;

  { Supply crate on wave 2 }
  if num = 2 then
  begin
    crateActive := True;
    crateX := 64;
    crateY := 14;
  end;
end;

procedure DamageWalker(dmg: Byte);
begin
  shield := shield - ShortInt(dmg);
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
  ddx, ddy: ShortInt;
begin
  if (fireCool > 0) or overheated then Exit;
  for i := 0 to MAX_SH - 1 do
    if not pshots[i].active then
    begin
      pshots[i].active := True;
      pshots[i].px := wx + 4;
      pshots[i].py := GY - 22;
      pshots[i].tx := cx;
      pshots[i].ty := cy;
      ddx := ShortInt(cx) - ShortInt(pshots[i].px);
      ddy := ShortInt(cy) - ShortInt(pshots[i].py);
      pshots[i].dx := ddx div 8;
      pshots[i].dy := ddy div 8;
      if (pshots[i].dx = 0) and (pshots[i].dy = 0) then pshots[i].dx := -4;
      pshots[i].life := 24;
      fireCool := 8;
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
  ddx, ddy: ShortInt;
begin
  for i := 0 to MAX_ES - 1 do
    if not eshots[i].active then
    begin
      eshots[i].active := True;
      eshots[i].px := ex;
      eshots[i].py := ey;
      ddx := ShortInt(wx + 8) - ShortInt(ex);
      ddy := ShortInt(GY - 20) - ShortInt(ey);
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
  k: Byte;
begin
  { Joystick 0 crosshair }
  if (STICK0 and 4) = 0 then if cx > 6 then Dec(cx, 3);
  if (STICK0 and 8) = 0 then if cx < 152 then Inc(cx, 3);
  if (STICK0 and 1) = 0 then if cy > 12 then Dec(cy, 3);
  if (STICK0 and 2) = 0 then if cy < GY - 4 then Inc(cy, 3);

  walkDir := 0;
  k := CH;
  if k <> KEY_NONE then
  begin
    CH := KEY_NONE;
    if k = KEY_Z then walkDir := -1
    else if k = KEY_X then walkDir := 1
    else if k = KEY_SPACE then FirePlayerShot
    else if (k = KEY_RETURN) and (gameState <> ST_PLAY) then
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
  nx, ny: ShortInt;
begin
  if gameState <> ST_PLAY then Exit;

  if fireCool > 0 then Dec(fireCool);
  if flashTimer > 0 then Dec(flashTimer);
  if heat > 0 then
  begin
    Dec(heat);
    if overheated and (heat <= 30) then overheated := False;
  end;

  { Walker movement + scroll + stomp infantry }
  if walkDir <> 0 then
  begin
    Inc(walkerFrame);
    if walkDir < 0 then
      scrollX := (scrollX - 1) and 63
    else
      scrollX := (scrollX + 1) and 63;

    if stepTimer = 0 then
    begin
      PokeyPlay(SFX_STEP, 3);
      stepTimer := 10;
    end
    else
      Dec(stepTimer);

    { Stomp infantry near Walker feet }
    for i := 0 to MAX_SOL - 1 do
      if sols[i].active and (Abs(ShortInt(sols[i].x) - ShortInt(wx + 8)) < 12) then
      begin
        sols[i].active := False;
        Inc(score, 100);
        PokeyPlay(SFX_SOLDIER, 6);
      end;
  end;

  { Supply crate drop }
  if crateActive then
  begin
    if crateY < GY then Inc(crateY);
    if Abs(ShortInt(crateX) - ShortInt(wx + 8)) < 16 then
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

  { Infantry AI }
  for i := 0 to MAX_SOL - 1 do
    if sols[i].active then
    begin
      if sols[i].x < wx - 24 then sols[i].x := sols[i].x + 1;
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

  { Update player shots }
  for i := 0 to MAX_SH - 1 do
    if pshots[i].active then
    begin
      nx := ShortInt(pshots[i].px) + pshots[i].dx;
      ny := ShortInt(pshots[i].py) + pshots[i].dy;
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
          if sols[j].active and (Abs(ShortInt(pshots[i].px) - ShortInt(sols[j].x + 4)) < 8)
             and (Abs(ShortInt(pshots[i].py) - ShortInt(GY - 5)) < 10) then
          begin
            sols[j].active := False;
            pshots[i].active := False;
            Inc(score, 100);
            PokeyPlay(SFX_SOLDIER, 6);
          end;

        { Hit tanks }
        if pshots[i].active then
          for j := 0 to MAX_TANK - 1 do
            if tanks[j].active and (Abs(ShortInt(pshots[i].px) - ShortInt(tanks[j].x + 8)) < 12)
               and (Abs(ShortInt(pshots[i].py) - ShortInt(GY - 6)) < 10) then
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
            if mines[j].active and (Abs(ShortInt(pshots[i].px) - ShortInt(mines[j].x + 4)) < 8)
               and (pshots[i].py >= GY - 10) then
            begin
              mines[j].active := False;
              pshots[i].active := False;
              Inc(score, 25);
              PokeyPlay(SFX_BLAST, 8);
            end;

        { Shoot supply crate }
        if pshots[i].active and crateActive
           and (Abs(ShortInt(pshots[i].px) - ShortInt(crateX + 4)) < 10)
           and (Abs(ShortInt(pshots[i].py) - ShortInt(crateY - 6)) < 12) then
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
      nx := ShortInt(eshots[i].px) + eshots[i].dx;
      ny := ShortInt(eshots[i].py) + eshots[i].dy;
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
      waveTimer := 30;
    end
    else if zoneLeg = 0 then
    begin
      zoneLeg := 1;
      waveNum := 0;
      waveTimer := 35;
    end
    else
      SpawnTrain;
  end;
end;

{ =========================================================================
  Main Program
  ========================================================================= }

begin
  color4 := ZONE_PAL_BERLIN[0];
  color0 := ZONE_PAL_BERLIN[1];
  color1 := ZONE_PAL_BERLIN[2];
  color2 := ZONE_PAL_BERLIN[3];

  InitRowTable;
  BuildDisplayList;
  sdlstl := DL_ADDR;
  InitPMG;
  PokeyInit;
  ResetGame;

  frameCnt := 0;
  repeat
    Pause;
    Inc(frameCnt);
    PokeyTick;
    UpdateInput;
    UpdateGame;

    { Render at 25/30 FPS (every 2nd VBLANK) for rock-solid speed }
    if (frameCnt and 1) = 0 then
    begin
      DrawBackground;
      DrawEntities;
      DrawHud;
    end;
    UpdateCrosshairPMG;
  until False;
end.
