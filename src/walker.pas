{
  Walker Atari 8-bit - Phase 0 Skeleton (Mad-Pascal + MADS)
  Target: Atari 800XL / 65XE (64 KB RAM), PAL/NTSC
  Video:  ANTIC Mode E (160x192, 4 colors, 2bpp)
            - 144 lines playfield (40 B/line = 5760 B)
            - 24  lines HUD       (40 B/line =  960 B)
}
program Walker;

uses atari;

{$i 'generated/tables.inc'}

const
  DL_ADDR     = $7B00;
  SCREEN_ADDR = $4800;   { 144 * 40 = 5760 bytes -> $4800..$5E7F }
  HUD_ADDR    = $5F00;   {  24 * 40 =  960 bytes -> $5F00..$62BF }
  PMG_BASE    = $4000;   { 2 KB aligned PMG area }

var
  cx, cy: Byte;          { crosshair PMG position }
  frame: Byte;
  quitFlag: Boolean;

procedure BuildDisplayList;
var
  dl: PByte;
  i: Byte;

  procedure Emit(b: Byte);
  begin
    dl^ := b;
    Inc(dl);
  end;

  procedure EmitWord(w: Word);
  begin
    Emit(Lo(w));
    Emit(Hi(w));
  end;

begin
  dl := Pointer(DL_ADDR);
  { 24 blank scanlines (top margin) }
  Emit($70); Emit($70); Emit($70);
  { Playfield: 144 lines of ANTIC Mode E ($0E), LMS at SCREEN_ADDR }
  Emit($4E); EmitWord(SCREEN_ADDR);
  for i := 1 to 143 do
    Emit($0E);
  { 2 blank lines + separator }
  Emit($10);
  { HUD: 24 lines of ANTIC Mode E ($0E), LMS at HUD_ADDR }
  Emit($4E); EmitWord(HUD_ADDR);
  for i := 1 to 23 do
    Emit($0E);
  { Jump and wait for VBLANK }
  Emit($41); EmitWord(DL_ADDR);
end;

procedure InitPMG;
var
  p0: PByte;
  i: Byte;
const
  { Simple 9-row crosshair sprite for Player 0 }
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
begin
  FillChar(Pointer(PMG_BASE), $0800, 0);
  pmbase := Hi(PMG_BASE);
  gractl := 3;              { enable players + missiles }
  pcolr0 := $1E;            { bright gold crosshair }
  sizep0 := 0;              { normal width }
  gprior := $01;            { players above playfield }

  cx := 124;
  cy := 100;
  p0 := Pointer(PMG_BASE + $0400 + cy);
  for i := 0 to 8 do
  begin
    p0^ := CROSS[i];
    Inc(p0);
  end;
  hposp0 := cx;
end;

procedure DrawHudBar;
begin
  FillChar(Pointer(HUD_ADDR), 40, $AA);         { top border color 2 }
  FillChar(Pointer(HUD_ADDR + 40), 880, $55);   { HUD fill color 1 }
  FillChar(Pointer(HUD_ADDR + 920), 40, $00);   { bottom border color 0 }
end;

begin
  { Apply Berlin 1944 palette }
  color4 := ZONE_PAL_BERLIN[0]; { COLBK  }
  color0 := ZONE_PAL_BERLIN[1]; { COLPF0 }
  color1 := ZONE_PAL_BERLIN[2]; { COLPF1 }
  color2 := ZONE_PAL_BERLIN[3]; { COLPF2 }

  FillChar(Pointer(SCREEN_ADDR), 144 * 40, $00);
  DrawHudBar;
  BuildDisplayList;
  sdlstl := DL_ADDR;

  InitPMG;

  frame := 0;
  quitFlag := False;
  repeat
    { Wait for VBLANK (RTCLOK2 increments every frame) }
    asm {
      lda 20
@w:   cmp 20
      beq @w
    };
    Inc(frame);

    { Move crosshair with Joystick 0 }
    if (stick0 and 4) = 0 then if cx > 48 then Dec(cx);  { left  }
    if (stick0 and 8) = 0 then if cx < 200 then Inc(cx); { right }
    if (stick0 and 1) = 0 then if cy > 32 then Dec(cy);  { up    }
    if (stick0 and 2) = 0 then if cy < 168 then Inc(cy); { down  }
    hposp0 := cx;
  until quitFlag;
end.
