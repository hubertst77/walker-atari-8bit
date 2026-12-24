{
  Walker Atari 8-bit - 4-Channel POKEY SFX Engine (Mad-Pascal)
  Faithful port of the 14 cues from walker_src/sound.js.
  Call PokeyTick once per VBLANK (50 Hz PAL / 60 Hz NTSC).
}
unit pokey;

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
  AUDC1  = $D201;
  AUDCTL = $D208;
  SKCTL  = $D20F;

type
  TChannel = record
    active:   Boolean;
    prio:     Byte;
    frames:   Byte;     { remaining frames }
    audf:     Byte;     { current divider }
    audfStep: ShortInt; { delta per frame (sweep) }
    audcDist: Byte;     { upper nibble: $80=noise, $A0=pure square, $C0=gritty }
    vol:      Byte;     { 0..15 }
    volDecay: Byte;     { subtract every tick }
  end;

  TSfxSpec = record
    chan:     Byte;     { 0..3 }
    frames:   Byte;
    audf:     Byte;
    audfStep: ShortInt;
    audcDist: Byte;
    vol:      Byte;
    volDecay: Byte;
  end;

const
  SFX_TABLE: array[0..13] of TSfxSpec = (
    { 0  step      } (chan: 1; frames:  8; audf: 180; audfStep:  8; audcDist: $A0; vol:  9; volDecay: 1),
    { 1  gun       } (chan: 0; frames:  7; audf:  22; audfStep:  6; audcDist: $80; vol: 12; volDecay: 2),
    { 2  blast     } (chan: 0; frames: 20; audf:  30; audfStep:  9; audcDist: $80; vol: 15; volDecay: 1),
    { 3  soldier   } (chan: 2; frames: 10; audf:  90; audfStep: 10; audcDist: $A0; vol:  8; volDecay: 1),
    { 4  ricochet  } (chan: 2; frames:  5; audf:  18; audfStep:  7; audcDist: $80; vol:  7; volDecay: 2),
    { 5  hit       } (chan: 1; frames: 10; audf: 150; audfStep:  9; audcDist: $C0; vol: 12; volDecay: 1),
    { 6  overheat  } (chan: 1; frames: 14; audf:  80; audfStep:  4; audcDist: $A0; vol: 10; volDecay: 1),
    { 7  charge    } (chan: 1; frames: 10; audf: 110; audfStep: -6; audcDist: $A0; vol:  9; volDecay: 1),
    { 8  grenade   } (chan: 2; frames:  5; audf: 120; audfStep: -8; audcDist: $A0; vol:  7; volDecay: 1),
    { 9  rifle     } (chan: 2; frames:  4; audf:  28; audfStep:  8; audcDist: $80; vol:  8; volDecay: 2),
    { 10 cannon    } (chan: 2; frames: 12; audf:  60; audfStep:  8; audcDist: $80; vol: 11; volDecay: 1),
    { 11 truck     } (chan: 3; frames: 24; audf: 220; audfStep:  0; audcDist: $C0; vol:  4; volDecay: 0),
    { 12 heli      } (chan: 3; frames: 20; audf: 160; audfStep:  0; audcDist: $80; vol:  4; volDecay: 0),
    { 13 train     } (chan: 3; frames: 32; audf: 240; audfStep:  0; audcDist: $C0; vol:  5; volDecay: 0)
  );

var
  ch: array[0..3] of TChannel;
  muted: Boolean;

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
    ch[i].active := False;
    ch[i].prio := 0;
    ch[i].frames := 0;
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
  c := SFX_TABLE[cueId].chan;
  if ch[c].active and (ch[c].prio > prio) then Exit;
  ch[c].active   := True;
  ch[c].prio     := prio;
  ch[c].frames   := SFX_TABLE[cueId].frames;
  ch[c].audf     := SFX_TABLE[cueId].audf;
  ch[c].audfStep := SFX_TABLE[cueId].audfStep;
  ch[c].audcDist := SFX_TABLE[cueId].audcDist;
  ch[c].vol      := SFX_TABLE[cueId].vol;
  ch[c].volDecay := SFX_TABLE[cueId].volDecay;
end;

procedure PokeyTick;
var
  i: Byte;
  v: ShortInt;
begin
  if muted then Exit;
  for i := 0 to 3 do
  begin
    if not ch[i].active then Continue;
    SetHW(i, ch[i].audf, ch[i].audcDist or (ch[i].vol and $0F));
    ch[i].audf := Byte(ShortInt(ch[i].audf) + ch[i].audfStep);
    v := ShortInt(ch[i].vol) - ShortInt(ch[i].volDecay);
    if v < 0 then v := 0;
    ch[i].vol := Byte(v);
    Dec(ch[i].frames);
    if (ch[i].frames = 0) or (ch[i].vol = 0) then
    begin
      ch[i].active := False;
      ch[i].prio := 0;
      SetHW(i, 0, 0);
    end;
  end;
end;

end.
