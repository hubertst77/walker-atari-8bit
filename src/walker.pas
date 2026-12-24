{
  Walker Atari 8-bit - Phase 0 Skeleton (Mad-Pascal + MADS)
  Target: Atari 800XL / 65XE (64 KB RAM), PAL/NTSC
  Video:  ANTIC Mode E (160x192, 4 colors, 2bpp)
            - 144 lines playfield (40 B/line = 5760 B)
            - 24  lines HUD       (40 B/line =  960 B)
}
program Walker;

uses atari;

{$i generated/tables.inc}

const
  DL_ADDR     = $7B00;
  SCREEN_ADDR = $4800;   { 144 * 40 = 5760 bytes -> $4800..$5E7F }
  HUD_ADDR    = $5F00;   {  24 * 40 =  960 bytes -> $5F00..$62BF }
  PMG_BASE    = $4000;   { 2 KB aligned PMG area }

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

var
  STICK0: Byte absolute $0278;
  STRIG0: Byte absolute $0284;
  dlPtr: PByte;
  cx, cy: Byte;          { crosshair PMG position }
  frame: Byte;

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
  { 24 blank scanlines (top margin) }
  DlEmit($70); DlEmit($70); DlEmit($70);
  { Playfield: 144 lines of ANTIC Mode E ($0E), LMS at SCREEN_ADDR }
  DlEmit($4E); DlEmitWord(SCREEN_ADDR);
  for i := 1 to 143 do
    DlEmit($0E);
  { 2 blank lines + separator }
  DlEmit($10);
  { HUD: 24 lines of ANTIC Mode E ($0E), LMS at HUD_ADDR }
  DlEmit($4E); DlEmitWord(HUD_ADDR);
  for i := 1 to 23 do
    DlEmit($0E);
  { Jump and wait for VBLANK }
  DlEmit($41); DlEmitWord(DL_ADDR);
end;

procedure ClearPlayfield;
var
  p: PByte;
  i: Word;
begin
  p := Pointer(SCREEN_ADDR);
  for i := 0 to (144 * 40) - 1 do
  begin
    p^ := $00;
    Inc(p);
  end;
end;

procedure DrawHudBar;
var
  p: PByte;
  i: Word;
begin
  p := Pointer(HUD_ADDR);
  for i := 0 to 39 do begin p^ := $AA; Inc(p); end;      { top border color 2 }
  for i := 0 to 879 do begin p^ := $55; Inc(p); end;     { HUD fill color 1 }
  for i := 0 to 39 do begin p^ := $00; Inc(p); end;      { bottom border color 0 }
end;

procedure InitPMG;
var
  p0: PByte;
  i: Word;
begin
  p0 := Pointer(PMG_BASE);
  for i := 0 to $07FF do
  begin
    p0^ := 0;
    Inc(p0);
  end;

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

begin
  { Apply Berlin 1944 palette }
  color4 := ZONE_PAL_BERLIN[0]; { COLBK  }
  color0 := ZONE_PAL_BERLIN[1]; { COLPF0 }
  color1 := ZONE_PAL_BERLIN[2]; { COLPF1 }
  color2 := ZONE_PAL_BERLIN[3]; { COLPF2 }

  ClearPlayfield;
  DrawHudBar;
  BuildDisplayList;
  sdlstl := DL_ADDR;

  InitPMG;

  frame := 0;
  repeat
    Pause;
    Inc(frame);

    { Move crosshair with Joystick 0 }
    if (stick0 and 4) = 0 then if cx > 48 then Dec(cx);  { left  }
    if (stick0 and 8) = 0 then if cx < 200 then Inc(cx); { right }
    if (stick0 and 1) = 0 then if cy > 32 then Dec(cy);  { up    }
    if (stick0 and 2) = 0 then if cy < 168 then Inc(cy); { down  }
    hposp0 := cx;
  until False;
end.
