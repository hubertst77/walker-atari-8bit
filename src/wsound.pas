{
  Walker Atari 8-bit - 4-channel POKEY effects.
  Frequencies and lengths follow sound.js of the HTML version. PokeyTick
  runs in the vertical blank, 50 times a second whatever the frame rate.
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
  SFX_RIFLE      = 8;
  SFX_CANNON     = 9;
  SFX_TRUCK      = 10;    { from here on engines: short pulses, repeated }
  SFX_HELI       = 11;
  SFX_TRAIN      = 12;

procedure PokeyInit;
{ Cue + 16 * priority: one byte makes short calls. }
procedure PokeyPlay(cueId: Byte);
procedure PokeyTick;

implementation

const
  { step, gun, blast, soldier, ricochet, hit, overheat, charge, rifle,
    cannon, truck, helicopter, train }
  SFX_CHAN:   array[0..12] of Byte = (  1,   0,   0,   2,   2,   1,   1,   1,   2,   2,   3,   3,   3);
  SFX_FRAMES: array[0..12] of Byte = (  8,   8,  20,  10,   5,   8,  13,   9,   5,  10,   6,   5,   8);
  SFX_AUDF:   array[0..12] of Byte = ( 36,  13,  21,  40,  36,  36,  59,  57,  27,  57,  64,  60,  79);
  SFX_STEP_D: array[0..12] of Byte = (  6,   8,  11,  11,  18,   4,   2, 253,  26,  20,   0,   0,   0);
  SFX_DIST:   array[0..12] of Byte = ($C0, $80, $80, $A0, $80, $C0, $A0, $A0, $80, $80, $C0, $80, $C0);
  { Volume in sixteenths, so slow fades are possible }
  SFX_VOL:    array[0..12] of Byte = (160, 208, 255, 144, 128, 208, 160, 144, 144, 224,  96,  96, 112);
  SFX_DECAY:  array[0..12] of Byte = ( 18,  24,  12,  12,  24,  24,  10,  12,  28,  20,  14,  16,  12);

var
  chFrames: array[0..3] of Byte absolute $0618;
  chPrio: array[0..3] of Byte absolute $061C;
  chAudf: array[0..3] of Byte absolute $0620;
  chStep: array[0..3] of Byte absolute $0624;
  chDist: array[0..3] of Byte absolute $0628;
  chVol: array[0..3] of Byte absolute $062C;
  chDecay: array[0..3] of Byte absolute $0630;

procedure PokeyInit;
begin
  asm {
    ldy #8
    lda #0
pk_clear:
    sta $D200,y
    dey
    bpl pk_clear
    ldy #3
    sty $D20F
pk_idle:
    sta adr.chFrames,y
    sta adr.chPrio,y
    dey
    bpl pk_idle
  };
end;

{ A channel keeps a sound of higher priority. Engines wait for the end of
  their own last pulse. chFrames goes last, the interrupt looks at it. }
procedure PokeyPlay(cueId: Byte);
var
  prio: Byte;
begin
  asm {
    txa
    pha
    lda cueId
    :4 lsr @
    sta prio
    lda cueId
    and #15
    tax
    ldy adr.SFX_CHAN,x
    lda adr.chFrames,y
    beq pp_take
    cpx #SFX_TRUCK
    bcs pp_done
    lda prio
    cmp adr.chPrio,y
    bcc pp_done
pp_take:
    lda #0
    sta adr.chFrames,y
    lda prio
    sta adr.chPrio,y
    lda adr.SFX_AUDF,x
    sta adr.chAudf,y
    lda adr.SFX_STEP_D,x
    sta adr.chStep,y
    lda adr.SFX_DIST,x
    sta adr.chDist,y
    lda adr.SFX_VOL,x
    sta adr.chVol,y
    lda adr.SFX_DECAY,x
    sta adr.chDecay,y
    lda adr.SFX_FRAMES,x
    sta adr.chFrames,y
pp_done:
    pla
    tax
  };
end;

{ Called by the vertical blank only. Changes A, X and Y. }
procedure PokeyTick;
begin
  asm {
    ldx #3
pt_channel:
    lda adr.chFrames,x
    beq pt_next
    txa
    asl
    tay
    dec adr.chFrames,x
    beq pt_silence
    lda adr.chAudf,x
    sta $D200,y
    clc
    adc adr.chStep,x
    sta adr.chAudf,x
    lda adr.chVol,x
    lsr
    lsr
    lsr
    lsr
    ora adr.chDist,x
    sta $D201,y
    sec
    lda adr.chVol,x
    sbc adr.chDecay,x
    bcs pt_volume
    lda #0
pt_volume:
    sta adr.chVol,x
    jmp pt_next
pt_silence:
    lda #0
    sta $D201,y
pt_next:
    dex
    bpl pt_channel
  };
end;

end.
