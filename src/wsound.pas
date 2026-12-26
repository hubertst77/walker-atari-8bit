{
  Walker Atari 8-bit - 4-channel POKEY effects.
  A sound is made of parts: a shot is a crack, a blow and a tail. Every part
  has a pitch with a step, a volume with a decay, noise or tone and a random
  spread, and names the part behind it. PokeyTick runs in the vertical blank,
  50 times a second whatever the frame rate.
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
  { step, gun, blast, soldier, ricochet, hit, overheat, charge, rifle, cannon, truck,
    helicopter, train. Behind them the later parts: gun, blast, blast, soldier, ricochet,
    hit, rifle, cannon. The guns have a channel without blasts, both are heard. }
  SFX_CHAN:   array[0..12] of Byte = (1, 1, 0, 2, 2, 1, 1, 1, 2, 2, 3, 3, 3);
  SFX_AUDF: array[0..20] of Byte = (90, 3, 8, 26, 3, 12, 6, 57, 5, 14, 64, 60, 79, 34, 70, 120, 88,
                                    9, 70, 44, 84);
  SFX_STEP_D: array[0..20] of Byte = (12, 6, 14, 12, 3, 16, 0, 253, 9, 24, 0, 0, 0, 9, 6, 3, 5, 1,
                                      9, 12, 8);
  { High nibble: $80 noise, $C0 rattle, $A0 tone. Low nibble times four: random pitch }
  SFX_DIST: array[0..20] of Byte = ($C1, $80, $81, $81, $80, $81, $81, $A0, $81, $81, $C0, $80,
                                    $C0, $83, $87, $87, $A1, $C0, $83, $83, $87);
  { Volume in sixteenths, so slow fades are possible }
  SFX_VOL: array[0..20] of Byte = (176, 255, 255, 176, 144, 224, 176, 144, 144, 240, 96, 96, 112,
                                   192, 240, 144, 112, 112, 176, 96, 192);
  SFX_DECAY: array[0..20] of Byte = (36, 0, 0, 24, 16, 0, 7, 12, 8, 0, 14, 16, 12, 34, 9, 6, 14,
                                     26, 20, 24, 16);
  SFX_FRAMES: array[0..20] of Byte = (6, 3, 4, 3, 2, 3, 25, 9, 3, 3, 6, 5, 8, 5, 12, 24, 7, 4, 8,
                                      4, 12);
  SFX_NEXT: array[0..20] of Byte = (0, 13, 14, 16, 17, 18, 0, 0, 19, 20, 0, 0, 0, 0, 15, 0, 0, 0,
                                    0, 0, 0);

var
  chFrames: array[0..3] of Byte absolute $0618;
  chPrio: array[0..3] of Byte absolute $061C;
  chAudf: array[0..3] of Byte absolute $0620;
  chRow: array[0..3] of Byte absolute $0624;
  chVol: array[0..3] of Byte absolute $0628;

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
  their own last pulse. }
procedure PokeyPlay(cueId: Byte);
begin
  asm {
    txa
    pha
    lda cueId
    and #15
    tay
    ldx adr.SFX_CHAN,y
    lda cueId
    :4 lsr @
    sta cueId
    lda adr.chFrames,x
    beq pp_take
    cpy #SFX_TRUCK
    bcs pp_done
    lda cueId
    cmp adr.chPrio,x
    bcc pp_done
pp_take:
    lda #0                ; the interrupt leaves the channel alone
    sta adr.chFrames,x
    lda cueId
    sta adr.chPrio,x
    jsr pp_part
pp_done:
    pla
    tax
    jmp pp_exit
pp_part:                  ; part Y on channel X; the frames go last
    tya
    sta adr.chRow,x
    lda adr.SFX_AUDF,y
    sta adr.chAudf,x
    lda adr.SFX_VOL,y
    sta adr.chVol,x
    lda adr.SFX_FRAMES,y
    sta adr.chFrames,x
    rts
pp_exit:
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
    ldy adr.chRow,x
    dec adr.chFrames,x
    bne pt_play
    lda adr.SFX_NEXT,y
    beq pt_silence
    tay
    jsr POKEYPLAY.pp_part
pt_play:
    lda adr.SFX_DIST,y    ; the pitch jumps about by up to 28
    and #7
    and $D20A
    asl @
    asl @
    adc adr.chAudf,x
    pha
    lda adr.chVol,x
    :4 lsr @
    sta pt_volume+1
    lda adr.SFX_DIST,y
    and #$F0
pt_volume:
    ora #0
    pha
    clc
    lda adr.chAudf,x
    adc adr.SFX_STEP_D,y
    sta adr.chAudf,x
    sec
    lda adr.chVol,x
    sbc adr.SFX_DECAY,y
    bcs pt_loud
    lda #0
pt_loud:
    sta adr.chVol,x
    txa
    asl @
    tay
    pla
    sta $D201,y
    pla
    sta $D200,y
    jmp pt_next
pt_silence:
    txa
    asl @
    tay
    lda #0
    sta $D201,y
pt_next:
    dex
    bpl pt_channel
  };
end;

end.
