{
  Walker Atari 8-bit - 4-Channel POKEY SFX Engine (Mad-Pascal)
  Faithful port of the 14 cues from walker_src/sound.js.
  Call PokeyTick once per VBLANK (50 Hz PAL / 60 Hz NTSC).
}
unit wsound;

interface

const
  SFX_STEP       = 0;
  SFX_GUN        = 1;
  SFX_BLAST      = 2;
  SFX_SOLDIER    = 3;
  SFX_RICOCHET   = 4;
  SFX_HIT        = 5;
  SFX_OVERHEAT   = 6;
  SFX_CHARGE     = 7;
  SFX_GRENADE    = 8;
  SFX_RIFLE      = 9;
  SFX_CANNON     = 10;
  SFX_TRUCK      = 11;
  SFX_HELI       = 12;
  SFX_TRAIN      = 13;

procedure PokeyInit;
procedure PokeyPlay(cueId, prio: Byte);
procedure PokeyTick;
procedure PokeyMute(m: Boolean);

implementation

const
  { Hardware POKEY registers }
  AUDF1  = $D200;
  AUDCTL = $D208;
  SKCTL  = $D20F;

  { Flat parallel arrays for fast 6502 indexed access & Mad-Pascal compatibility }
  { Indices: 0=step, 1=gun, 2=blast, 3=soldier, 4=ricochet, 5=hit, 6=overheat,
             7=charge, 8=grenade, 9=rifle, 10=cannon, 11=truck, 12=heli, 13=train }
  SFX_CHAN:   array[0..13] of Byte     = (  1,   0,   0,   2,   2,   1,   1,   1,   2,   2,   2,   3,   3,   3);
  SFX_FRAMES: array[0..13] of Byte     = (  8,   7,  20,  10,   5,  10,  14,  10,   5,   4,  12,  24,  20,  32);
  SFX_AUDF:   array[0..13] of Byte     = (180,  22,  30,  90,  18, 150,  80, 110, 120,  28,  60, 220, 160, 240);
  SFX_STEP_D: array[0..13] of ShortInt = (  8,   6,   9,  10,   7,   9,   4,  -6,  -8,   8,   8,   0,   0,   0);
  SFX_DIST:   array[0..13] of Byte     = ($A0, $80, $80, $A0, $80, $C0, $A0, $A0, $A0, $80, $80, $C0, $80, $C0);
  SFX_VOL:    array[0..13] of Byte     = (  9,  12,  15,   8,   7,  12,  10,   9,   7,   8,  11,   4,   4,   5);
  SFX_DECAY:  array[0..13] of Byte     = (  1,   2,   1,   1,   2,   1,   1,   1,   1,   2,   1,   0,   0,   0);

var
  chActive:   array[0..3] of Boolean;
  chPrio:     array[0..3] of Byte;
  chFrames:   array[0..3] of Byte;
  chAudf:     array[0..3] of Byte;
  chAudfStep: array[0..3] of ShortInt;
  chAudcDist: array[0..3] of Byte;
  chVol:      array[0..3] of Byte;
  chVolDecay: array[0..3] of Byte;
  muted:      Boolean;

procedure SetHW(i, f, c: Byte);
var
  p: PByte;
begin
  p := Pointer(AUDF1 + (i shl 1));
  p^ := f;
  Inc(p);
  p^ := c;
end;

procedure PokeyInit;
var
  i: Byte;
begin
  Poke(AUDCTL, 0);
  Poke(SKCTL, 3);
  muted := False;
  for i := 0 to 3 do
  begin
    chActive[i] := False;
    chPrio[i] := 0;
    chFrames[i] := 0;
    SetHW(i, 0, 0);
  end;
end;

procedure PokeyMute(m: Boolean);
var
  i: Byte;
begin
  muted := m;
  if muted then
    for i := 0 to 3 do
      SetHW(i, 0, 0);
end;

procedure PokeyPlay(cueId, prio: Byte);
var
  c: Byte;
begin
  if cueId > 13 then Exit;
  c := SFX_CHAN[cueId];
  if chActive[c] and (chPrio[c] > prio) then Exit;
  chActive[c]   := True;
  chPrio[c]     := prio;
  chFrames[c]   := SFX_FRAMES[cueId];
  chAudf[c]     := SFX_AUDF[cueId];
  chAudfStep[c] := SFX_STEP_D[cueId];
  chAudcDist[c] := SFX_DIST[cueId];
  chVol[c]      := SFX_VOL[cueId];
  chVolDecay[c] := SFX_DECAY[cueId];
end;

procedure PokeyTick;
var
  i: Byte;
  v: ShortInt;
begin
  if muted then Exit;
  for i := 0 to 3 do
  begin
    if not chActive[i] then Continue;
    SetHW(i, chAudf[i], chAudcDist[i] or (chVol[i] and $0F));
    chAudf[i] := Byte(ShortInt(chAudf[i]) + chAudfStep[i]);
    v := ShortInt(chVol[i]) - ShortInt(chVolDecay[i]);
    if v < 0 then v := 0;
    chVol[i] := Byte(v);
    Dec(chFrames[i]);
    if (chFrames[i] = 0) or (chVol[i] = 0) then
    begin
      chActive[i] := False;
      chPrio[i] := 0;
      SetHW(i, 0, 0);
    end;
  end;
end;

end.
