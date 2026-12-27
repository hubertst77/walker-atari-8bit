{
  Walker Atari 8-bit - Berlin, Los Angeles, Middle East, War 2420
  Compiler: Mad-Pascal 1.7.x + MADS
  Target:   Atari 800XL / 65XE / 130XE (64 KB RAM), PAL/NTSC

  Controls:
    Joystick Port 1 (STICK0/STRIG0) : Move crosshair & FIRE
    Z / X (continuous hold)         : Walk left / right (stomp infantry!)
    SPACE (continuous hold)         : Fire (alternative to joystick button)
    RETURN                          : Restart after Game Over / Stage Clear

  Memory map (BASIC ROM explicitly disabled via PORTB $D301 bit 1 = 1):
    $0052 - $0078, $00D4 - $00DF, $00E8 - $00EF, $00F4 - $00FF : busiest variables;
                    the OS leaves them alone while it reads the disk
    $0100 - $01C3 : moved soldiers and their table, below the processor stack
    $1F60 - $1FFF : three more moved soldiers
    $0400 - $047F : game state
    $0480 - $052F : entity arrays
    $0540 - $0617 : blasts for the street palette
    $0618 - $067F : sound channels, buffers and PMG state
    $0680 - $06FF : DLI routine (switches palette to copper/cream HUD)
    $0340 - $03F1 : players for the sky, state of the train cars
    $0700 - $07FF : disk catalog, later a part of WalkOn
    $0800 - $0FF7 : Playfield Buffer 1 rows 0..50   (51 * 40 = 2040 B)
    $1000 - $1E87 : Playfield Buffer 1 rows 51..143 (93 * 40 = 3720 B)
    $1E88 - $1F67 : Dirty rectangles for both playfield buffers
    $2000 - $97FF : Program code, Stage 1 assets and BSS
    $9800 - $9AFF : boss of the zone, PMG does not use this part
    $9B00 - $9FFF : missiles and players (base $9800, single line)
    $A000 - $AFEF : Playfield Buffer 0 rows 0..101  (102 * 40 = 4080 B)
    $B000 - $B68F : Playfield Buffer 0 rows 102..143 (42 * 40 = 1680 B)
    $B800 - $BBBF : HUD ANTIC Mode E        ( 24 * 40 =  960 B)
    $BC00 - $BCB4 : Display List 0 (Buffer 0)
    $BCB5 - $BD69 : Display List 1 (Buffer 1)
    $BD6A - $BE1E : Display List 2 (Buffer 2)
    $B690, $BE20  : clean copy of the street
    The OS ROM is switched off, KernelNMI replaces its interrupts:
    $C000 - $CFEF : Playfield Buffer 2 rows 0..101
    $D800 - $DE8F : Playfield Buffer 2 rows 102..143
    $DE90 - $DFDF : dirty rectangles, 28 per buffer
    $DFE0 - $E0FF : addresses of the clean background rows
    $E100 - $E1FF : letters of the OS font
    $E200 - $E4CF : walker players P1..P3
    $E4D0 - $F9C7 : panorama rows 58..118 (88 bytes each)
    $F9C8 - $FC97 : street rows
    $FC98 - $FFF7 : playfield row addresses for all three buffers
    $FFFA - $FFFF : interrupt vectors
}
program Walker;

{$define TRAINER}   { test keys: E no damage, 1..4 the boss of each zone }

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
  DL1_ADDR    = $BCB5;
  DL2_ADDR    = $BD6A;
  { RAM under the OS ROM, available on every 64 KB XL/XE }
  BUF2_P1     = $C000;   { Buffer 2 rows 0..101:  4080 B ($C000..$CFEF) }
  BUF2_P2     = $D800;   { Buffer 2 rows 102..143: 1680 B ($D800..$DE8F) }
  BG_LO       = $DFE0;   { address of each clean background row }
  BG_HI       = $E070;
  FONT_PAGE   = $E100;   { letters copied from the OS font }
  PLAYERS     = $E200;   { walker: cab and 9 leg poses, 3 columns of 24 lines }
  PANO_HIGH   = $E4D0;   { panorama rows 58..118 }
  { Clean copies of the street, bodies are painted over the original. }
  CLEAN_1     = $B690;   { rows 119..125, shown again as rows 137..143 }
  CLEAN_2     = $BE20;   { rows 125..136 }
  STREET      = $F9C8;   { street rows 119..136, 40 bytes each }
  TILT        = $1E88;   { players of the three tilted cabs, 72 bytes each }
  { While he walks on, buffers 0 and 1 hold other things. }
  PAN_LIST    = $0800;   { two display lists, 1 KB apart }
  PAN_CLEAN   = $1000;   { what is behind the walker on his way, 48 rows of 64 }
  PAN_NIBBLE  = $1C00;   { shape bytes moved by two pixels, four tables of 64 }
  PAN_EMPTY   = $1D00;   { 48 rows without a walker }
  PAN_TURN    = $1E20;   { a street row twice }
  PAN_STREET  = $A000;   { 25 street rows of 96 }
  PAN_CODE    = $0700;   { a part of WalkOn }
  PAN_MORE    = $B7A8;   { and another one, behind CLEAN_1 }
  SECTOR      = $BE20;   { disk buffer, later CLEAN_2 }
  SHAPES      = $0340;   { players for soldiers and aircraft above the walker }
  BOSS        = $9800;   { 768 bytes below the missiles: boss halves or three train cars }
  HIGH_LOAD   = $A000;   { this block arrives with the program file }
  SP_ANY      = 0;
  SP_CAR      = 1;
  SP_TOWER    = 2;
  SP_MINE     = 3;
  SP_CRATE    = 4;
  SP_PARA     = 6;
  SP_HELI     = 7;
  SP_DRONE    = 8;
  SP_PLANE    = 9;
  SP_BOMBER   = 10;
  SP_TRUCK    = 11;
  SP_TANK     = 12;
  SP_FLASH    = 13;
  SP_FIRE     = 14;
  MEN_1       = $0100;   { soldiers moved by 1..3 pixels: the unused part of the stack }
  MEN_2       = $1F60;   { and what is left behind the tilted cabs }
  LANE_SHAPE   = $A0;     { one row of a machine, unused part of the expression stack }
  LANE_MASK    = $B0;
  TOP_END     = 111;     { player lines from here on belong to the walker }
  SCR_W       = 160;
  SCR_WB      = 40;
  SCR_H       = 144;
  STREET_Y    = 115;     { from here colour 3 is green }
  GY          = 128;     { ground baseline (feet level) }

  HURT        = 60;      { shield below which the damage shows }
  MAN_RUN     = 128;     { Pose: a running man }
  MAX_FALL    = 4;
  TOSSED      = 240;     { fallV of a man thrown up, 15 ticks; 16 less: to the right, 32 less: high up }
  PANIC       = 127;     { solCd of a man who runs from the walker }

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
  OVER_TICKS  = 52;       { length of the walker's destruction sequence }
  WRECK_TICK  = 14;       { from here on only the legs are left }
  MAX_DIRTY   = 28;
  MAX_ENEMIES = 6;        { active enemies/vehicles on the hard level, see NextLevel }
  MAX_PENDING = 16;

  { Atari POKEY KBCODE ($D209 and $3F) scan codes }
  KEY_RETURN  = 12;
  KEY_D       = 58;
  KEY_P       = 10;
  KEY_X       = 22;
  KEY_Z       = 23;
  KEY_SPACE   = 33;
  KEY_NONE    = 255;

  { 9-row crosshair sprite for Player 0 }
  CROSS: array[0..26] of Byte = (
    %00010000,
    %00101000,
    %01000100,
    %10000010,
    %10010010,
    %10000010,
    %01000100,
    %00101000,
    %00010000,
    $C6,$82,$82,$00,$10,$00,$82,$82,$C6,
    $38,$44,$44,$00,$54,$00,$44,$44,$38
  );


  TRAIN_HP_INIT: array[0..4] of Byte = (10, 11, 9, 5, 8);

var
  STICK0:   Byte absolute $0278;
  STRIG0:   Byte absolute $0284;
  CH:       Byte absolute $02FC;
  KBCODE:   Byte absolute $D209;
  SKSTAT:   Byte absolute $D20F;
  NMIEN_HW: Byte absolute $D40E;

  ROW_ADDR: array[0..431] of Word absolute $FC98;
  curBuf: Byte absolute $6E;
  bufOff: Word absolute $70;
  dirtyOff: Byte absolute $DA;
  bufScrollX: array[0..2] of Byte absolute $0638;
  dirtyCnt: array[0..2] of Byte absolute $063B;
  readyBuf: Byte absolute $F6;          { finished buffer waiting for a VBL, or $FF }
  lastFlip: Byte absolute $063F;          { clock value of the last buffer change }
  lastKey: Byte absolute $0640;
  drawPose: Byte absolute $0641;          { legs of the frame being drawn: 0 idle, 1..8 stride }
  headPose: Byte absolute $0642;          { 0 level, 1 and 2 raised, 3 lowered; follows the gun }
  bufWalk: array[0..2] of Byte absolute $0643;  { byte column of the walker in each buffer }
  drawDrop: Byte absolute $0646;          { cab lines missing at the top, 24 for a wreck }
  oldPose: Byte absolute $0647;  { what the players hold now }
  oldDrop: Byte absolute $0648;
  oldHead: Byte absolute $0649;
  { State belonging to the finished buffer. PMG follows its flip. }
  pEshAct: array[0..3] of Byte absolute $064A;
  pEshX: array[0..3] of Byte absolute $064E;
  pEshY: array[0..3] of Byte absolute $0652;
  pHpos0: Byte absolute $0656;
  pCy: Byte absolute $0657;
  pFlash: Byte absolute $0658;
  pCab: Byte absolute $0659;
  pPose: Byte absolute $065A;
  pDrop: Byte absolute $065B;
  pHead: Byte absolute $065C;
  { P1..P3 are free above the walker. There they colour up to three men or
    aircraft; a DLI in row 79 hands them back. Y = 0 is unused. }
  topY:  array[0..2] of Byte absolute $065D;     { the frame being drawn }
  topX:  array[0..2] of Byte absolute $0660;
  topS:  array[0..2] of Byte absolute $0663;     { number in SHAPES }
  pTopY: array[0..2] of Byte absolute $0666;     { the finished one }
  pTopX: array[0..2] of Byte absolute $0669;
  pTopS: array[0..2] of Byte absolute $066C;
  topOld: array[0..2] of Byte absolute $066F;    { what the players hold now }
  topH:  array[0..2] of Byte absolute $0672;
  topZ:  array[0..2] of Byte absolute $0675;
  bodyH: Byte absolute $0678;
  bodyInk: Byte absolute $0679;
  topOldS: array[0..2] of Byte absolute $04F6;    { a gap in the entity page }
  topCnt: Byte absolute $067A;
  { What still stands untouched in each buffer: AddDirty clears it. }
  legOk: array[0..2] of Byte absolute $067D;     { pose of the legs + 1 }
  carOk: array[0..65] of Byte absolute $03B0;    { train cars, from dirtyOff on }
  topShape: Byte absolute $68;                 { shape of the next Sprite, 0 = none }
  topLeft: Byte absolute $067C;
  flap: Byte absolute $69;                     { clock bit which animates the next Sprite }
  dirtyX:     array[0..83] of Byte absolute $DE90;
  dirtyY:     array[0..83] of Byte absolute $DEE4;
  dirtyW:     array[0..83] of Byte absolute $DF38;
  dirtyH:     array[0..83] of Byte absolute $DF8C;
  bossPtr: Word;
  { Sixteen steps of a soldier, by his column: address of the shape }
  ManShape: array[0..15] of Word absolute $01A0;
  zpSrc: Word absolute $E0;
  zpDst: Word absolute $E2;
  zpMsk: Word absolute $E4;
  zpCnt: Byte absolute $E6;
  zpVal: Byte absolute $E7;

  { Game state }
  gameState: Byte absolute $77;
  zoneNum: Byte absolute $74;       { 0 Berlin, 1 Los Angeles, 2 Middle East, 3 War 2420 }
  zoneSec: Word absolute $DB;       { next disk sector of the zone being loaded }
  zoneBase: Word absolute $E8;       { first page of the zones, 0 = not started from our disk }
  trainer: Byte absolute $0406;       { E: shots do no harm, for tests }
  jumpBoss: Byte absolute $0407;       { keys 1..4: start just before the boss }
  bossCol: Byte absolute $D6;       { byte column + 16 }
  bossRow: Byte absolute $EC;       { top line }
  bossDir: Byte absolute $FA;
  bossTick: Byte absolute $EF;
  bossHp: Byte absolute $DE;
  hudBoss: Byte absolute $040D;
  blitCut: Byte absolute $040E;       { columns hidden behind the left edge }
  pCoreX: Byte absolute $040F;  { orange heart of a blast, made of M2 and M3 }
  pCoreY: Byte absolute $0410;
  pCore: Byte absolute $0411;
  oldCore: Byte absolute $0412;
  palNew: Byte absolute $0413;       { 1 = take the zone palette with the next picture }
  shotMask: Byte absolute $73;       { 0 = the shots of the ship are drawn as orbs, not as missiles }
  beamT: Byte absolute $0458;        { the beam of a drone: 5 waits, 4..1 burns }
  lockNo: Byte absolute $0454;       { machine under the crosshair by the numbers of HitMachines, 0 = none }
  lockT: Byte absolute $0455;        { steps the brackets are still shown }
  lockArt: Byte absolute $0456;      { 0 crosshair, 9 brackets, 18 ring: lines of CROSS }
  pLock: Byte absolute $062C;
  oldLock: Byte absolute $062D;
  zoneLeg: Byte absolute $F4;       { 0 = 1/2, 1 = 2/2 }
  waveNum: Byte absolute $F5;       { 0..4 }
  waveTimer: Byte absolute $0416;
  shake: Byte absolute $0417;       { TV frames the picture still shakes }
  blastX: Byte absolute $0418;      { a machine blows up there, 0 = no }
  holes: Byte absolute $0441;       { in the boss, see BossHole }
  torchT: Byte absolute $0452;       { ticks a man in flames still has, 0 = there is none }
  torchX: Byte absolute $0453;
  level: Byte absolute $041A;        { 0 hard, 1 normal, 2 easy }
  unitMax: Byte absolute $041B;      { active enemies at a time }
  score: Word absolute $6C;
  lives: Byte absolute $0419;
  overTimer: Byte absolute $D7;       { destruction sequence after the last life }
  shield: Byte absolute $75;
  heat: Byte absolute $72;
  overheated: Byte absolute $EA;       { 0 or 1 }
  hudLeg: Byte absolute $0420;
  hudWave: Byte absolute $0421;
  hudLives: Byte absolute $0422;
  hudHeat: Byte absolute $0423;
  hudShield: Byte absolute $0424;
  hudOverheat: Byte absolute $0425;
  hudMessage: Byte absolute $0426;
  hudScore: Word absolute $0427;
  hudDirty: Byte absolute $78;       { 0 or 1 }
  fireCool: Byte absolute $F8;
  walkDir: Byte absolute $D4;   { 255 left, 0 idle, 1 right }
  walkerFrame: Byte absolute $F7;
  walkMoved: Byte absolute $042E;       { 1 if the walker actually moved this frame }
  stepTimer: Byte absolute $042F;
  flashTimer: Byte absolute $EB;
  scrollX: Byte absolute $0431;       { byte offset of the view in the panorama }
  frameCnt: Byte absolute $DD;
  frameStart: Byte absolute $0433;
  aliveCnt: Byte absolute $FB;

  { Walker & crosshair screen coordinates }
  wx: Byte absolute $6F;           { Walker left X in pixels (88..134): WalkOn needs a column to his right }
  cx: Byte absolute $D9;           { Crosshair screen coords (6..152, 12..124) }
  cy: Byte absolute $D8;
  prevP0Y: Byte absolute $0438;
  oldShotY: array[0..3] of Byte absolute $0439;
  gunPrevWX: Byte absolute $043D;
  gunPrevCX: Byte absolute $043E;
  gunPrevCY: Byte absolute $043F;
  gunPrevDrop: Byte absolute $0440;
  cabDrop: Byte absolute $F9;           { the cab sinks one line during weight transfer }
  gunX: array[0..7] of Byte absolute $0442;
  gunY: array[0..7] of Byte absolute $044A;
  panFine: Byte absolute $053E;       { pixels, for HSCROL; see WalkOn }
  topIdx: Byte absolute $0539;    { not $F2: BlitWalker may be interrupted }
  smokeX: Byte absolute $04F2;        { the last wreck smokes there, 0 = none }
  panDue: Byte absolute $04F1;        { 1 = the next view and wave are chosen, walk there }
  trainIn: Byte absolute $0523;       { columns the train still has to drive }
  bossPar: array[0..5] of Byte absolute $0479;  { half width, height, HP, reload, muzzle x, y }

  { Flat parallel entity arrays (fast 6502 LDA abs,X & zero struct-array bugs!) }
  { Entities live in the free OS page 4, set to zero at the start }
  solAct:  array[0..MAX_SOL-1] of Byte absolute $0480;
  solX:    array[0..MAX_SOL-1] of Byte absolute $0486;
  solCd:   array[0..MAX_SOL-1] of Byte absolute $048C;
  solReserved: array[0..MAX_SOL-1] of Byte absolute $0492;
  pendingEnemy: array[0..MAX_PENDING-1] of Byte absolute $0498;
  pendingCnt: Byte absolute $63;

  tankAct: array[0..MAX_TANK-1] of Byte absolute $04A8;
  tankX:   array[0..MAX_TANK-1] of Byte absolute $04AA;
  tankHp:  array[0..MAX_TANK-1] of Byte absolute $04AC;
  tankCd:  array[0..MAX_TANK-1] of Byte absolute $04AE;

  mineAct: array[0..MAX_MINE-1] of Byte absolute $04B0;
  mineX:   array[0..MAX_MINE-1] of Byte absolute $04B3;

  heliAct: Byte absolute $52;
  heliX: Byte absolute $53;
  heliY: Byte absolute $0465;      { below $70 for HitMachines }
  heliHp: Byte absolute $0474;
  heliCd: Byte absolute $0457;
  crateAct: Byte absolute $61;
  crateX: Byte absolute $0459;
  crateY: Byte absolute $62;

  snAct:   array[0..MAX_SNIPER-1] of Byte absolute $04B6;
  snX:     array[0..MAX_SNIPER-1] of Byte absolute $04B8;
  snY:     array[0..MAX_SNIPER-1] of Byte absolute $04BA;
  snCd:    array[0..MAX_SNIPER-1] of Byte absolute $04BC;
  snFlash: array[0..MAX_SNIPER-1] of Byte absolute $04BE;

  climberAct: Byte absolute $54;
  climberPhase: Byte absolute $045C;
  climberX: Byte absolute $55;
  climberY: Byte absolute $56;
  climberShakes: Byte absolute $045F;
  climberLastShake: Byte absolute $0460;
  bombTimer: Byte absolute $64;
  climberDir: Byte absolute $57;

  bomberAct: Byte absolute $59;
  bomberX: Byte absolute $5A;
  bomberY: Byte absolute $0466;
  bomberHp: Byte absolute $0467;
  bomberCd: Byte absolute $0468;
  bombAct: array[0..MAX_BOMB-1] of Byte absolute $04C0;
  bombX:   array[0..MAX_BOMB-1] of Byte absolute $04C3;
  bombY:   array[0..MAX_BOMB-1] of Byte absolute $04C6;
  bombVy:  array[0..MAX_BOMB-1] of Byte absolute $04C9;

  planeAct: Byte absolute $5B;
  planeX: Byte absolute $5C;
  planeY: Byte absolute $046B;
  planeHp: Byte absolute $046C;
  planeDrop: Byte absolute $046D;
  paraAct:  array[0..MAX_PARA-1] of Byte absolute $04CC;
  paraX:    array[0..MAX_PARA-1] of Byte absolute $04CF;
  paraY:    array[0..MAX_PARA-1] of Byte absolute $04D2;
  paraReserved: array[0..MAX_PARA-1] of Byte absolute $04D5;

  truckAct: Byte absolute $5D;
  truckX: Byte absolute $5E;
  truckHp: Byte absolute $0470;
  truckParked: Byte absolute $0471;
  truckCargo: Byte absolute $0472;
  truckCd: Byte absolute $5F;
  towerAct: Byte absolute $60;
  towerX: Byte absolute $0475;
  towerHp: Byte absolute $0476;
  towerCd: Byte absolute $0477;

  expAct:   array[0..MAX_EXP-1] of Byte absolute $04D8;
  expX:     array[0..MAX_EXP-1] of Byte absolute $04DB;
  expY:     array[0..MAX_EXP-1] of Byte absolute $04DE;
  expTimer: array[0..MAX_EXP-1] of Byte absolute $04E1;

  pshAct:  array[0..MAX_SH-1] of Byte absolute $04E4;
  pshX:    array[0..MAX_SH-1] of Byte absolute $04E7;
  pshY:    array[0..MAX_SH-1] of Byte absolute $04EA;
  { Speeds are signed bytes; a sum outside the screen wraps to 160 or more. }
  pshDx:   array[0..MAX_SH-1] of Byte absolute $04ED;
  pshDy:   array[0..MAX_SH-1] of Byte absolute $04F3;
  pshLife: array[0..MAX_SH-1] of Byte absolute $04F9;   { 0 = it has struck, shown once more }
  pshTx, pshTy: array[0..MAX_SH-1] of Byte;             { where the crosshair was }

  eshAct:  array[0..MAX_ES-1] of Byte absolute $04FC;
  eshX:    array[0..MAX_ES-1] of Byte absolute $0500;
  eshY:    array[0..MAX_ES-1] of Byte absolute $0504;
  eshKind: array[0..MAX_ES-1] of Byte absolute $0461;   { + 1 = falls, + 2 = bursts and can be shot }
  eshNew: Byte absolute $045E;        { slot of the last enemy shot, MAX_ES = there was none }
  shotWide: Byte absolute $0469;      { size bits of rockets }
  pShotWide: Byte absolute $046A;
  specOn: Byte absolute $046E;        { soldier 0 throws grenades or carries a launcher }
  droneLeft: Byte absolute $046F;
  droneDx: Byte absolute $045A;
  droneBack: Byte absolute $045B;
  eshDx:   array[0..MAX_ES-1] of Byte absolute $0508;
  eshDy:   array[0..MAX_ES-1] of Byte absolute $0510;
  eshLife: array[0..MAX_ES-1] of Byte absolute $0518;

  SPR_EXP_D: array[0..215] of Byte absolute $0540;  { blasts without colour 3 }

  { Men and aircraft shot down fall to the street. Y = 0 is unused. }
  fallY: array[0..MAX_FALL-1] of Byte absolute $050C;
  { Player lines above the picture are never shown }
  fallX: array[0..MAX_FALL-1] of Byte absolute $9D00;
  fallV: array[0..MAX_FALL-1] of Byte absolute $0514;
  fallM: array[0..MAX_FALL-1] of Byte absolute $9D04;     { 1 = machine }

  trainAct: Byte absolute $65;
  carHp:    array[0..MAX_CAR-1] of Byte absolute $051C;
  muzzleX: Byte absolute $0521;       { flash at the gun of the boss }
  muzzleY: Byte absolute $0522;
  muzzleT: Byte absolute $6B;
  shotSize: Byte absolute $0524;
  bodyNo: Byte absolute $0525;
  hudPos: Word absolute $FC;          { where HudChar writes next }
  best: Word absolute $053A;          { best score, kept on the disk }
  bestCheck: Word absolute $053C;     { best with all bits turned: written with it }
  bestNew: Byte absolute $053F;       { 1 = the disk does not know it yet }
  splashT: Byte absolute $6A;       { drops of blood, made of M2 and M3 }
  splashX: Byte absolute $0531;
  splashY: Byte absolute $0532;
  shotNo: Byte absolute $0533;        { the shot Hit looks at }
  shotX: Byte absolute $66;
  shotY: Byte absolute $67;
  pictBase: Word absolute $ED;       { first page of the pictures, 0 = none }
  carCd:    array[0..MAX_CAR-1] of Byte absolute $0526;
  carSx:    array[0..MAX_CAR-1] of Byte absolute $052B;

{ =========================================================================
  Display List, DLI & PMG
  ========================================================================= }

{ Three lists of 181 bytes: 24 blank lines, 144 rows with a second
  address where the buffer is split, a DLI before the street, two blank
  lines with the HUD DLI and 24 HUD lines. }
procedure BuildDisplayList;
begin
  asm {
    ; Runs once, before InitPMG clears this place. Costs nothing afterwards.
    jsr far_list
    jmp done_list
back_list = *
    org $9B00
far_list
    ldy #180
    lda #$0E
list_fill:
    sta DL_ADDR,y
    sta DL1_ADDR,y
    sta DL2_ADDR,y
    dey
    cpy #$FF
    bne list_fill
    txa
    pha
    ldx #10
list_common:
    ldy list_at,x
    lda list_op,x
    sta DL_ADDR,y
    sta DL1_ADDR,y
    sta DL2_ADDR,y
    dex
    bpl list_common
    pla
    tax
    lda #$8E             ; row 79, see InstallDLI
    sta DL_ADDR+84
    sta DL1_ADDR+86
    sta DL2_ADDR+84
    lda #<SCREEN_ADDR
    sta DL_ADDR+4
    lda #>SCREEN_ADDR
    sta DL_ADDR+5
    lda #$4E
    sta DL_ADDR+107
    lda #<SCREEN_P2
    sta DL_ADDR+108
    lda #>SCREEN_P2
    sta DL_ADDR+109
    lda #<DL_ADDR
    sta DL_ADDR+179
    lda #>DL_ADDR
    sta DL_ADDR+180
    lda #<BUF1_P1
    sta DL1_ADDR+4
    lda #>BUF1_P1
    sta DL1_ADDR+5
    lda #$4E
    sta DL1_ADDR+56
    lda #<BUF1_P2
    sta DL1_ADDR+57
    lda #>BUF1_P2
    sta DL1_ADDR+58
    lda #<DL1_ADDR
    sta DL1_ADDR+179
    lda #>DL1_ADDR
    sta DL1_ADDR+180
    lda #<BUF2_P1
    sta DL2_ADDR+4
    lda #>BUF2_P1
    sta DL2_ADDR+5
    lda #$4E
    sta DL2_ADDR+107
    lda #<BUF2_P2
    sta DL2_ADDR+108
    lda #>BUF2_P2
    sta DL2_ADDR+109
    lda #<DL2_ADDR
    sta DL2_ADDR+179
    lda #>DL2_ADDR
    sta DL2_ADDR+180
    jmp list_done
list_at:
    .byte 0,1,2,3,121,134,151,152,153,154,178
list_op:
    .byte $F0,$70,$70,$4E,$8E,$8E,$90,$4E,<HUD_ADDR,>HUD_ADDR,$41
list_done:
    rts
end_list = *
    org back_list
done_list
  };
end;

procedure InstallDLI;
begin
  asm {
    lda #$40             ; an interrupt between the two halves would jump into nowhere
    sta $D40E
    lda #<dli_front
    sta $0200
    lda #>dli_front
    sta $0201
    lda #$C0
    sta $D40E
    jmp dli_done
    ; Players: at the top they are set for the sky, in row 79 for the walker.
dli_front:
    pha
    lda $D40B
    cmp #$38
    bcc dli_players
    cmp #$4C
    bcs dli_low
    sta $D40A            ; no cycle to lose before line 115
    jmp DLI_ADDR+15
dli_low:
    jmp DLI_ADDR+8
dli_players:
    cmp #$20
    bcs dli_walker
    txa
    pha
    ldx #2
dli_sky:
    lda adr.topH,x
    sta $D001,x
    lda adr.topZ,x
    sta $D009,x
    dex
    bpl dli_sky
    pla
    tax
    lda #0
    jmp DLI_ADDR+4
dli_walker:
    lda bodyInk
    sta $D013
    sta $D014
    sta $D015
    lda #0
    sta $D009
    sta $D00A
    sta $D00B
    lda bodyH
    sta $D001
    clc
    adc #8
    sta $D002
    adc #8
    sta $D003
    pla
    rti
dli_done:
  };
end;

procedure InitRowTable;
begin
  asm {
    ; Runs once, before InitPMG clears this place. Costs nothing afterwards.
    jsr far_rows
    jmp done_rows
back_rows = *
    org $9C00
far_rows
    lda #<adr.ROW_ADDR
    sta $E2
    lda #>adr.ROW_ADDR
    sta $E3
    txa
    pha
    ldx #0
row_run:
    lda row_lo,x
    sta $E0
    lda row_hi,x
    sta $E1
    lda row_cnt,x
    sta $E6
row_next:
    ldy #0
    lda $E0
    sta ($E2),y
    iny
    lda $E1
    sta ($E2),y
    clc
    lda $E0
    adc #40
    sta $E0
    bcc row_same_page
    inc $E1
row_same_page:
    clc
    lda $E2
    adc #2
    sta $E2
    bcc row_same_table
    inc $E3
row_same_table:
    dec $E6
    bne row_next
    inx
    cpx #6
    bne row_run
    jmp row_done
row_lo:
    .byte <SCREEN_ADDR,<SCREEN_P2,<BUF1_P1,<BUF1_P2,<BUF2_P1,<BUF2_P2
row_hi:
    .byte >SCREEN_ADDR,>SCREEN_P2,>BUF1_P1,>BUF1_P2,>BUF2_P1,>BUF2_P2
row_cnt:
    .byte 102,42,51,93,102,42
row_done:
    pla
    tax
    rts
    org back_rows
done_rows
  };
end;

procedure InitPMG;
begin
  FillChar(Pointer(PMG_BASE + $300), $0500, 0);
  asm {
    lda #>PMG_BASE
    sta $D407
    lda #3
    sta $D01D
    lda #$11             ; players above playfield, missiles are a fifth one
    sta $026F
    lda #$1E             ; yellow crosshair, the VBI colours the rest
    sta $02C0
    lda #0
    ldy #3
pmg_clear:
    sta $D008,y          ; single width
    sta adr.oldShotY,y
    dey
    bpl pmg_clear
    sta $D00C
    sta prevP0Y
    sta oldCore
    lda #$FF
    sta oldPose
  };
end;

procedure UpdateCrosshairPMG;
const
  missileBits: array[0..3] of Byte = ($03,$0C,$30,$C0);
begin
  { M0..M3 share a byte per scanline. Clear ALL old lines first,
    then OR pairs, including when shots cross or fly side by side. }
  asm {
    txa
    pha
    ldx #3
    lda #0
erase_m:
    ldy adr.oldShotY,x
    sta $9B00,y
    sta $9B01,y
    sta $9B02,y
    sta $D004,x
    sta adr.oldShotY,x
    dex
    bpl erase_m
    ldy oldCore
    beq core_erased
    ldx #11
core_erase:
    sta $9B00,y
    iny
    dex
    bpl core_erase
core_erased:
    ldx #3
draw_m:
    lda adr.pEshAct,x
    beq next_m
    lda adr.pEshX,x
    clc
    adc #48
    sta $D004,x
    lda adr.pEshY,x
    clc
    adc #31
    sta adr.oldShotY,x
    tay
    .rept 3
      lda adr.missileBits,x
      ora $9B00+#,y
      sta $9B00+#,y
    .endr
next_m:
    dex
    bpl draw_m
    ; Heart of a blast: M2 and M3 side by side, two pixels per bit.
    ; Rockets of the carrier are four times wider than bullets, and white.
    ldx #0
    lda trainAct
    beq shot_size
    lda zoneNum
    cmp #2
    bne shot_size
    dex
shot_size:
    txa
    ora pShotWide         ; a rocket is four times as long
    tax
    stx shotSize
    clc
    lda #$3C
    inx
    bne shot_plain
    lda #$0E
shot_plain:
    ldx shotSize
    ldy pCoreY
    sty oldCore
    beq core_size
    lda pCoreX
    sta $D007
    adc #4
    sta $D006
    ldx pCore
core_line:
    lda core_bits,x
    ora $9B00,y
    sta $9B00,y
    iny
    inx
    txa
    and #15
    cmp #12
    bne core_line
    lda shotSize
    and #$0F
    ora #$50
    tax
    lda pCore
    cmp #64
    lda #$2A
    bcc core_size
    lda #$36
core_size:
    stx $D00C
    sta $02C7
    pla
    tax
    jmp core_end
core_bits:
    .byte 0,0,0,0,$60,$F0,$F0,$60,0,0,0,0,0,0,0,0
    .byte 0,0,$60,$F0,$F0,$F0,$F0,$F0,$F0,$60,0,0,0,0,0,0
    .byte 0,$60,$F0,$F0,$90,$90,$90,$90,$F0,$F0,$60,0,0,0,0,0
    .byte 0,$90,0,$60,$90,0,0,$90,$60,0,$90,0,0,0,0,0
    .byte 0,0,$40,$60,$F0,$70,$60,$20,0,0,0,0,0,0,0,0
    .byte $10,$80,$20,$50,$80,$30,$40,$90,0,$20,$80,$10
core_end:
  };
  { P0 retains its nine rows until the vertical position or the shape changes. }
  asm {
    txa
    pha
    lda pHpos0
    sta $D000
    lda pCy
    clc
    adc #28
    ldx pLock
    ldy prevP0Y
    cmp prevP0Y
    bne cursor_moved
    cpx oldLock
    beq cursor_same
    bne cursor_paint
cursor_moved:
    sta prevP0Y
    lda #0
    .rept 9
      sta PMG_BASE+$400+#,y
    .endr
    ldy prevP0Y
cursor_paint:
    stx oldLock
    lda #9
    sta $F0
cursor_line:
    lda adr.CROSS,x
    sta PMG_BASE+$400,y
    inx
    iny
    dec $F0
    bne cursor_line
cursor_same:
  };
  { The walker: three players side by side, painted over the black
    outline and highlights which the frame buffer already holds. }
  asm {
    lda pCab
    clc
    adc #48
    sta bodyH
    ldx #$86
    lda pFlash
    cmp #4
    bcc body_colour
    ldx #$2A
body_colour:
    stx bodyInk
    lda pPose
    cmp oldPose
    bne body_paint
    lda pDrop
    cmp oldDrop
    bne body_paint
    lda pHead
    cmp oldHead
    bne body_paint
    jmp body_same
body_paint:
    ldx pDrop
    stx oldDrop
    beq body_cab
    lda #0
body_clear:
    sta $9D00+112,x
    sta $9E00+112,x
    sta $9F00+112,x
    dex
    bne body_clear
body_cab:
    lda pHead
    sta oldHead
    and #3
    tay
    lda cab_lo,y
    sta $F0
    lda cab_hi,y
    sta $F1
    ldx pDrop
    cpx #24
    bcs body_legs
    ; Three columns of 24 lines. The lowered cab loses its last line.
    ldy #0
body_cab1:
    lda ($F0),y
    sta $9D00+113,x
    iny
    inx
    cpx #24
    bne body_cab1
    ldy #24
    ldx pDrop
body_cab2:
    lda ($F0),y
    sta $9E00+113,x
    iny
    inx
    cpx #24
    bne body_cab2
    ldy #48
    ldx pDrop
body_cab3:
    lda ($F0),y
    sta $9F00+113,x
    iny
    inx
    cpx #24
    bne body_cab3
    lda pHead             ; 4 and more: with holes
    cmp #4
    bcc body_legs
    lda pDrop
    adc #112              ; carry is set
    sta $F0
    ldx #6
body_hole:
    lda hole_page,x
    sta $F1
    ldy hole_line,x
    lda ($F0),y
    and hole_keep,x
    sta ($F0),y
    dex
    bpl body_hole
body_legs:
    ldy pPose
    sty oldPose
    lda leg_lo,y
    sta $F0
    lda leg_hi,y
    sta $F1
    ldx #0
    ldy #0
body_leg1:
    lda ($F0),y
    sta $9D00+137,x
    iny
    inx
    cpx #24
    bne body_leg1
    ldx #0
body_leg2:
    lda ($F0),y
    sta $9E00+137,x
    iny
    inx
    cpx #24
    bne body_leg2
    ldx #0
body_leg3:
    lda ($F0),y
    sta $9F00+137,x
    iny
    inx
    cpx #24
    bne body_leg3
    jmp body_same
hole_page:
    .byte $9F,$9F,$9F,$9F,$9E,$9E,$9D
hole_line:
    .byte 17,18,19,21,17,18,19
hole_keep:
    .byte $CF,$8F,$CF,$F3,$3F,$9F,$F9
cab_lo:
    .byte <PLAYERS,<TILT,<(TILT+72),<(TILT+144)
cab_hi:
    .byte >PLAYERS,>TILT,>(TILT+72),>(TILT+144)
leg_lo:
    .rept 9
      .byte <(PLAYERS+72+72*#)
    .endr
leg_hi:
    .rept 9
      .byte >(PLAYERS+72+72*#)
    .endr
body_same:
    ; The sky: three players, each with one shape of twelve lines.
    ldx #2
top_player:
    txa
    clc
    adc #$9D
    sta $F1
    lda #0
    sta $F0
    ldy adr.topOld,x
    beq top_new
    tya                   ; a sniper at rest stays as he is
    cmp adr.pTopY,x
    bne top_wipe
    lda adr.pTopS,x
    cmp adr.topOldS,x
    bne top_wipe
    jmp top_place
top_wipe:
    lda #0
    sta ($F0),y
    iny
    cpy #TOP_END
    bcs top_new
    tya
    clc
    sbc adr.topOld,x
    cmp #11
    bcc top_wipe
top_new:
    ldy adr.pTopY,x
    tya
    sta adr.topOld,x
    beq top_next
    lda adr.pTopS,x
    sta adr.topOldS,x
    pha
    cmp #SHP_HELI
    lda #0
    bcc top_size
    lda #1
    ldy adr.pTopS,x
    cpy #SHP_BOMBER
    bcc top_size
    lda #3
top_size:
    sta adr.topZ,x
    cmp #1
    lda DLI_ADDR+16       ; soldiers of the zone
    bcc top_ink
    cpy #SHP_DRONE        ; in the colour of the army
    beq top_ink
    lda #$86
top_ink:
    sta $02C1,x
    lda #11
    sta topLeft
    ldy adr.pTopY,x
    stx topIdx
    pla
    tax
top_paint:
    lda SHAPES,x
    sta ($F0),y
    inx
    iny
    cpy #TOP_END
    bcs top_painted
    dec topLeft
    bpl top_paint
top_painted:
    ldx topIdx
top_place:
    lda adr.pTopX,x
    sta adr.topH,x
top_next:
    dex
    bmi top_done
    jmp top_player
top_done:
    pla
    tax
  };
end;

{ Copy what PMG shows, so the game may go on while the frame waits. }
procedure SnapshotPMG;
var
  i, t: Byte;
begin
  pCoreY := 0;
  t := 4;
  if (eshAct[2] or eshAct[3]) = 0 then    { the blasts of War 2420 are cold }
    if zoneNum <> 3 then for i := 0 to MAX_EXP - 1 do
      if (expAct[i] <> 0) and (expTimer[i] > t) then
      begin
        t := expTimer[i];
        pCoreX := (expX[i] and $FC) + 50;
        pCoreY := expY[i] + 32;
        pCore := Byte(5 - Byte((t - 1) shr 1)) shl 4;
      end;
  if splashT <> 0 then
  begin
    Dec(splashT);
    if (pCoreY or eshAct[2] or eshAct[3]) = 0 then
    begin
      pCoreX := (splashX and $FC) + 44;
      pCoreY := splashY + 24;
      if splashT > 3 then pCore := 64 else pCore := 80;
    end;
  end;
  if (torchT <> 0) and ((pCoreY or eshAct[2] or eshAct[3]) = 0) then
  begin
    pCoreX := (torchX and $FC) + 48;
    pCoreY := 149;
    pCore := 0;
    if (frameCnt and 1) <> 0 then pCore := 48;
  end;
  { Sparks from a battered walker, the first heart of a blast. His holes: UpdateCrosshairPMG }
  t := Peek($D20A);
  if (shield < HURT) and (t < 40) and ((pCoreY or eshAct[2] or eshAct[3] or gameState) = 0) then
  begin
    pCoreX := (wx and $FC) + 52 + (t and 3) shl 2;
    pCoreY := 112 + t shr 1;
    pCore := 0;
  end;
  if gameState = ST_OVER then pHpos0 := 0 else pHpos0 := cx + 45;
  pShotWide := shotWide;
  asm {
    ldy #8
snap_top:
    lda adr.topY,y
    sta adr.pTopY,y
    dey
    bpl snap_top
    .rept 4
      lda adr.eshAct+#
      and shotMask
      sta adr.pEshAct+#
      lda adr.eshX+#
      sta adr.pEshX+#
      lda adr.eshY+#
      sta adr.pEshY+#
    .endr
    lda cy
    sta pCy
    lda lockArt
    sta pLock
    lda flashTimer
    sta pFlash
    lda wx
    and #$FC
    sta pCab
    lda drawPose
    sta pPose
    lda drawDrop
    sta pDrop
    lda shield
    cmp #HURT
    lda headPose
    bcs snap_whole
    adc #4
snap_whole:
    sta pHead
  };
end;

{ Colour 3 is worn by the soldiers on the street, so blasts there use
  colour 2 instead: clear the low bit of every pixel that is 3. }
procedure StreetBlasts;
begin
  asm {
    ; Runs once, before InitPMG clears this place. Costs nothing afterwards.
    jsr far_blasts
    jmp done_blasts
back_blasts = *
    org $9C60
far_blasts
    ldy #215
blast_byte:
    lda adr.SPR_EXPA_D,y
    lsr
    and #$55
    eor #$FF
    and adr.SPR_EXPA_D,y
    sta adr.SPR_EXP_D,y
    dey
    cpy #$FF
    bne blast_byte
    jmp INSTALLKERNEL.far_turn
    ert * > $9C80
    org $9C80
    ; DLI for the page at $0680: the street, the HUD, the top of the picture and
    ; the blood (see docs/GR15.md)
    .byte $48,$AD,$0B,$D4,$C9,$20,$90,$2C,$C9,$4C,$B0,$42
    .byte $8D,$0A,$D4,$A9,$BA,$8D,$18,$D0,$A9,$0A,$8D,$17
    .byte $D0,$68,$40,$8D,$0A,$D4,$A9,$00,$8D,$1A,$D0,$A9
    .byte $22,$8D,$16,$D0,$A9,$28,$8D,$17,$D0,$A9,$1E,$8D
    .byte $18,$D0,$68,$40,$AD,$C8,$02,$8D,$1A,$D0,$AD,$C4
    .byte $02,$8D,$16,$D0,$AD,$C5,$02,$8D,$17,$D0,$AD,$C6
    .byte $02,$8D,$18,$D0,$68,$40,$C9,$54,$B0,$C9,$48,$68
    .byte $48,$68,$8D,$0A,$D4,$A9,$36,$8D,$18,$D0,$68,$40
    org back_blasts
done_blasts
  };
end;

{ Take the machine over from the OS and use the RAM under its ROM.
  The VBI keeps the clock, shadows, joystick and key latch the game
  reads, and shows a finished buffer at most every second VBL. }
procedure InstallKernel;
begin
  asm {
    ; Runs once, before InitPMG clears this place. Costs nothing afterwards.
    jsr far_kernel
    jmp done_kernel
back_kernel = *
    org $9D00
far_kernel
  };
  readyBuf := $FF;
  lastFlip := 0;
  lastKey := $FF;
  { The boot loader leaves the disk catalog at $0700. A plain program
    file has none and plays Berlin only. }
  zoneBase := 0;
  pictBase := 0;
  if (Peek($0700) = $57) and (Peek($0701) = $4C) and (Peek($0702) = $4B) and (Peek($0718) = $5A) then
  begin
    zoneBase := Peek($0720) + Word(Peek($0721)) shl 8;
    if Peek($0704) = 4 then pictBase := Peek($0730) + Word(Peek($0731)) shl 8;
  end;
  Poke($0244, 1);          { RESET restarts the machine, the OS RAM is gone }
  asm {
    lda #0
    sta $D40E
    sei
    sta $D20E
    tay
ker_font1:
    lda FONT_PAGE,y
    sta $0700,y
    iny
    bne ker_font1
    lda #$FE
    sta $D301
ker_font2:
    lda $0700,y
    sta FONT_PAGE,y
    iny
    bne ker_font2
    lda #<HIGH_LOAD
    sta $E0
    lda #>HIGH_LOAD
    sta $E1
    lda #<PLAYERS
    sta $E2
    lda #>PLAYERS
    sta $E3
ker_pano:
    lda ($E0),y
    sta ($E2),y
    iny
    bne ker_pano
    inc $E1
    inc $E3
    lda $E1
    cmp #>HIGH_LOAD+27
    bne ker_pano
ker_tilt:
    lda HIGH_LOAD+6808,y
    sta TILT,y
    iny
    cpy #216
    bne ker_tilt
    ldy #111
ker_shape:
    lda HIGH_LOAD+7024,y
    sta SHAPES,y
    dey
    bpl ker_shape
    ldy #95
dli_copy:
    lda $9C80,y
    sta DLI_ADDR,y
    dey
    bpl dli_copy
    ldy #0
ker_page7:
    lda $9E80,y
    sta PAN_CODE,y
    iny
    bne ker_page7
    ldy #87
ker_more:
    lda $9F80,y
    sta PAN_MORE,y
    dey
    bpl ker_more
    jsr far_men
    lda #<ker_nmi
    sta $FFFA
    lda #>ker_nmi
    sta $FFFB
    lda #<ker_irq
    sta $FFFE
    lda #>ker_irq
    sta $FFFF
    lda #$40
    sta $D40E
    rts
    ; Soldiers moved by one, two and three pixels, two or three bytes wide
far_men
    txa
    pha
    ldx #15
men_next:
    txa
    asl
    tay
    lda men_lo,x
    sta $E2
    sta adr.ManShape,y
    lda men_hi,x
    sta $E3
    sta adr.ManShape+1,y
    txa
    and #3
    beq men_skip
    asl
    sta $E6               ; bits to move
    cmp #4                ; moved by one pixel he still fits in two bytes
    lda #2
    adc #0
    sta $A4
    txa
    and #14
    tay
    lda men_from,y        ; each second pixel of the way is another picture
    sta $E0
    lda men_from+1,y
    sta $E1
    jsr men_part
men_skip:
    dex
    bpl men_next
    pla
    tax
    rts
men_lo:
    .rept 4
      .byte <(adr.MEN_ART+20*#)
      .byte <([#/2]*[MEN_2-MEN_1]+MEN_1+[#&1]*80),<([#/2]*[MEN_2-MEN_1]+MEN_1+[#&1]*80+20),<([#/2]*[MEN_2-MEN_1]+MEN_1+[#&1]*80+50)
    .endr
men_hi:
    .rept 4
      .byte >(adr.MEN_ART+20*#)
      .byte >([#/2]*[MEN_2-MEN_1]+MEN_1+[#&1]*80),>([#/2]*[MEN_2-MEN_1]+MEN_1+[#&1]*80+20),>([#/2]*[MEN_2-MEN_1]+MEN_1+[#&1]*80+50)
    .endr
men_from:
    .word adr.MEN_ART,men_step_1,adr.MEN_ART+20,men_step_1+20
    .word adr.MEN_ART+40,men_step_3,adr.MEN_ART+60,men_step_3+20
    ert * > $9E80-40
men_step_1:
    ins '../assets_bin/men_steps.bin',0,40
    ert * > $9E80
    org $9FD0              ; behind the last start block
men_step_3:
    ins '../assets_bin/men_steps.bin',40,40
    ert * > $A000
    org $9AD0              ; behind the train
    ; Pictures 7, 6, 5 and 4 of a man thrown up are 3, 2, 1 and 0 upside down. They go to free
    ; bytes behind the DLI and behind the HUD.
far_turn
    txa
    pha
    ldx #0
    ldy #79
turn_each:
    lda adr.MEN_ART+TOSS_AT,y
    sta $E5
    sty $E4
    jsr turn_byte
    cpx #20
    bcs turn_hud
    sta $06E0,x
    bcc turn_next
turn_hud:
    sta $BBC0-20,x
turn_next:
    inx
    ldy $E4
    dey
    bpl turn_each
    pla
    tax
    rts
    ert * > $9B00
    org $9CE0              ; behind the start of the DLI page
turn_byte:                ; the pixels of $E5 in reverse
    lda #0
    ldy #4
turn_pixel:
    asl
    asl
    sta $E6
    lda $E5
    and #3
    ora $E6
    lsr $E5
    lsr $E5
    dey
    bne turn_pixel
    rts
    ert * > $9D00
    org $9BB8              ; behind far_list
men_part
    lda #SOL_H
    sta $A3
men_row:
    ldy #0
    lda ($E0),y
    sta $A0
    iny
    lda ($E0),y
    sta $A1
    lda #0
    sta $A2
    ldy $E6
men_bit:
    lsr $A0
    ror $A1
    ror $A2
    dey
    bne men_bit
men_put:
    lda $A0,y
    sta ($E2),y
    iny
    cpy $A4
    bne men_put
    clc
    tya
    adc $E2
    sta $E2
    bcc men_dst
    inc $E3
    clc
men_dst:
    lda $E0
    adc #2
    sta $E0
    bcc men_src
    inc $E1
men_src:
    dec $A3
    bne men_row
    rts
    ert * > $9C00
    org back_kernel

ker_nmi:
    bit $D40F
    bpl ker_vbi
    jmp ($0200)
ker_vbi:
    pha
    txa
    pha
    tya
    pha
    cld
    sta $D40F
    inc $14
    bne ker_clock
    inc $13
    bne ker_clock
    inc $12
ker_clock:
    ldy readyBuf
    bmi ker_shadow
    lda $14
    sec
    sbc lastFlip
    cmp #2
    bcc ker_shadow
    lda $14
    sta lastFlip
    lda ker_dl_lo,y
    sta $0230
    lda ker_dl_hi,y
    sta $0231
    lda panFine
    sta $D404
    jsr UPDATECROSSHAIRPMG
    lda palNew
    beq ker_no_palette
    lda adr.ZONE_INFO+40
    sta $02C4
    lda adr.ZONE_INFO+41
    sta $02C5
    lda adr.ZONE_INFO+42
    sta $02C6
    lda adr.ZONE_INFO+43
    sta DLI_ADDR+21
    lda adr.ZONE_INFO+44
    sta DLI_ADDR+16
    ldx #$1E             ; yellow crosshair, lost against the desert sun
    lda zoneNum
    cmp #2
    bne ker_cross
    ldx #$AE
ker_cross:
    stx $02C0
    lda #0
    sta palNew
    sta adr.topOldS      ; paint men at rest once more, in the new colour
    sta adr.topOldS+1
    sta adr.topOldS+2
ker_no_palette:
    lda #$FF
    sta readyBuf
ker_shadow:
    ldy shake             ; every other frame the picture begins two lines higher
    beq ker_still
    dey
    sty shake
    tya
    and #1
    asl
    asl
    asl
    asl
    asl
    eor #$70
    sta DL_ADDR+1
    sta DL1_ADDR+1
    sta DL2_ADDR+1
ker_still:
    jsr WSOUND.POKEYTICK
    lda $0230
    sta $D402
    lda $0231
    sta $D403
    lda $022F
    sta $D400
    lda $026F
    sta $D01B
    ldx #8
ker_colour:
    lda $02C0,x
    sta $D012,x
    dex
    bpl ker_colour
    lda $D300
    and #15
    sta $0278
    lda $D010
    sta $0284
    lda $D20F
    and #4
    beq ker_key
    lda #$FF
    bne ker_key_new
ker_key:
    lda $D209
    cmp lastKey
    beq ker_exit
    sta $02FC
ker_key_new:
    sta lastKey
ker_exit:
    pla
    tay
    pla
    tax
    pla
ker_irq:
    rti
ker_dl_lo:
    .byte <DL_ADDR,<DL1_ADDR,<DL2_ADDR,0,0
ker_dl_hi:
    .byte >DL_ADDR,>DL1_ADDR,>DL2_ADDR,>PAN_LIST,>PAN_LIST+4
done_kernel
  };
end;


{ =========================================================================
  Fast 6502 ASM 1bpp Rendering + Dirty-Rect Restore
  ========================================================================= }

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

{ zpDst := ROW_ADDR[bufOff + y] + xb }
procedure SetRow(y, xb: Byte);
begin
  asm {
    clc
    lda bufOff
    adc y
    sta $E2
    lda bufOff+1
    adc #0
    asl $E2
    rol
    adc #>adr.ROW_ADDR
    sta $E3
    ldy #<adr.ROW_ADDR
    clc
    lda ($E2),y
    adc xb
    pha
    iny
    lda ($E2),y
    adc #0
    sta $E3
    pla
    sta $E2
  };
end;

procedure AddDirty(xb, yb, wb, hb: Byte);
begin
  if (xb >= SCR_WB) or (yb >= SCR_H) or (wb = 0) or (hb = 0) then Exit;
  asm {
    ldy curBuf
    lda adr.dirtyCnt,y
    cmp #MAX_DIRTY
    bcc dirty_room
    lda #$FF
    sta adr.bufScrollX,y
    jmp dirty_done
dirty_room:
    adc dirtyOff
    pha
    lda adr.dirtyCnt,y
    clc
    adc #1
    sta adr.dirtyCnt,y
    pla
    tay
    lda xb
    sta adr.dirtyX,y
    lda yb
    sta adr.dirtyY,y
    sec
    lda #SCR_WB
    sbc xb
    cmp wb
    bcc dirty_width
    lda wb
dirty_width:
    sta adr.dirtyW,y
    sec
    lda #SCR_H
    sbc yb
    cmp hb
    bcc dirty_height
    lda hb
dirty_height:
    sta adr.dirtyH,y
    clc
    adc yb
    cmp #106
    bcc dirty_done
    ; The legs of the walker
    ldy curBuf
    lda xb
    sbc adr.bufWalk,y
    bcs dirty_right
    adc wb
    bcc dirty_cars
    lda #0
dirty_right:
    cmp #6
    bcs dirty_cars
    lda #0
    sta adr.legOk,y
dirty_cars:
    ; Train cars are five columns wide, the first one starts in column 1.
    lda trainAct
    beq dirty_done
    ldy dirtyOff
    dey
    lda xb
    sec
    beq dirty_edge
    sbc #1
dirty_edge:
dirty_car:
    iny
    sbc #5
    bcs dirty_car
    adc wb
    beq dirty_one
    bcc dirty_one
    lda #0
    sta adr.carOk+1,y
dirty_one:
    lda #0
    sta adr.carOk,y
dirty_done:
  };
end;

{ Seven and twelve rows, 240 bytes at a time. }
procedure SaveStreet;
begin
  asm {
    ldy #239
save_byte:
    lda STREET,y
    sta CLEAN_1,y
    lda STREET+40,y
    sta CLEAN_1+40,y
    lda STREET+240,y
    sta CLEAN_2,y
    lda STREET+480,y
    sta CLEAN_2+240,y
    dey
    cpy #$FF
    bne save_byte
  };
end;

{ Point every background row at the chosen part of the panorama. }
procedure SetView(ofs: Byte);
begin
  scrollX := ofs;
  asm {
    txa
    pha
    clc
    lda #<adr.BG_BERLIN_DATA
    adc ofs
    sta $E0
    lda #>adr.BG_BERLIN_DATA
    adc #0
    sta $E1
    ldx #0
view_row:
    lda $E0
    sta BG_LO,x
    lda $E1
    sta BG_HI,x
    lda #PANO_WB
    cpx #PANO_ROWS
    bcc view_step
    lda #40
view_step:
    clc
    adc $E0
    sta $E0
    bcc view_page
    inc $E1
view_page:
    inx
    cpx #PANO_LOW
    bne view_not_high
    clc
    lda #<PANO_HIGH
    adc ofs
    sta $E0
    lda #>PANO_HIGH
    adc #0
    sta $E1
view_not_high:
    cpx #PANO_ROWS
    beq view_street
    cpx #PANO_ROWS+STREET_ROWS
    bne view_next
    lda #<CLEAN_1
    ldy #>CLEAN_1
    bne view_set
view_street:
    lda #<STREET
    ldy #>STREET
view_set:
    sta $E0
    sty $E1
view_next:
    cpx #SCR_H
    bne view_row
    ; Right of the seam a row goes on with the start of the next one, which
    ; is one line too high and no one sees it. The last low row has no next.
    lda ofs
    cmp #49
    bcc view_whole
    lda BG_LO+PANO_LOW-2
    sta BG_LO+PANO_LOW-1
    lda BG_HI+PANO_LOW-2
    sta BG_HI+PANO_LOW-1
view_whole:
    pla
    tax
  };
end;

{ Bodies and wrecks are gone. }
procedure CleanStreet;
begin
  asm {
    ldy #239
view_clean:
    lda CLEAN_1,y
    sta STREET,y
    lda CLEAN_2,y
    sta STREET+240,y
    lda CLEAN_2+240,y
    sta STREET+480,y
    dey
    cpy #$FF
    bne view_clean
  };
end;

{ Copy clean background. Up to seven bytes a row go through an unrolled
  tail, wider rectangles only occur in full redraws. }
procedure RestoreRect(xb, yb, wb, hb: Byte);
var
  splitY: Byte;
begin
  SetRow(yb, xb);
  if curBuf = 1 then splitY := 51 else splitY := 102;
  asm {
    txa
    pha
    ldx wb
    dex
    stx rest_width+1
    cpx #7
    bcc rest_narrow
    lda #<rest_loop
    ldy #>rest_loop
    cpx #39
    beq rest_mode
    lda #<rest_slow
    ldy #>rest_slow
    bne rest_mode
rest_narrow:
    lda #<rest_7
    adc rest_entry,x
    ldy #>rest_7
    bcc rest_mode
    iny
rest_mode:
    sta rest_jump+1
    sty rest_jump+2
    ldx yb
    clc
    txa
    adc hb
    sta hb                ; the row below the rectangle
    sta rest_limit+1
    cpx splitY
    bcs rest_top
    cmp splitY
    bcc rest_top
    lda splitY
    sta rest_limit+1
rest_top:
    clc
rest_row:                 ; carry is clear here
    lda BG_LO,x
    adc xb
    sta $E0
    lda BG_HI,x
    adc #0
    sta $E1
rest_width:
    ldy #0
rest_jump:
    jmp rest_7
rest_7:
    .rept 7
      lda ($E0),y
      sta ($E2),y
      dey
    .endr
    jmp rest_next
rest_loop:                 ; whole rows of 40
    .rept 8
      lda ($E0),y
      sta ($E2),y
      dey
    .endr
    bpl rest_loop
    jmp rest_next
rest_slow:                 ; 8 to 39, only when the walker is moved by force
    lda ($E0),y
    sta ($E2),y
    dey
    bpl rest_slow
rest_next:
    inx
    lda $E2
    adc #40
    sta $E2
    bcc rest_limit
    inc $E3
    clc
rest_limit:
    cpx #0
    bcc rest_row
    cpx hb
    bcs rest_done
    ; The buffer goes on in another block.
    lda hb
    sta rest_limit+1
    ldy curBuf
    lda $E2
    adc rest_gap_lo,y
    sta $E2
    lda $E3
    adc rest_gap_hi,y
    sta $E3
    jmp rest_top
rest_entry:
    .byte 30,25,20,15,10,5,0
rest_gap_lo:
    .byte 16,8,$10
rest_gap_hi:
    .byte 0,0,8
rest_done:
    pla
    tax
  };
end;

procedure DrawBackground;
var
  i: Byte;
begin
  asm {
    ldy curBuf
    lda scrollX
    cmp adr.bufScrollX,y
    beq back_parts
    sta adr.bufScrollX,y
    lda #0
    sta adr.legOk,y
    sta RESTORERECT.XB
    sta RESTORERECT.YB
    lda #SCR_WB
    sta RESTORERECT.WB
    lda #SCR_H
    sta RESTORERECT.HB
    jsr RESTORERECT
    jsr forget_cars
    jmp back_done
forget_cars:
    ldy #65
    lda #0
forget_car:
    sta adr.carOk,y
    dey
    bpl forget_car
    rts
back_parts:
    lda adr.dirtyCnt,y
    beq back_done
    sta i
back_part:
    dec i
    clc
    lda dirtyOff
    adc i
    tay
    lda adr.dirtyX,y
    sta RESTORERECT.XB
    lda adr.dirtyY,y
    sta RESTORERECT.YB
    lda adr.dirtyW,y
    sta RESTORERECT.WB
    lda adr.dirtyH,y
    sta RESTORERECT.HB
    jsr RESTORERECT
    lda i
    bne back_part
back_done:
    ldy curBuf
    lda #0
    sta adr.dirtyCnt,y
  };
end;

procedure BlitMasked(xByte, topY, wb, h: Byte; dataPtr, maskPtr: PByte);
var
  rows, lastByte: Byte;

begin
  if (wb > 7) or (xByte >= SCR_WB) or (topY >= SCR_H) or (wb = 0) or (h = 0) then Exit;
  rows := SCR_H - topY;
  if rows > h then rows := h;
  lastByte := SCR_WB - xByte;
  if lastByte > wb then lastByte := wb;
  lastByte := lastByte - blitCut;
  AddDirty(xByte, topY, lastByte, rows);
  zpSrc := Word(dataPtr);
  zpMsk := Word(maskPtr);
  SetRow(topY, xByte);
  { Y advances through the packed sprite. Adjust only the destination
    base between rows. The longest sprite (Walker) needs a page carry.
    Enter the unrolled loop at the first visible byte, even when clipped. }
  asm {
    txa
    pha
    lda #40
    sec
    sbc wb
    sta $E6
    lda wb
    sec
    sbc lastByte
    sta $E7
    ldx lastByte
    lda blit_offsets-1,x
    sta blit_jump+1
    lda #102
    ldx curBuf
    dex
    bne blit_split
    lda #51
blit_split:
    sec
    sbc topY
    sta topY
    ldx rows
    ldy #0
blit_enter:
    clv
blit_jump:
    bvc blit_7
blit_7:
    lda ($E2),y
    and ($E4),y
    ora ($E0),y
    sta ($E2),y
    iny
blit_6:
    lda ($E2),y
    and ($E4),y
    ora ($E0),y
    sta ($E2),y
    iny
blit_5:
    lda ($E2),y
    and ($E4),y
    ora ($E0),y
    sta ($E2),y
    iny
blit_4:
    lda ($E2),y
    and ($E4),y
    ora ($E0),y
    sta ($E2),y
    iny
blit_3:
    lda ($E2),y
    and ($E4),y
    ora ($E0),y
    sta ($E2),y
    iny
blit_2:
    lda ($E2),y
    and ($E4),y
    ora ($E0),y
    sta ($E2),y
    iny
blit_1:
    lda ($E2),y
    and ($E4),y
    ora ($E0),y
    sta ($E2),y
    iny
    dex
    beq blit_done
    clc
    lda $E2
    adc $E6
    sta $E2
    bcc blit_stride_ok
    inc $E3
blit_stride_ok:
    dec topY
    bne blit_skip
    lda curBuf
    cmp #1
    bne blit_gap16
    lda #8
    bne blit_gap
blit_gap16:
    lda #16
blit_gap:
    clc
    adc $E2
    sta $E2
    bcc blit_gap_carry
    inc $E3
blit_gap_carry:
    lda curBuf
    lsr
    beq blit_skip
    ; Buffer 2 continues at $D800, above the I/O area.
    clc
    lda $E3
    adc #8
    sta $E3
blit_skip:
    lda $E7
    beq blit_check
    tya
    clc
    adc $E7
    tay
blit_check:
    ; Rebase all three pointers before a row could wrap Y.
    cpy #250
    bcs blit_rebase
    jmp blit_enter
blit_rebase:
    tya
    clc
    adc $E0
    sta $E0
    bcc blit_src_ok
    inc $E1
blit_src_ok:
    tya
    clc
    adc $E4
    sta $E4
    bcc blit_mask_ok
    inc $E5
blit_mask_ok:
    tya
    clc
    adc $E2
    sta $E2
    bcc blit_dst_ok
    inc $E3
blit_dst_ok:
    ldy #0
    jmp blit_enter
blit_offsets:
    .byte blit_1-blit_7,blit_2-blit_7,blit_3-blit_7,blit_4-blit_7,blit_5-blit_7,blit_6-blit_7,0
blit_done:
    pla
    tax
  };
end;

{ Compose walker rows from the clean background, mask and data in one
  pass. Nothing has to be erased first, so it is drawn before the others. }
procedure BlitWalker(xb, row, h, part: Byte);
var
  ofs: Word;
begin
  { Parts of 144 bytes: four cabs, then nine leg poses }
  ofs := part * 144;
  zpSrc := Word(@SPR_WALKER[0]) + ofs;
  SetRow(row, xb);
  asm {
    txa
    pha
    ldx row
walk_row:
    stx $E4
    clc
    lda BG_LO,x
    adc xb
    sta $F2
    lda BG_HI,x
    adc #0
    sta $F3
    ldy #0
    .rept 6
      lda ($E0),y
      tax
      lda ($F2),y
      and adr.WALKER_HOLE,x
      ora adr.WALKER_INK,x
      sta ($E2),y
      iny
    .endr
    dec h
    beq walk_done
    clc
    lda $E0
    adc #6
    sta $E0
    bcc walk_src_ok
    inc $E1
    clc
walk_src_ok:
    lda $E2
    adc #40
    sta $E2
    bcc walk_dst_ok
    inc $E3
walk_dst_ok:
    ldx $E4
    inx
    cpx #102
    beq walk_split
    jmp walk_row
walk_split:
    ; Buffers 0 and 2 change address blocks here, buffer 1 does not.
    ldy curBuf
    clc
    lda $E2
    adc walk_gap_lo,y
    sta $E2
    lda $E3
    adc walk_gap_hi,y
    sta $E3
    jmp walk_row
walk_gap_lo:
    .byte 16,0,$10
walk_gap_hi:
    .byte 0,0,8
walk_done:
    pla
    tax
  };
end;

procedure PlotPixel(x, y, col: Byte);
const
  PixelKeep: array[0..3] of Byte = ($3F, $CF, $F3, $FC);
  PixelInk: array[0..15] of Byte = (
    $00,$00,$00,$00, $40,$10,$04,$01, $80,$20,$08,$02, $C0,$30,$0C,$03
  );
begin
  if (x >= SCR_W) or (y >= SCR_H) then Exit;
  zpDst := ROW_ADDR[bufOff + y];
  asm {
    lda x
    lsr
    lsr
    sta $E6
    lda x
    and #3
    tay
    lda adr.PixelKeep,y
    sta $E7
    tya
    sta $E0
    lda col
    asl
    asl
    ora $E0
    tay
    lda adr.PixelInk,y
    ldy $E6
    sta $E0
    lda ($E2),y
    and $E7
    ora $E0
    sta ($E2),y
  };
end;

procedure AimGun;
begin
  { The cab is blitted on byte columns. Mount the gun on the drawn cab, not on
    wx, or the barrel slides in and out on every step. Lengths and signs are kept
    apart: $E3, $E4 across, $E5, $E6 down, halved until both are 20 or less.
    Eight points, each a sixteenth of the length further. }
  asm {
    txa
    pha
    lda wx
    and #$FC
    tay
    cmp gunPrevWX
    bne aim_new
    lda cx
    cmp gunPrevCX
    bne aim_new
    lda cy
    cmp gunPrevCY
    bne aim_new
    lda cabDrop
    cmp gunPrevDrop
    bne aim_new
    jmp aim_done
aim_new:
    sty gunPrevWX
    lda cx
    sta gunPrevCX
    lda cy
    sta gunPrevCY
    tya
    clc
    adc #9
    sta $E1               ; the mount
    lda cabDrop
    sta gunPrevDrop
    adc #99
    sta $E2
    lda cx
    ldx $E1
    jsr aim_length
    sta $E3
    sty $E4
    lda cy
    ldx $E2
    jsr aim_length
    sta $E5
    sty $E6
aim_halve:
    lda $E3
    cmp #21
    bcs aim_too_long
    lda $E5
    cmp #21
    bcc aim_short
aim_too_long:
    lsr $E3
    lsr $E5
    jmp aim_halve
aim_short:
    ldx #0
    stx $E7
    stx $E0
aim_point:
    clc
    lda $E7
    adc $E3
    sta $E7
    ldy $E4
    jsr aim_sixteenth
    adc $E1
    sta adr.gunX,x
    clc
    lda $E0
    adc $E5
    sta $E0
    ldy $E6
    jsr aim_sixteenth
    adc $E2
    sta adr.gunY,x
    inx
    cpx #8
    bne aim_point
    ; A line is about half as high as a pixel is wide, so the head tilts
    ; 9 degrees at a quarter of the run and 27 at nine tenths.
    lda adr.gunX+7
    ldx $E1
    jsr aim_length
    sta $E3
    lda adr.gunY+7
    ldx $E2
    jsr aim_length
    cpy #0
    bne aim_up
    asl
    asl
    ldy #3
    cmp $E3
    beq aim_level
    bcs aim_pose
aim_level:
    ldy #0
    beq aim_pose
aim_up:
    ldy #2
    cmp $E3
    beq aim_less
    bcs aim_pose
aim_less:
    asl
    asl
    dey
    cmp $E3
    beq aim_level
    bcc aim_level
aim_pose:
    sty headPose
    jmp aim_done
aim_length:               ; A = distance of A from X, Y = 1 if it is smaller
    stx $E7
    ldy #0
    sec
    sbc $E7
    bcs aim_positive
    iny
    eor #$FF
    adc #1
aim_positive:
    rts
aim_sixteenth:            ; rounded down on both sides; the caller adds with carry
    dey
    beq aim_negative
    lsr
    lsr
    lsr
    lsr
    clc
    rts
aim_negative:
    clc
    adc #15
    lsr
    lsr
    lsr
    lsr
    eor #$FF
    sec
    rts
aim_done:
    pla
    tax
  };
end;

procedure DrawWalkerGun;
const
  GunInk: array[0..3] of Byte = ($C0, $30, $0C, $03);
begin
  AimGun;
  { All points are inside the playfield, and y*2 fits in a byte. }
  zpMsk := Word(@ROW_ADDR[bufOff]);
  asm {
    ; Mad-Pascal uses X as its expression-stack pointer.
    txa
    pha
    ldx #0
gun_plot_loop:
    lda adr.gunY,x
    asl
    tay
    lda ($E4),y
    sta $E2
    iny
    lda ($E4),y
    sta $E3
    lda adr.gunX,x
    lsr
    lsr
    clc
    adc $E2
    sta $E2
    bcc gun_plot_address_ok
    inc $E3
gun_plot_address_ok:
    lda adr.gunX,x
    and #3
    tay
    lda adr.GunInk,y
    ldy #0
    ora ($E2),y
    sta ($E2),y
    inx
    cpx #8
    bne gun_plot_loop
    pla
    tax
  };
  if (gunX[7] shr 2) < (wx shr 2) then
    AddDirty((wx shr 2) - 1, GY - 40, 1, 22);
end;

{ Colour for a man or an aircraft at x, y: the next free player. }
procedure Tint(x, y: Byte);
begin
  asm {
    ldy topCnt
    cpy #3
    bcs tint_none
    lda y
    cmp #78
    bcs tint_none
    adc #32
    sta adr.topY,y
    lda x
    adc #48
    sta adr.topX,y
    lda topShape
    sta adr.topS,y
    inc topCnt
tint_none:
    lda #0
    sta topShape
  };
end;

procedure DrawSniperWindow(sx, sy, flash: Byte);
begin
  { The third column holds the muzzle flash. The mask is black for two columns. }
  topShape := SHP_SNIPER;
  Tint(sx, sy - 5);
  if flash = 0 then blitCut := 1;
  BlitMasked(sx shr 2, sy - 6, 3, 11, @SPR_SNIPER, @SPR_SNIPER[33]);
  blitCut := 0;
end;

{ Double-size caption, 12 cells of the OS ROM font. Bytes are the low
  halves of glyph addresses in page $E1 (A..Z), 0 skips a cell. All rows
  used are above the ANTIC split, so they are 40 bytes apart. }
procedure DrawCaption(ofs, y: Byte);
const
  Wide: array[0..15] of Byte = (
    $00,$03,$0C,$0F,$30,$33,$3C,$3F,$C0,$C3,$CC,$CF,$F0,$F3,$FC,$FF);
  Caption: array[0..35] of Byte = (   { STAGE CLEAR, GAME OVER, PRESS RETURN }
    $98,$A0,$08,$38,$28,$00,$18,$60,$28,$08,$90,$00,
    $00,$38,$08,$68,$28,$00,$78,$B0,$28,$90,$00,$00,
    $80,$90,$28,$98,$98,$00,$90,$28,$A0,$A8,$90,$70);
begin
  SetRow(y, 8);
  asm {
    txa
    pha
    lda #$E1
    sta $E1
    lda #12
    sta $E6
cap_next:
    ldx ofs
    lda adr.Caption,x
    beq cap_skip
    sta $E0
    lda $E2
    sta $E4
    lda $E3
    sta $E5
    lda #0
    sta $E7
cap_row:
    lda $E7
    lsr
    tay
    lda ($E0),y
    pha
    lsr
    lsr
    lsr
    lsr
    tax
    lda adr.Wide,x
    ldy #0
    sta ($E4),y
    pla
    and #15
    tax
    lda adr.Wide,x
    iny
    sta ($E4),y
    clc
    lda $E4
    adc #40
    sta $E4
    bcc cap_same_page
    inc $E5
cap_same_page:
    inc $E7
    lda $E7
    cmp #16
    bne cap_row
cap_skip:
    inc ofs
    inc $E2
    inc $E2
    dec $E6
    bne cap_next
    pla
    tax
  };
end;

const
  MuzzleFlash: array[0..19] of Byte = (
    $03,$C0, $3F,$FC, $FA,$AF, $3F,$FC, $03,$C0,
    $F0,$0F, $00,$00, $00,$00, $00,$00, $F0,$0F);

{ The picture at bossPtr; its mask lies gap bytes further on. }
procedure BlitPtr(xByte, topY, wb, h: Byte; gap: Word);
begin
  BlitMasked(xByte, topY, wb, h, Pointer(bossPtr), Pointer(bossPtr + gap));
end;

{ The same for what drives in from the left: column col - 25, the part before the edge is cut off }
procedure BlitIn(col, topY, wb, h: Byte; gap: Word);
begin
  if col < 25 then
  begin
    blitCut := 25 - col;
    col := 25;
  end;
  if blitCut < wb then
  begin
    Inc(bossPtr, blitCut);
    BlitPtr(col - 25, topY, wb, h, gap);
  end;
  blitCut := 0;
end;

{ Shape n of the table below, its mask follows it; x in pixels.
  Number SP_ANY takes the address from bossPtr. }
procedure Sprite(n, x, y: Byte);
var
  w, h, xb, first, cols, passes: Byte;
begin
  asm {
    ldy n
    lda sprite_lo,y
    sta $E0
    lda sprite_hi,y
    sta $E1
    bne sprite_known
    lda bossPtr
    sta $E0
    lda bossPtr+1
    sta $E1
sprite_known:
    lda sprite_h,y
    sta h
    lda sprite_w,y
    sta w
    tay
    lda sprite_step-2,y   ; the widest ones stay on whole bytes, they would cost too much
    and x
    sta x
    lda #0
    ldy w
sprite_size:
    clc
    adc h
    dey
    bne sprite_size
    sta $E6
    ; Second frame while the chosen bit of the clock is set
    lda frameCnt
    and flap
    beq sprite_first      ; Y is 0 here as well
    lda topShape
    beq sprite_plain
    cmp #SHP_HELI
    bcs sprite_plain
    adc #12
    sta topShape
sprite_plain:
    ldy #2
sprite_next:
    clc
    lda $E0
    adc $E6
    sta $E0
    bcc sprite_page
    inc $E1
sprite_page:
    dey
    bne sprite_next
sprite_first:
    sty flap
    clc
    lda $E0
    adc $E6
    sta $E4
    lda $E1
    adc #0
    sta $E5
    jmp sprite_ready
sprite_lo:
    .byte 0,0,<adr.SPR_TOWER_D,<adr.SPR_MINE_D,<adr.SPR_CRATE_D
    .byte 0,<adr.SPR_PARA_0_D,<adr.SPR_HELI_0_D,<adr.SPR_PLANE_0_D,<adr.SPR_PLANE_0_D
    .byte <adr.SPR_BOMBER_0_D,<adr.SPR_TRUCK_D,<adr.SPR_TANK_D,<adr.MuzzleFlash,0
sprite_hi:
    .byte 0,0,>adr.SPR_TOWER_D,>adr.SPR_MINE_D,>adr.SPR_CRATE_D
    .byte 0,>adr.SPR_PARA_0_D,>adr.SPR_HELI_0_D,>adr.SPR_PLANE_0_D,>adr.SPR_PLANE_0_D
    .byte >adr.SPR_BOMBER_0_D,>adr.SPR_TRUCK_D,>adr.SPR_TANK_D,>adr.MuzzleFlash,0
sprite_w:
    .byte SOL_WB,CAR_WB,TOWER_WB,MINE_WB,CRATE_WB
    .byte SOL_WB,PARA_WB,HELI_WB,4,PLANE_WB
    .byte BOMBER_WB,TRUCK_WB,TANK_WB,2,2
sprite_h:
    .byte SOL_H,CAR_H,TOWER_H,MINE_H,CRATE_H
    .byte SOL_H,PARA_H,HELI_H,7,PLANE_H
    .byte BOMBER_H,TRUCK_H,TANK_H,5,8
sprite_step:               ; by width: 2 man, 4 tank, 5 plane, 6 truck, 7 bomber
    .byte $FC,$FC,$FF,$FC,$FE,$FC
sprite_ready:
  };
  if topShape <> 0 then Tint(x, y);
  xb := x shr 2;
  passes := (x and 3) shl 1;
  if passes = 0 then BlitMasked(xb, y, w, h, Pointer(zpSrc), Pointer(zpMsk))
  else if xb < SCR_WB then
  begin
    { A machine between two bytes of the screen: every row is moved to the
      right in a short buffer and laid over the background from there. }
    AddDirty(xb, y, w + 1, h);
    asm {
    txa
    pha
    sec
    lda #SCR_WB
    sbc xb
    ldy w
    iny
    sty cols
    cmp cols
    bcs btw_whole
    sta cols
btw_whole:
    sec
    lda #8
    sbc w
    sta first
    asl
    sta btw_shape+1
    sta btw_mask+1
    ; Entry of the first row in the table of rows
    clc
    lda bufOff
    adc y
    sta $E6
    lda bufOff+1
    adc #0
    asl $E6
    rol
    adc #>adr.ROW_ADDR
    sta $E7
btw_row:
    ldx first
    ldy #0
btw_copy:
    lda ($E0),y
    sta LANE_SHAPE,x
    lda ($E4),y
    sta LANE_MASK,x
    inx
    iny
    cpy w
    bne btw_copy
    lda #0
    sta LANE_SHAPE+8
    lda #$FF
    sta LANE_MASK+8
    ldy passes
btw_bit:
    clc
    clv
btw_shape:
    bvc btw_s
btw_s:
    .rept 9
      ror LANE_SHAPE+#
    .endr
    sec
btw_mask:
    bvc btw_m
btw_m:
    .rept 9
      ror LANE_MASK+#
    .endr
    dey
    bne btw_bit
    ldy #<adr.ROW_ADDR
    clc
    lda ($E6),y
    adc xb
    sta $E2
    iny
    lda ($E6),y
    adc #0
    sta $E3
    ldy #0
    ldx first
btw_lay:
    lda ($E2),y
    and LANE_MASK,x
    ora LANE_SHAPE,x
    sta ($E2),y
    iny
    inx
    cpy cols
    bne btw_lay
    clc
    lda $E0
    adc w
    sta $E0
    bcc btw_src
    inc $E1
    clc
btw_src:
    lda $E4
    adc w
    sta $E4
    bcc btw_msk
    inc $E5
    clc
btw_msk:
    lda $E6
    adc #2
    sta $E6
    bcc btw_table
    inc $E7
btw_table:
    dec h
    beq btw_done
    jmp btw_row
btw_done:
    pla
    tax
    };
  end;
end;

{ A man, his feet on the line above base: pose n (MAN_*) at x in pixels, or MAN_RUN with the legs
  that follow the way he has made. Men have the colours 2 and 3 only, so the high bit of a pixel
  tells whether he covers it and no mask is stored. }
procedure Pose(n, x, base: Byte);
var
  cols: Byte absolute $A3;
  bits: Byte absolute $A4;
  col: Byte absolute $A5;
  w: Byte absolute $A6;
  h: Byte absolute $A7;
  y: Byte absolute $A8;
begin
  asm {
    lda #2
    sta w
    ldy n
    bpl pose_known
    lda x
    and #2
    beq pose_two
    inc w
pose_two:
    lda x
    and #15
    asl
    tay
    lda adr.ManShape,y
    sta $E0
    lda adr.ManShape+1,y
    sta $E1
    lda x
    and #$FC
    sta x
    lda #SOL_H
    bne pose_high
pose_known:
    cpy #MAN_PRONE        ; the only wide one
    bne pose_thin
    inc w
    lda x                 ; and there is no room to move him
    and #$FC
    sta x
pose_thin:
    lda DRAWENTITIES.pic_lo,y
    sta $E0
    lda DRAWENTITIES.pic_hi,y
    sta $E1
    lda DRAWENTITIES.pic_h,y
pose_high:
    sta h
    sec
    lda base
    sbc h
    sta y
    lda x
    and #3
    asl
    sta bits
    cmp #1
    lda w
    adc #0
    sta cols
    lda x
    lsr
    lsr
    sta col
  };
  if topShape <> 0 then Tint(x, y);
  AddDirty(col, y, cols, h);
  if col + cols > SCR_WB then cols := SCR_WB - col;
  SetRow(y, col);
  asm {
    dec w
    dec cols
man_row:
    lda $E0
    sta $E4
    lda $E1
    sta $E5
    lda bits
    beq man_lay
    lda #0
    sta LANE_SHAPE+2
    ldy w
man_take:
    lda ($E0),y
    sta LANE_SHAPE,y
    dey
    bpl man_take
    ldy bits
man_move:
    lsr LANE_SHAPE
    ror LANE_SHAPE+1
    ror LANE_SHAPE+2
    dey
    bne man_move
    sty $E5
    lda #LANE_SHAPE
    sta $E4
man_lay:
    ldy cols
man_byte:
    lda ($E4),y
    beq man_none
    and #$AA
    sta $E6
    lsr
    ora $E6
    eor #$FF
    and ($E2),y
    ora ($E4),y
    sta ($E2),y
man_none:
    dey
    bpl man_byte
    sec
    lda $E0
    adc w
    sta $E0
    bcc man_source
    inc $E1
man_source:
    inc y
    lda y
    cmp #103              ; below the row 102 all buffers go on without a gap
    bcs man_next
    sta SETROW.Y
    lda col
    sta SETROW.XB
    jsr SETROW
    jmp man_count
man_next:
    clc
    lda $E2
    adc #40
    sta $E2
    bcc man_count
    inc $E3
man_count:
    dec h
    bne man_row
  };
end;

procedure DrawEntities;
const
  { Lines above the street after a blast, a quarter of it after a shot }
  TossUp: array[0..14] of Byte = (4, 12, 19, 25, 29, 32, 33, 32, 29, 25, 19, 11, 0, 4, 2);
var
  i, j, wf, sxb, r: Byte;
begin
  { Walker first: its box is composed from the background. Restore only
    the columns it left since this buffer was drawn last. }
  sxb := wx shr 2;
  r := bufWalk[curBuf];
  if r < sxb then RestoreRect(r, 81, sxb - r, 48)
  else if (r > sxb) and (r < SCR_WB) then RestoreRect(sxb + 6, 81, r - sxb, 48);
  bufWalk[curBuf] := sxb;
  cabDrop := 0;
  drawPose := 0;
  drawDrop := 0;
  if (gameState = ST_OVER) and (overTimer < WRECK_TICK) then
  begin
    drawDrop := 24;
    RestoreRect(sxb, 81, 6, 24);
  end
  else
  begin
    if walkMoved <> 0 then
    begin
      { Lower the cab one line during weight transfer. }
      wf := walkerFrame and 7;
      cabDrop := Byte((wf and 2) shr 1);
      drawPose := wf + 1;
      if cabDrop <> 0 then RestoreRect(sxb, 81, 6, 1);
    end;
    drawDrop := cabDrop;
    AimGun;
    BlitWalker(sxb, 81 + cabDrop, 24 - cabDrop, headPose);
  end;
  if (r <> sxb) or (legOk[curBuf] <> drawPose + 1) then
  begin
    BlitWalker(sxb, 105, 24, 4 + drawPose);
    legOk[curBuf] := drawPose + 1;
    carOk[dirtyOff + 4] := 0;     { the engine stands in front of them }
  end;

  { Fire burns on the last wreck and smoke rises from it, and from the walker when his shield is low:
    a window of 24 lines over a pattern of 16 which moves up and has no end. }
  r := smokeX;
  sxb := 95;
  if (shield < 30) and (gameState = ST_PLAY) then
  begin
    r := wx + 6;
    sxb := 57;
  end
  else if (holes <> 0) and (trainAct <> 0) and (bossCol > 16) then
  begin
    r := (bossCol - 16 + bossPar[0]) shl 2;
    sxb := bossRow - 18;
  end;
  if r <> 0 then
  begin
    wf := 24;
    if sxb = 95 then
    begin
      { Three pictures there and back. Its colour 3 ends above the street. }
      i := frameCnt and 6;
      if i = 6 then i := 2;
      bossPtr := Word(@SPR_FIRE) + i shl 4;
      Sprite(SP_FIRE, r and $FC, 112);
      wf := 17;
    end;
    i := (frameCnt shr 1) and 15;
    repeat
      j := 16 - i;
      if j > wf then j := wf;
      bossPtr := Word(@SPR_SMOKE) + i shl 1;
      BlitPtr(r shr 2, sxb, 2, j, 32);
      sxb := sxb + j;
      wf := wf - j;
      i := 0;
    until wf = 0;
  end;

  topCnt := 0;
  asm {
    lda #0
    sta adr.topY
    sta adr.topY+1
    sta adr.topY+2
  };
  { Window snipers (drawn on ruins background before foreground entities) }
  for i := 0 to MAX_SNIPER - 1 do
    if snAct[i] <> 0 then
    begin
      { The rifle blinks before a shot. }
      r := snFlash[i];
      if (snCd[i] < 14) and ((snCd[i] and 2) <> 0) then r := 1;
      DrawSniperWindow(snX[i], snY[i], r);
    end;

  { Supply crate }
  if crateAct <> 0 then
    Sprite(SP_CRATE, crateX, crateY - CRATE_H);

  { Men shot out of the sky or thrown up }
  asm {
    lda #MAX_FALL-1
    sta i
fall_draw:
    ldy i
    lda adr.fallY,y
    beq fall_skip
    lda adr.fallM,y
    bne fall_skip
    lda adr.fallX,y
    sta POSE.X
    lda adr.fallV,y
    cmp #TOSSED-48
    bcc fall_limp
    and #15               ; one of eight pictures of a somersault, forward or back
    tay
    lsr
    sta $E6
    lda adr.TossUp,y
    sta $E7
    ldy i
    lda adr.fallV,y
    and #16
    beq toss_turned
    lda #8
    sbc $E6               ; carry is set
    and #7
    sta $E6
toss_turned:
    lda adr.fallV,y
    and #32
    beq toss_high
    lsr $E7
    lsr $E7
toss_high:
    sec
    lda #GY+1
    sbc $E7
    sta POSE.BASE
    lda $E6
    adc #MAN_TOSS-1       ; carry is set
    bne fall_pose
fall_limp:                ; in the air he is first thrown back, then hangs limp
    ldy #SHP_FALL0
    cmp #14
    bcc fall_early
    ldy #SHP_FALL3
    lda #6
    bne fall_shape
fall_early:
    cmp #8
    bcc fall_shape
    lda #0
fall_shape:
    sty topShape
    lsr
    clc
    adc #MAN_FALL
    pha
    ldy i
    lda adr.fallY,y
    adc #SOL_H
    sta POSE.BASE
    pla
fall_pose:
    sta POSE.N
    jsr POSE
fall_skip:
    dec i
    bpl fall_draw
  };

  { Paratroopers }
  for i := 0 to MAX_PARA - 1 do
    if paraAct[i] <> 0 then
    begin
      topShape := SHP_PARA0;
      flap := 8;
      Sprite(SP_PARA, paraX[i], paraY[i]);
    end;

  { All machines, from the plane down to the mines, by the tables of HitMachines }
  asm {
    lda #9
    sta i
draw_machine:
    ldy i
    lda HITMACHINES.mach_act,y
    jsr HITMACHINES.mach_peek
    beq draw_next
    ldy i
    lda HITMACHINES.mach_x,y
    jsr HITMACHINES.mach_peek
    sta SPRITE.X
    ldy i
    lda draw_sprite,y
    cpy #9
    bne draw_known
    ldy zoneNum
    cpy #3
    bne draw_plane
    jsr drone_light
    lda #SHP_DRONE
    sta topShape
    lda #SP_DRONE
    bne draw_air
draw_plane:
    ldy #9
draw_known:
    cpy #7
    bcc draw_ground
    pha
    lda draw_shape-7,y
    sta topShape
    pla
    cpy #7
    bne draw_air
    ldy #4               ; the rotor
    sty flap
draw_air:
    sta SPRITE.N
    ldy i
    lda HITMACHINES.mach_y,y
    jsr HITMACHINES.mach_peek
    jmp draw_it
draw_ground:
    sta SPRITE.N
    cmp #SP_TRUCK        ; and the tanks
    bcc draw_still
    jsr draw_wheels
draw_still:
    lda draw_top,y
draw_it:
    sta SPRITE.Y
    jsr SPRITE
draw_next:
    dec i
    bpl draw_machine
    jmp draw_done
draw_sprite:
    .byte SP_MINE,SP_MINE,SP_MINE,SP_TANK,SP_TANK,SP_TRUCK,SP_TOWER,SP_HELI,SP_BOMBER,SP_PLANE
draw_top:
    .byte GY-MINE_H+1,GY-MINE_H+1,GY-MINE_H+1,GY-TANK_H+1,GY-TANK_H+1,GY-TRUCK_H+1,GY-TOWER_H+1
draw_shape:
    .byte SHP_HELI,SHP_BOMBER,SHP_PLANE
    icl '../src/generated/men.asm'
draw_wheels:
    ; The wheels show the second picture on every other two pixels of the way. Both machines
    ; share the picture in memory: it is changed only when the wanted one differs.
    lda SPRITE.X
    cpy #5
    bne wheels_phase
    ldy zoneNum           ; the hovercraft of the last zone runs its engine all the time
    cpy #3
    bne wheels_phase
    lda frameCnt
    lsr
wheels_phase:
    and #2
wheels_now:
    cmp #0
    beq draw_turned
    sta wheels_now+1
    ldy #17
wheels_truck:
    lda adr.SPR_TRUCK_D+54,y
    eor adr.WHEEL_TURN,y
    sta adr.SPR_TRUCK_D+54,y
    dey
    bpl wheels_truck
    ldy #11
wheels_tank:
    lda adr.SPR_TANK_D+36,y
    eor adr.WHEEL_TURN+18,y
    sta adr.SPR_TANK_D+36,y
    dey
    bpl wheels_tank
draw_turned:
    ; A tank which has just fired: its upper half with the gun pulled back, also shared.
    ldy i
    cpy #5
    beq draw_ready
    lda adr.tankCd-3,y
    and #$80
flash_now:
    cmp #0
    beq draw_ready
    sta flash_now+1
    ldy #23
flash_tank:
    lda adr.SPR_TANK_D,y
    eor adr.ZONE_INFO+71,y
    sta adr.SPR_TANK_D,y
    lda adr.SPR_TANK_M,y
    eor adr.ZONE_INFO+95,y
    sta adr.SPR_TANK_M,y
    dey
    bpl flash_tank
    ldy i
draw_ready:
    rts
drone_light:
    lda planeDrop         ; it glows from the short stop on
    cmp #14
    lda #0
    bcs drone_now
    lda #1
drone_now:
    cmp #0
    beq drone_dark
    sta drone_now+1
    ldy #15
drone_glow:
    lda adr.SPR_PLANE_0_D+12,y
    eor adr.SPR_PLANE_0_D+56,y
    sta adr.SPR_PLANE_0_D+12,y
    dey
    bpl drone_glow
drone_dark:
    rts
beam_ink:
    .byte $08,$08,0,0,$3C,$2C,$3C,$38
draw_done:
    lda planeAct          ; the beam: a broken line first, then a bright one
    beq beam_done
    lda zoneNum
    cmp #3
    bne beam_done
    ldy droneLeft
    dey
    bne beam_done         ; Y = 0: broken
    lda planeDrop
    beq beam_burns
    cmp #14
    bcs beam_done
    bcc beam_draw
beam_burns:
    ldy beamT
    beq beam_done
    cpy #5
    bcs beam_done
    ldy #4
beam_draw:
    sty r
    clc
    lda planeX
    adc #6
    lsr
    lsr
    sta ADDDIRTY.XB
    sta SETROW.XB
    lda planeY
    adc #7
    sta j
    sta ADDDIRTY.YB
    sec
    sbc #GY+1
    eor #$FF
    adc #1                ; carry is clear
    sta ADDDIRTY.HB
    lda #1
    sta ADDDIRTY.WB
    jsr ADDDIRTY
beam_row:
    lda j
    sta SETROW.Y
    jsr SETROW
    lda j
    and #3
    ora r
    tay
    lda beam_ink,y
    beq beam_gap
    sta $E6
    ldy #0
    lda ($E2),y
    and #$C3
    ora $E6
    sta ($E2),y
beam_gap:
    inc j
    lda j
    cmp #GY+1
    bne beam_row
beam_done:
  };

  { Infantry }
  asm {
    lda #0
    sta i
sol_draw:
    ldy i
    lda adr.solAct,y
    bne sol_here
    jmp sol_next
sol_here:
    lda adr.solX,y
    sta r
    lda adr.solCd,y
    bpl sol_up
    ldy #MAN_KNEEL        ; down, flat on the street, up on one knee
    cmp #128+5
    bcc sol_pose
    ldy #MAN_PRONE
    cmp #128+42
    bcc sol_pose
    ldy #MAN_DIVE
    bne sol_pose
sol_up:
    cpy #0
    bne sol_man
    ldy specOn
    beq sol_man
    cmp #25
    bcs sol_run
    ldy #MAN_SPECIAL
    lda zoneNum
    beq sol_pose
    iny
    bne sol_pose
sol_man:
    cmp #PANIC
    bne sol_brave
    lda r
    and #2
    lsr
    adc #MAN_PANIC
    tay
    bne sol_pose
sol_brave:
    lda r
    and #3
    bne sol_run
    clc
    lda r
    adc #24
    cmp wx
    bcc sol_run
    ldy i                 ; in front of the walker they stand or kneel by turns
    lda adr.solCd,y
    cmp #52
    tya
    and #1
    bcc sol_aim
    adc #MAN_STAND_FIRE-1
sol_aim:
    tay
    bpl sol_pose
sol_run:
    ldy #MAN_RUN
sol_pose:
    sty POSE.N
    lda r
    sta POSE.X
    lda #GY+1
    sta POSE.BASE
    jsr POSE
sol_next:
    inc i
    lda i
    cmp #MAX_SOL
    beq sol_all
    jmp sol_draw
sol_all:
  };

  if torchT <> 0 then
  begin
    if torchT < 8 then Pose(MAN_FALL + 3 - torchT shr 1, torchX, GY + 1)
    else
    begin
      Pose(MAN_PANIC + (torchT shr 1) and 1, torchX, GY + 1);
      bossPtr := Word(@SPR_FIRE) + (frameCnt and 2) shl 4;
      Sprite(SP_FIRE, torchX and $FC, 112);
    end;
  end;

  { Armored Train Boss (5 cars) }
  if (trainAct <> 0) and (zoneNum <> 0) then
  begin
    { Two halves, cut at the left edge while the boss drives in. }
    r := bossPar[0];
    for i := 0 to 1 do
    begin
      bossPtr := BOSS + i * r * bossPar[1];
      BlitIn(bossCol + 9 + i * r, bossRow, r, bossPar[1], 2 * r * bossPar[1]);
    end;
    asm {
    lda zoneNum           ; the engines of the ship
    cmp #3
    bne jet_done
    sec
    lda bossCol
    sbc #17
    bcc jet_done
    asl
    asl
    ldy curBuf            ; one after the other: all three at once cost four pictures a second
    adc jet_x,y
    sta POSE.X
    lda bossRow
    adc #36
    sta POSE.BASE
    lda frameCnt
    lsr
    and #1
    clc
    adc #MAN_JET
    sta POSE.N
    jsr POSE
    jmp jet_done
jet_x:
    .byte 13,23,33        ; one column was taken off too much above
jet_done:
    };
  end
  else if trainAct <> 0 then
  begin
    if trainIn <> 0 then Dec(trainIn);
    for i := 0 to MAX_CAR - 1 do
      if (carHp[i] > 0) and (carOk[dirtyOff + i] = 0) then
      begin
        begin
          { Guns, wagon, guns, wagon, engine }
          bossPtr := BOSS;
          if i = 4 then bossPtr := BOSS + 480
          else if odd(i) then bossPtr := BOSS + 240;
          if trainIn <> 0 then
            { Cut at the left edge while it drives in }
            BlitIn(carSx[i] shr 2 + 25 - trainIn, GY - CAR_H + 1, CAR_WB, CAR_H, CAR_WB * CAR_H)
          else
          begin
            Sprite(SP_CAR, carSx[i], GY - CAR_H + 1);
            { The train stands still: draw it over itself, do not restore the
              background below. A lost car asks for whole pictures. }
            if dirtyCnt[curBuf] <> 0 then Dec(dirtyCnt[curBuf]);
            carOk[dirtyOff + i] := 1;
          end;
        end;
      end;
  end;
  if (trainAct <> 0) and (muzzleT <> 0) then
  begin
    Dec(muzzleT);
    Sprite(SP_FLASH, muzzleX - 2, muzzleY - 2);
  end;

  { Gun over everything the walker passes }
  if (gameState <> ST_OVER) or (overTimer >= WRECK_TICK) then
  begin
    DrawWalkerGun;
    if gunY[7] > 103 then legOk[curBuf] := 0;
  end;
  if fireCool >= 3 then
  begin
    r := gunX[7];
    Sprite(SP_FLASH, r - 4, gunY[7] - 2);
  end;

  { Climber & rope + attached bomb }
  if climberAct <> 0 then
  begin
    if climberPhase = 1 then
    begin
      AddDirty((wx + 12) shr 2, GY - 34, 1, 26);
      j := GY - 34;
      r := climberY + 4;
      while j < r do
      begin
        PlotPixel(wx + 12, j, 3);
        Inc(j, 2);
      end;
    end;
    j := MAN_CLIMB + (frameCnt and 4) shr 2;
    if climberPhase = 0 then j := MAN_LEFT + (climberX and 4) shr 2;
    Pose(j, climberX, climberY + SOL_H);
  end;

  if bombTimer > 0 then
  begin
    AddDirty((wx + 11) shr 2, GY - 34, 2, 2);
    r := 2;
    if (frameCnt and 8) = 0 then r := 3;
    for i := 0 to 3 do PlotPixel(wx + 11 + i and 1, GY - 34 + i shr 1, r);
  end;

  { Falling bomber bombs }
  for i := 0 to MAX_BOMB - 1 do
    if bombAct[i] <> 0 then
    begin
      sxb := bombX[i];
      r := bombY[i];
      AddDirty(sxb shr 2, r, 1, 3);
      for j := 3 downto 1 do
      begin
        PlotPixel(sxb, r, j);
        Inc(r);
      end;
    end;

  { Animated sprite explosions }
  for i := 0 to MAX_EXP - 1 do
    if expAct[i] <> 0 then
    begin
      { Six phases of 36 bytes. Colour 3 is green on the street, so blasts
        there use the grey set. }
      r := Byte(5 - Byte((expTimer[i] - 1) shr 1)) * 36;
      if expY[i] < STREET_Y - EXP_H then bossPtr := Word(@SPR_EXPA_D) else bossPtr := Word(@SPR_EXP_D);
      BlitMasked(expX[i] shr 2, expY[i], EXP_WB, EXP_H, Pointer(bossPtr + r), @SPR_EXP_M[r]);
    end;

  { The ship fires glowing orbs, the missiles are switched off for them }
  asm {
    lda #1
    sta shotMask
    lda zoneNum
    cmp #3
    bne orb_done
    lda trainAct
    beq orb_done
    dec shotMask
    lda #MAX_ES-1
    sta i
orb_each:
    ldy i
    lda adr.eshAct,y
    beq orb_next
    sec
    lda adr.eshX,y
    sbc #3
    bcs orb_x
    lda #0
orb_x:
    sta POSE.X
    clc
    lda adr.eshY,y
    adc #2
    cmp #SCR_H
    bcs orb_next
    cmp #6
    bcc orb_next
    sta POSE.BASE
    lda frameCnt
    lsr
    and #1
    clc
    adc #MAN_ORB
    sta POSE.N
    jsr POSE
orb_next:
    dec i
    bpl orb_each
orb_done:
  };

  { Projectiles: two pixels, three lines of them where one has struck }
  for i := 0 to MAX_SH - 1 do
    if pshAct[i] <> 0 then
    begin
      sxb := pshX[i];
      r := pshY[i];
      wf := 1;
      if pshLife[i] = 0 then
      begin
        Dec(r);
        wf := 3;
      end;
      AddDirty(sxb shr 2, r, 2, wf);
      for wf := wf downto 1 do
      begin
        PlotPixel(sxb, r, 3);
        PlotPixel(sxb + 1, r, 3);
        Inc(r);
      end;
    end;

  { Restart clears both buffers, so the caption needs no dirty rectangle. }
  if (gameState <> ST_PLAY) and (overTimer < WRECK_TICK) then
  begin
    if gameState = ST_CLEAR then DrawCaption(0, 3) else DrawCaption(12, 3);
    DrawCaption(24, 22);
  end;
end;

{ =========================================================================
  3x5 Pixel HUD Renderer (16-bit Word font indexing!)
  ========================================================================= }

{ The panel is written in cells of four pixels, 40 in a line. HudChar puts one
  character at hudPos, over whatever was there, and goes on to the next cell. }
procedure HudChar(ch: Char);
begin
  asm {
    txa
    pha
    lda ch
    sec
    sbc #32
    sta $E0
    asl
    asl
    clc
    adc $E0
    sta $E0
    lda #0
    rol
    sta $E1
    clc
    lda $E0
    adc #<adr.HUD_FONT_DATA
    sta $E0
    lda $E1
    adc #>adr.HUD_FONT_DATA
    sta $E1
    ldy #4
hud_line:
    lda ($E0),y
    tax
    lda hud_ink,x
    ldx hud_row,y
    sty $E6
    pha
    txa
    tay
    pla
    sta (hudPos),y
    ldy $E6
    dey
    bpl hud_line
    inc hudPos
    bne hud_same
    inc hudPos+1
hud_same:
    pla
    tax
    jmp hud_out
hud_ink:                  ; three pixels of ink on the colour of the panel
    .byte $55,$5D,$75,$7D,$D5,$DD,$F5,$FD
hud_row:
    .byte 0,40,80,120,160
hud_out:
  };
end;

procedure HudDigit(n: Byte);
begin
  HudChar(Chr(48 + n));
end;

procedure HudClear(n: Byte);
begin
  while n > 0 do
  begin
    HudChar(' ');
    Dec(n);
  end;
end;

const
  T_MOVE = 0; T_CLEAR = 1; T_OVER = 2; T_BOMB = 3; T_BOSS = 4; T_HOT = 5;
  T_LEG = 6; T_WAVE = 7; T_LIVES = 8; T_HEAT = 9; T_SHIELD = 10; T_SCORE = 11;
  T_LOAD = 12; T_FIRE = 13; T_PAUSE = 14; T_LEVEL = 15;      { these two replace each other; the pictures bring their own texts }

{ Text number n at its place. hudPos stays behind it. }
procedure HudText(n: Byte);
begin
  asm {
    lda #<hud_texts
    sta $E4
    lda #>hud_texts
    sta $E5
    ldy #0
hud_find:
    lda n
    beq hud_found
    jsr hud_next
    jsr hud_next
hud_skip:
    jsr hud_next
    bne hud_skip
    dec n
    jmp hud_find
hud_found:
    jsr hud_print
    jmp hud_end
hud_print:
    jsr hud_next
    sta hudPos
    jsr hud_next
    sta hudPos+1
hud_write:
    jsr hud_next
    bne hud_put
    rts
hud_put:
    sta HUDCHAR.CH
    jsr HUDCHAR
    jmp hud_write
hud_next:                 ; the next byte of the table
    ldy #0
    lda ($E4),y
    inc $E4
    bne hud_nexted
    inc $E5
hud_nexted:
    cmp #0
    rts
hud_texts:
    .word HUD_ADDR+17*40+1
    .byte $5A,$2F,$58,$20,$4D,$4F,$56,$45,$20,$46,$49,$52,$45,0    ; Z/X MOVE FIRE
    .word HUD_ADDR+17*40+1
    .byte $5A,$4F,$4E,$45,$20,$43,$4C,$45,$41,$52,$2D,$52,$45,$54,$55,$52,$4E,0    ; ZONE CLEAR-RETURN
    .word HUD_ADDR+17*40+1
    .byte $47,$41,$4D,$45,$20,$4F,$56,$45,$52,$20,$42,$45,$53,$54,$20,0    ; GAME OVER BEST 
    .word HUD_ADDR+17*40+1
    .byte $53,$48,$41,$4B,$45,$20,$5A,$2F,$58,$2D,$42,$4F,$4D,$42,$21,0    ; SHAKE Z/X-BOMB!
    .word HUD_ADDR+17*40+1
    .byte 0    ; 
    .word HUD_ADDR+17*40+1
    .byte $4F,$56,$45,$52,$48,$45,$41,$54,$45,$44,0    ; OVERHEATED
    .word HUD_ADDR+3*40+9
    .byte $2F,$32,0    ; /2
    .word HUD_ADDR+3*40+14
    .byte $57,$20,$2F,$34,0    ; W /4
    .word HUD_ADDR+3*40+25
    .byte $4C,$49,$56,$45,$53,0    ; LIVES
    .word HUD_ADDR+10*40+1
    .byte $48,$45,$41,$54,0    ; HEAT
    .word HUD_ADDR+10*40+17
    .byte $53,$48,$44,0    ; SHD
    .word HUD_ADDR+17*40+24
    .byte $53,$43,$4F,$52,$45,0    ; SCORE
    .word HUD_ADDR+17*40+16
    .byte $4C,$4F,$41,$44,$49,$4E,$47,0    ; LOADING
    .word HUD_ADDR+17*40+15
    .byte $50,$52,$45,$53,$53,$20,$46,$49,$52,$45,0    ; PRESS FIRE
    .word HUD_ADDR+17*40+1
    .byte $50,$41,$55,$53,$45,0    ; PAUSE
    .word HUD_ADDR+10*40+33
    .byte $48,$41,$52,$44,$20,$20,0    ; HARD
    .word HUD_ADDR+10*40+33
    .byte $4E,$4F,$52,$4D,$41,$4C,0    ; NORMAL
    .word HUD_ADDR+10*40+33
    .byte $45,$41,$53,$59,$20,$20,0    ; EASY
hud_end:
  };
end;

procedure HudScore6(val: Word);
const
  POW10: array[0..3] of Word = (10000, 1000, 100, 10);
var
  k, d: Byte;
  stepVal: Word;
begin
  HudDigit(0);
  for k := 0 to 3 do
  begin
    d := 0;
    stepVal := POW10[k];
    while val >= stepVal do
    begin
      val := val - stepVal;
      Inc(d);
    end;
    HudDigit(d);
  end;
  HudDigit(val);
end;

{ A bar of width cells, four pixels each, three lines high. }
procedure HudBar(cell, width, val, ink: Byte);
begin
  zpDst := HUD_ADDR + 11 * SCR_WB + cell;
  asm {
    lda width             ; lit pixels: 4 * width * val / 100
    asl
    asl
    sta $E7
    lda #0
    sta $E6
    ldy val
    beq bar_cell
bar_count:
    clc
    adc $E7
    cmp #100
    bcc bar_less
    sbc #100
    inc $E6
bar_less:
    dey
    bne bar_count
bar_cell:
    lda $E6
    cmp #4
    bcs bar_full
    tay
    lda bar_part,y
    ldy #0
    sty $E6
    beq bar_ink
bar_part:
    .byte 0,$C0,$F0,$FC
bar_full:
    sbc #4
    sta $E6
    lda #$FF
bar_ink:
    and ink
    ldy #0
    sta ($E2),y
    ldy #40
    sta ($E2),y
    ldy #80
    sta ($E2),y
    inc $E2               ; the bars stay inside a page
    dec width
    bne bar_cell
  };
end;

procedure DrawHud;
var
  i: Byte;
  messageId: Byte;
begin
  if hudLeg <> zoneLeg then
  begin
    hudPos := HUD_ADDR + 121;
    for i := 45 to 50 do HudChar(Chr(ZONE_INFO[i]));
    HudChar(' ');
    HudDigit(zoneLeg + 1);
    hudLeg := zoneLeg;
  end;
  if hudWave <> waveNum then
  begin
    hudPos := HUD_ADDR + 135;
    HudDigit(waveNum);
    hudWave := waveNum;
  end;
  if hudLives <> lives then
  begin
    hudPos := HUD_ADDR + 151;
    if trainer <> 0 then HudChar('T') else HudDigit(lives);
    hudLives := lives;
  end;

  if (hudHeat <> heat) or (hudOverheat <> overheated) then
  begin
    if overheated <> 0 then i := $FF else i := $AA;
    HudBar(6, 9, heat, i);
    hudHeat := heat;
    hudOverheat := overheated;
  end;
  if hudShield <> shield then
  begin
    HudBar(21, 11, shield, $FF);
    hudShield := shield;
  end;

  if gameState = ST_CLEAR then messageId := 1
  else if gameState = ST_OVER then messageId := 2
  else if (bombTimer > 0) or (climberAct <> 0) then messageId := 3
  else if trainAct <> 0 then messageId := 4
  else if overheated <> 0 then messageId := 5
  else messageId := 0;

  if hudMessage <> messageId then
  begin
    hudPos := HUD_ADDR + 681;
    HudClear(23);
    HudText(messageId);
    if messageId = T_OVER then HudScore6(best);
    if messageId = T_BOSS then
    begin
      for i := 57 to 70 do HudChar(Chr(ZONE_INFO[i]));
      hudBoss := 255;
    end;
    hudMessage := messageId;
  end;
  if (messageId = 4) and (hudBoss <> bossHp) then
  begin
    hudPos := HUD_ADDR + 696;
    hudBoss := bossHp;
    messageId := bossHp;
    i := 0;
    while messageId > 9 do
    begin
      Dec(messageId, 10);
      Inc(i);
    end;
    HudDigit(i);
    HudDigit(messageId);
  end;
  if hudScore <> score then
  begin
    hudPos := HUD_ADDR + 710;
    HudScore6(score);
    hudScore := score;
  end;
  hudDirty := 0;
end;

{ Hard, normal, easy and hard again }
procedure NextLevel;
begin
  asm {
    ldy level
    iny
    cpy #3
    bcc level_set
    ldy #0
level_set:
    sty level
    lda level_units,y
    sta unitMax
    bne level_done
level_units:
    .byte MAX_ENEMIES,4,3
level_done:
  };
  HudText(T_LEVEL + level);
end;

procedure InitHud;
var
  i: Byte;
begin
  FillChar(Pointer(HUD_ADDR), 40, $AA);
  FillChar(Pointer(HUD_ADDR + 40), 880, $55);
  FillChar(Pointer(HUD_ADDR + 920), 40, $00);
  for i := T_LEG to T_SCORE do HudText(i);
  HudText(T_LEVEL + level);
  hudLeg := 255;
  hudWave := 255;
  hudLives := 255;
  hudHeat := 255;
  hudShield := 255;
  hudOverheat := 255;
  hudMessage := 255;
  hudScore := score xor $FFFF;
  DrawHud;
end;

{ =========================================================================
  Zones from the disk
  ========================================================================= }

{ One page of 256 bytes, number zoneSec: the 128 byte sectors 2n and 2n + 1 of
  a disk in enhanced density. command $52 reads both to SECTOR, $57 writes and
  verifies the first one from best on, of which only four bytes matter. Only
  this call sees the OS ROM. The result is the SIO status, below 128 is good. }
function DiskSector(command: Byte): Byte;
begin
  asm {
    txa
    pha
    lda #$FF
    sta $D301
    cli
    ldx #11
disk_dcb:
    lda disk_table,x
    sta $0300,x
    dex
    bpl disk_dcb
    lda command
    sta $0302
    cmp #$57
    bne disk_call
    lda #$80
    sta $0303
    lda #<best
    sta $0304
    lda #>best
    sta $0305
disk_call:
    lda zoneSec
    asl @
    sta $030A
    lda zoneSec+1
    rol @
    sta $030B
disk_half:
    jsr $E459
    lda $0303
    bmi disk_end
    lda command          ; $57 is odd: one sector is enough
    ora $030A
    lsr @
    bcs disk_end
    inc $030A
    lda #$40
    sta $0303
    lda #<(SECTOR+128)   ; the same page
    sta $0304
    bne disk_half
disk_end:
    sei
    lda #0
    sta $D20E
    lda #$FE
    sta $D301
    lda $0303
    sta Result
    pla
    tax
    jmp disk_exit
disk_table:
    .byte $31,1,$52,$40,<SECTOR,>SECTOR,7,0,128,0,0,0
disk_exit:
  };
end;

{ Read consecutive sectors; the data may go to the RAM below the ROM. A failed
  read is repeated, so the disk can be put back at any time. }
procedure LoadBlock(dst, len: Word);
begin
  repeat
    repeat until DiskSector($52) < 128;
    Inc(zoneSec);
    zpDst := dst;
    asm {
      ldy #0
load_copy:
      lda SECTOR,y
      sta ($E2),y
      iny
      lda len+1
      bne load_whole
      cpy len
      beq load_done
load_whole:
      cpy #0
      bne load_copy
      dec len+1
      jmp load_next
load_done:
      lda #0
      sta len
load_next:
    };
    Inc(dst, 256);
  until len = 0;
end;

{ Before the screen freezes for the disk: all is quiet and buffer 2, which
  disappears under the ROM, is replaced by buffer 0 with the same still scene. }
procedure BeforeDisk;
begin
  asm {
load_flip:
    lda readyBuf
    bpl load_flip
  };
  PokeyInit;
  if curBuf = 0 then sdlstl := DL_ADDR;
  Pause;
end;

procedure AfterDisk;
begin
  if curBuf = 0 then sdlstl := DL2_ADDR;
  Pause;
  PokeyInit;
end;

procedure RecordBest;
begin
  if score <= best then Exit;
  best := score;
  bestCheck := best xor $FFFF;
  bestNew := 1;
end;

{ One attempt: a write protected disk must not stop the game. }
procedure SaveBest;
begin
  if (bestNew = 0) or (pictBase = 0) then Exit;
  bestNew := 0;
  BeforeDisk;
  zoneSec := pictBase + 138;
  DiskSector($57);
  AfterDisk;
end;

{ LoadZone and ShowPicture are needed only next to the disk, so they wait there, behind the
  zones, and run in buffer 1. Whoever called them draws the whole scene again.
  tools/append_panorama.py takes this part out of the program file. }
procedure Overlay;
begin
  BeforeDisk;
  sdlstl := DL_ADDR;
  Pause;
  zoneSec := zoneBase + 4 * ZONE_SECTORS;
  LoadBlock(BUF1_P1, 768);
end;

procedure LoadZone(n: Byte);
begin
  Overlay;
  asm {
    jsr far_zone
    jmp done_zone
back_zone = *
    org BUF1_P1
far_zone
  };
  hudPos := HUD_ADDR + 681;
  HudClear(23);
  HudText(T_LOAD);
  BeforeDisk;
  zoneNum := n;
  zoneSec := zoneBase;
  while n > 0 do
  begin
    Inc(zoneSec, ZONE_SECTORS);
    Dec(n);
  end;
  LoadBlock(Word(@ZONE_INFO), 127);
  holes := 0;            { and a new boss }
  LoadBlock(Word(@SPR_EXPA_D), 432);     { blasts and their masks, then the set for the street }
  asm {
    ldy #215
zone_blast:
    lda adr.SPR_EXPA_D,y
    lsr
    and #$55
    eor #$FF
    and adr.SPR_EXPA_D,y
    sta adr.SPR_EXP_D,y
    dey
    cpy #$FF
    bne zone_blast
  };
  LoadBlock(Word(@BG_BERLIN_DATA), PANO_LOW * PANO_WB);
  LoadBlock(PANO_HIGH, (PANO_ROWS - PANO_LOW) * PANO_WB + STREET_ROWS * 40);
  LoadBlock(BOSS, 768);
  LoadBlock(Word(@SPR_TANK_D), 710);     { vehicles and aircraft of the zone }
  asm {
    ldy #47              ; the rest of the same page: their blue players
load_blue:
    lda SECTOR+198,y
    sta SHAPES+SHP_HELI,y
    dey
    bpl load_blue
    iny                  ; the new tank is not firing
    sty DRAWENTITIES.flash_now+1
    sty DRAWENTITIES.drone_now+1
  };
  SaveStreet;
  AfterDisk;
  lastKey := $FF;
  CH := KEY_NONE;
  hudMessage := $FF;     { replace LOADING }
  palNew := 1;
  asm {
    rts
over_next = *
    org back_zone
done_zone
  };
end;

{ =========================================================================
  Gameplay Logic
  ========================================================================= }

{ Leaves the number of the blast in Y, MAX_EXP when there was no room. }
procedure SpawnExplosion(ex, ey: Byte);
begin
  asm {
    ldy #0
exp_look:
    lda adr.expAct,y
    beq exp_free
    iny
    cpy #MAX_EXP
    bne exp_look
    beq exp_made
exp_free:
    lda #1
    sta adr.expAct,y
    lda #12
    sta adr.expTimer,y
    sec
    lda ex
    sbc #4
    bcs exp_x
    lda #0
    sec
exp_x:
    sta adr.expX,y
    lda ey
    sbc #6
    bcs exp_y
    lda #0
exp_y:
    sta adr.expY,y
exp_made:
  };
end;

{ Paint into the street itself, where it costs nothing afterwards. Pixels
  of colour 0 are transparent. All three buffers take the new part over. }
procedure Decal(x, y, w, h: Byte; art: Word);
var
  oldBuf, i: Byte;
begin
  x := x shr 2;
  if x > SCR_WB - w then x := SCR_WB - w;
  zpSrc := art;
  zpDst := STREET + Word(y - PANO_ROWS) * 40 + x;
  oldBuf := curBuf;
  for i := 0 to 2 do
  begin
    curBuf := i;
    dirtyOff := curBuf * MAX_DIRTY;
    AddDirty(x, y, w, h);
  end;
  curBuf := oldBuf;
  dirtyOff := oldBuf * MAX_DIRTY;
  asm {
decal_row:
    ldy #0
decal_byte:
    lda ($E0),y
    beq decal_none
    ; Mask: both bits of every pixel that is not 0.
    asl
    and #$AA
    sta $E6
    lda ($E0),y
    lsr
    and #$55
    ora $E6
    ora ($E0),y
    eor #$FF
    and ($E2),y
    ora ($E0),y
    sta ($E2),y
decal_none:
    iny
    cpy w
    bne decal_byte
    tya
    clc
    adc $E0
    sta $E0
    bcc decal_src
    inc $E1
    clc
decal_src:
    lda $E2
    adc #40
    sta $E2
    bcc decal_dst
    inc $E3
decal_dst:
    dec h
    bne decal_row
  };
end;

{ x is the middle }
procedure Burnt(x, half: Byte; art: Word);
begin
  if x > half then x := x - half else x := 0;
  smokeX := x + 4;
  Decal(x, 119, half shr 1, 11, art);
end;

procedure Wreck(x: Byte);
begin
  Burnt(x, 12, Word(@WRECK_ART));
end;

procedure Body(x, n: Byte);
begin
  Decal(x, 125, 3, 6, Word(@BODY_ART) + n * 18);
end;

{ A shot has struck the street, a man or a machine at x: half of the others nearby throw
  themselves down. They lie while solCd is 128 or more. }
procedure Duck(x: Byte);
begin
  asm {
    ldy #MAX_SOL-1        ; number 0 may be the special man, he keeps his nerve
duck_man:
    lda adr.solAct,y
    beq duck_next
    lda adr.solCd,y
    bmi duck_next
    lda $D20A
    bpl duck_next
    sec
    lda x
    sbc adr.solX,y
    clc
    adc #24
    cmp #56
    bcs duck_next
    lda #128+45
    sta adr.solCd,y
duck_next:
    dey
    bne duck_man
  };
end;

{ Something falls: x, y is its corner. Without room it is on the ground at once. }
procedure Landed(x, machine: Byte);
begin
  if machine <> 0 then
  begin
    SpawnExplosion(x + 4, GY - 6);
    Wreck(x + 4);
    PokeyPlay(SFX_BLAST + 10 shl 4);
  end
  else
  begin
    splashX := x + 4;
    splashY := GY - 8;
    splashT := 6;
    bodyNo := (bodyNo + 1) and 3;
    Body(x, bodyNo and 1);
    PokeyPlay(SFX_SOLDIER + 6 shl 4);
  end;
end;

procedure Drop(x, y, machine: Byte);
begin
  asm {
    sec
    lda x
    sbc #4
    bcs drop_x
    lda #0
drop_x:
    sta x
    ldy #0
drop_look:
    lda adr.fallY,y
    beq drop_free
    iny
    cpy #MAX_FALL
    bne drop_look
    lda x                 ; no room
    sta LANDED.X
    lda machine
    sta LANDED.MACHINE
    jsr LANDED
    jmp drop_done
drop_free:
    lda x
    sta adr.fallX,y
    lda #8                ; on the street he breaks down where he stands, eight ticks long
    sta adr.fallV,y
    lda machine
    sta adr.fallM,y
    bne drop_high
    lda y
    cmp #GY-16
    bcc drop_high
    ; Three of four are thrown up, near a blast all of them, further and away from it
    lda blastX
    beq drop_shot
    lda x
    cmp blastX
    lda #TOSSED-32
    bcc drop_thrown
    lda #TOSSED-48
    bne drop_thrown
drop_shot:
    lda bodyNo            ; 0: he breaks down
    beq drop_thrown
    lda #TOSSED
drop_thrown:
    sta adr.fallV,y
    lda #GY-9
    bne drop_y
drop_high:
    sec
    lda y
    sbc #6
drop_y:
    sta adr.fallY,y
drop_done:
  };
end;

procedure TickFalls;
var
  i: Byte;
begin
  { A man in flames runs away from the walker until he breaks down }
  if torchT <> 0 then
  begin
    Dec(torchT);
    if (torchT > 7) and (torchX <> 0) then Dec(torchX);
    if torchT = 0 then Landed(torchX, 0);
  end;
  asm {
    ldy #MAX_FALL-1
fall_each:
    sty i
    lda adr.fallY,y
    beq fall_next
    clc
    lda adr.fallV,y
    adc #1
    sta adr.fallV,y
    cmp #TOSSED-48
    bcc fall_down
    and #15               ; thrown up from the street: 15 steps, then he lies there
    cmp #15
    beq fall_lands
    lda adr.fallV,y
    and #32               ; a blast throws twice as far
    cmp #1
    lda #2
    bcc fall_far
    lda #1
fall_far:
    sta $E6
    sec
    lda adr.fallV,y
    and #16
    beq fall_right
    lda adr.fallX,y
    sbc $E6
    bcs fall_x
    lda #0
    beq fall_x
fall_right:
    clc
    lda adr.fallX,y
    adc $E6
    cmp #SCR_W-7
    bcc fall_x
    lda #SCR_W-8
fall_x:
    sta adr.fallX,y
fall_next:
    ldy i
    dey
    bpl fall_each
    bmi fall_done
fall_down:
    cmp #9
    bcc fall_smokes
    lsr
    sec
    sbc #3
    clc
    adc adr.fallY,y
    sta adr.fallY,y
fall_smokes:
    lda adr.fallM,y
    beq fall_ground
    lda adr.fallV,y
    and #3
    bne fall_ground
    clc
    lda adr.fallX,y
    adc #4
    sta SPAWNEXPLOSION.EX
    lda adr.fallY,y
    adc #5
    sta SPAWNEXPLOSION.EY
    jsr SPAWNEXPLOSION
    ldy i
fall_ground:
    lda adr.fallV,y
    cmp #8
    bcc fall_next
    lda adr.fallY,y
    cmp #GY-11
    bcc fall_next
fall_lands:
    lda #0
    sta adr.fallY,y
    lda adr.fallX,y
    sta LANDED.X
    lda adr.fallM,y
    sta LANDED.MACHINE
    jsr LANDED
    jmp fall_next
fall_done:
  };
end;

{ Position of the middle. GY means trampled. }
procedure SoldierDown(x, y: Byte);
begin
  if y > GY - 16 then Duck(x);
  splashX := x;
  splashY := y;
  splashT := 6;
  if y = GY then
  begin
    if x > 7 then x := x - 6 else x := 0;
    Body(x, 2);
  end
  else
    Drop(x, y, 0);
  Inc(score, 100);
  hudDirty := 1;
  PokeyPlay(SFX_SOLDIER + 6 shl 4);
end;

{ A machine is gone: points (in 25s), blast and noise. }
procedure Destroyed(ex, ey, pts: Byte);
var
  i: Byte;
begin
  Inc(score, Word(pts) * 25);
  if ey > GY - 16 then
  begin
    { Men close to it are thrown about, others lie down }
    blastX := ex - 4;
    for i := 0 to MAX_SOL - 1 do
      if (solAct[i] <> 0) and (Byte(solX[i] + 22 - ex) < 37) then
      begin
        solAct[i] := 0;
        SoldierDown(solX[i] + 4, GY - 8);
      end;
    blastX := 0;
    Duck(ex);
  end;
  if pts > 9 then shake := 10;
  { Sometimes one of the crew gets out }
  if (ey > GY - 16) and (pts > 1) and (torchT = 0) and (Peek($D20A) > 100) then
  begin
    torchX := ex - 4;
    torchT := 46;
  end;
  hudDirty := 1;
  asm {
    lda ex
    sta SPAWNEXPLOSION.EX
    lda ey
    sta SPAWNEXPLOSION.EY
    jsr SPAWNEXPLOSION
    cpy #MAX_EXP
    bcs big_none
    lda ey                ; a vehicle on the street blows up twice more, see TickExplosions
    cmp #GY-15
    bcc big_none
    lda pts               ; a truck counts 8
    cmp #8
    bcc big_none
    lda #2
    sta adr.expAct,y
big_none:
  };
  PokeyPlay(SFX_BLAST + 10 shl 4);
end;

procedure Supplies;
begin
  crateAct := 0;
  Inc(score, 100);
  shield := shield + 40;
  if shield > 100 then shield := 100;
  heat := 0;
  overheated := 0;
  hudDirty := 1;
  PokeyPlay(SFX_CHARGE + 8 shl 4);
end;

procedure SpawnTrain;
begin
  asm {
    lda #1
    sta trainAct
    jsr DRAWBACKGROUND.forget_cars
    ldy #0
    sty muzzleT
    sty bossDir
    sty bossTick
    lda #35
    sta $E6
    lda #4
    sta $E7
train_car:
    lda zoneNum
    beq train_guns
    lda #0
    beq train_hp
train_guns:
    lda adr.TRAIN_HP_INIT,y
train_hp:
    sta adr.carHp,y
    clc
    lda $E6
    sta adr.carCd,y
    adc #14
    sta $E6
    lda $E7
    sta adr.carSx,y
    adc #20
    sta $E7
    iny
    cpy #MAX_CAR
    bne train_car
    lda #43
    sta bossHp
    lda #18
    sta bossCol
    lda #108              ; only for the blasts at the end of the train
    ldy #25
    sty trainIn
    ; One big machine instead of the train; it enters from the left.
    ldy zoneNum
    beq train_row
    ldy #5
train_par:
    lda adr.ZONE_INFO+51,y
    sta adr.bossPar,y
    dey
    bpl train_par
    lda #0
    sta trainIn
    lda adr.bossPar+2
    sta adr.carHp
    sta bossHp
    lda #40
    sta adr.carCd
    lda #4
    sta bossCol
    sec
    lda #129
    sbc adr.bossPar+1
    ldy zoneNum
    cpy #3
    bne train_row
    lda #20
train_row:
    sta bossRow
  };
  hudDirty := 1;
  PokeyPlay(SFX_TRAIN + 5 shl 4);
end;

procedure LimitActiveEnemies; forward;
procedure ShowPicture(n: Byte); forward;

{ War 2420 sends drones, one after the other. }
procedure NextDrone;
begin
  planeAct := 0;
  if (zoneNum <> 3) or (droneLeft = 0) then Exit;
  Dec(droneLeft);
  planeAct := 1;
  planeX := 0;
  planeHp := 2;
  planeDrop := 84;
  droneBack := 0;
  beamT := 5;
end;

procedure SpawnWave(leg, num: Byte);
const
  { Bits: crate, truck, plane, climber, bomber, second tank, helicopter, tower. Hard, normal, easy }
  WaveUnits: array[0..23] of Byte = (
    0, 3, 76, 82, 12, 19, 200, 62,
    0, 3, 72, 19, 5, 18, 193, 15,
    0, 1, 65, 3, 5, 17, 129, 11);
var
  i, solCnt, units: Byte;
begin
  i := (leg shl 2) + num - 1;
  units := WaveUnits[level shl 3 + i];
  if (zoneNum >= 2) and (i = 1) and (level = 0) then units := units or 128;
  solCnt := 2 + num + leg + zoneNum;
  if solCnt > unitMax then solCnt := unitMax;
  asm {
    lda #0                ; the special man: all of zone 1, zone 0 from the second wave on
    ldy zoneNum
    beq wave_first
    dey
    beq wave_special
    bne wave_plain
wave_first:
    ldy num
    dey
    beq wave_plain
wave_special:
    lda #1
wave_plain:
    sta specOn
    ldy level             ; time to take their places before anybody shoots
    lda wave_hold,y
    sta $E7
    clc
    ldy #0                ; men 13 pixels apart, each shoots 10 steps after the one before
    lda #8
    sta $E6
    lda #25
    adc $E7
wave_man:
    sta adr.solCd,y
    lda $E6
    sta adr.solX,y
    adc #13               ; carry is clear
    sta $E6
    lda #1
    sta adr.solAct,y
    lda adr.solCd,y
    adc #10
    iny
    cpy solCnt
    bcc wave_man
    ; A sniper in a window, two of them in the last two waves of the hard level
    ldy i
    lda adr.ZONE_INFO+8,y
    sta adr.snX
    lda adr.ZONE_INFO+16,y
    sta adr.snY
    lda #74               ; carry is set
    adc $E7
    sta adr.snCd
    lda #1
    sta adr.snAct
    lsr
    sta adr.snFlash
    sta adr.snFlash+1
    lda level
    bne wave_snipers
    cpy #6
    bcc wave_snipers
    lda adr.ZONE_INFO+24,y
    sta adr.snX+1
    lda adr.ZONE_INFO+32,y
    sta adr.snY+1
    lda #110
    sta adr.snCd+1
    lda #1
    sta adr.snAct+1
wave_snipers:
  };

  { Start values of whatever this wave brings: a group for every bit of units }
  asm {
    lda #8
    sta solCnt
    ldy #0
wave_unit:
    lsr units
    ror i
wave_set:
    lda wave_tab,y
    iny
    cmp #0
    beq wave_next
    sta $E0
    lda wave_tab,y
    iny
    bit i
    bpl wave_set
    sty $E1
    ldy $E0               ; page 4 up to $04AF, or page 0 with $80 added
    cpy #$B0
    bcs wave_low
    sta $0400,y
    bcc wave_back
wave_low:
    sta $FF80,y           ; goes round to page 0
wave_back:
    ldy $E1
    bne wave_set
wave_next:
    dec solCnt
    bne wave_unit
    beq wave_ready
wave_hold:
    .byte 0,60,70
wave_tab:
    .byte crateAct+$80,1,<crateX,104,crateY+$80,16,0
    ; The vanguard stays ahead of the convoy.
    .byte truckAct+$80,1,truckX+$80,0,<adr.solX,52,<(adr.solX+1),64,<truckHp,3,<truckParked,0,<truckCargo,3,truckCd+$80,25,0
    .byte planeAct+$80,1,planeX+$80,0,<planeY,24,<planeHp,3,<planeDrop,24,0
    .byte climberAct+$80,1,<climberPhase,0,climberX+$80,150,climberY+$80,GY-10,climberDir+$80,0,<climberShakes,0,<climberLastShake,0,0
    .byte bomberAct+$80,1,bomberX+$80,0,<bomberY,34,<bomberHp,4,<bomberCd,28,0
    .byte <(adr.tankAct+1),1,<(adr.tankX+1),72,<(adr.tankHp+1),4,<(adr.tankCd+1),85,0
    .byte heliAct+$80,1,heliX+$80,10,<heliY,28,<heliHp,3,<heliCd,45,0
    .byte towerAct+$80,1,<towerX,20,<towerHp,6,<towerCd,55,0
wave_ready:
  };
  if (truckAct <> 0) and (zoneNum = 2) and (num = 4) then
  begin
    { This one is full of explosives, see UpdateTruck. }
    truckParked := 2;
    truckCd := 40;
  end;
  if (planeAct <> 0) and (zoneNum = 3) then
  begin
    droneLeft := 3;
    NextDrone;
  end;
  asm {
    lda leg               ; a tank and a mine, but not in the very first wave
    ora zoneNum
    bne wave_tank
    lda num
    cmp #2
    bcc wave_end
wave_tank:
    lda #1
    sta adr.tankAct
    sta adr.mineAct
    lda #8
    ldy truckAct
    beq wave_road
    lda #28
wave_road:
    sta adr.tankX
    lda #4
    sta adr.tankHp
    clc
    lda #55
    adc $E7
    sta adr.tankCd
    lda num               ; 84 + 6 * num
    asl
    adc num
    asl
    adc #84
    sta adr.mineX
wave_end:
    lda heliCd            ; carry is clear
    adc $E7
    sta heliCd
    lda towerCd
    adc $E7
    sta towerCd
  };

  LimitActiveEnemies;
  hudDirty := 1;
end;

{ One more hole in the picture of the boss, or the last one filled again with what was there. The
  old bytes wait in lines of the players above and below the picture. }
procedure BossHole(heal: Byte);
begin
  if heal <> 0 then Dec(holes);
  asm {
    txa
    pha
    lda holes
    asl
    tay
    lda adr.ZONE_INFO+119,y
    sta $E0
    lda adr.ZONE_INFO+120,y
    sta $E1
    ldy #$F8              ; $9DF8, $9E00, $9EF8, $9F00
    lda holes
    lsr
    bcc hole_low
    ldy #0
hole_low:
    adc #$9D
    sty $E4
    sta $E5
    ldx #0
hole_row:
    lda #0
hole_byte:
    sta $E7
    tay
    lda ($E0),y
    pha
    txa
    tay
    lda heal
    beq hole_make
    pla
    lda ($E4),y
    jmp hole_put
hole_make:
    pla
    sta ($E4),y
    and hole_left,x
hole_put:
    ldy $E7
    sta ($E0),y
    inx
    tya
    eor #1
    bne hole_byte
    clc
    lda $E0
    adc adr.bossPar
    sta $E0
    bcc hole_line
    inc $E1
hole_line:
    cpx #8
    bne hole_row
    pla
    tax
    jmp hole_end
hole_left:
    .byte $F0,$0F,$C0,$03,$00,$0F,$F3,$3F
hole_end:
  };
  if heal = 0 then Inc(holes);
end;

procedure ResetGame;
var
  i: Byte;
begin
  while holes <> 0 do BossHole(1);
  gameState := ST_PLAY;
  zoneLeg := 0;
  waveNum := 1;
  waveTimer := 20;
  score := 0;
  lives := 3 + level;
  overTimer := 0;
  shield := 100;
  heat := 0;
  overheated := 0;
  fireCool := 0;
  walkDir := 0;
  walkMoved := 0;
  walkerFrame := 0;
  stepTimer := 0;
  flashTimer := 0;
  CleanStreet;
  SetView(ZONE_INFO[0]);
  gunPrevWX := $FF;
  cabDrop := 0;
  wx := 124;
  cx := 52;
  cy := 120;
  { Everything that moves, from pendingCnt up to muzzleT }
  FillChar(Pointer($0452), $0524 - $0452, 0);
  asm {
    ldy #$19
    lda #0
reset_page0:
    sta $0052,y
    dey
    bpl reset_page0
  };

  for i := 0 to 2 do
  begin
    bufScrollX[i] := $FF;
    dirtyCnt[i] := 0;
    bufWalk[i] := $FF;
  end;

  hudLeg := 255;

  if jumpBoss = 0 then
    SpawnWave(0, 1)       { action begins right on boot }
  else
  begin
    jumpBoss := 0;
    zoneLeg := 1;
    waveNum := 4;
    SetView(ZONE_INFO[7]);
  end;
  hudDirty := 1;
end;

procedure CountAlive;
begin
  { Active flags are 0/1. Even a full set cannot overflow A.
    bombTimer is a duration, count it separately. }
  asm {
    clc
    lda heliAct
    adc climberAct
    adc bomberAct
    adc planeAct
    adc truckAct
    adc towerAct
    .rept MAX_SOL
      adc adr.solAct+#
    .endr
    .rept MAX_TANK
      adc adr.tankAct+#
    .endr
    .rept MAX_SNIPER
      adc adr.snAct+#
    .endr
    .rept MAX_PARA
      adc adr.paraAct+#
    .endr
    sta aliveCnt
  };
  if bombTimer > 0 then Inc(aliveCnt);
end;

{ Keep the wave's initialized state while waiting for an enemy slot. }
procedure QueueEnemy(id: Byte);
begin
  if pendingCnt < MAX_PENDING then
  begin
    pendingEnemy[pendingCnt] := id;
    Inc(pendingCnt);
  end;
end;

procedure DeferEnemy(id: Byte);
begin
  QueueEnemy(id);
  Dec(aliveCnt);
end;

{ Write the flag of an enemy by its number and return the old one. }
function SwapFlag(id, value: Byte): Byte;
begin
  asm {
    ldy id
    lda flag_lo,y
    sta $E0
    lda #0
    cpy #6
    bcc flag_page4
    cpy #12
    bcc flag_page0
flag_page4:
    lda #4
flag_page0:
    sta $E1
    ldy #0
    lda ($E0),y
    sta Result
    lda value
    sta ($E0),y
    jmp flag_done
flag_lo:
    .byte <adr.solAct,<(adr.solAct+1),<(adr.solAct+2),<(adr.solAct+3),<(adr.solAct+4),<(adr.solAct+5)
    .byte <climberAct,<bomberAct,<planeAct,<heliAct,<truckAct,<towerAct
    .byte <adr.snAct,<(adr.snAct+1),<adr.tankAct,<(adr.tankAct+1),<adr.paraAct,<(adr.paraAct+1),<(adr.paraAct+2)
flag_done:
  };
end;

procedure LimitActiveEnemies;
const
  { A mixture of infantry and other threats stays on the first screen. }
  LastFirst: array[0..15] of Byte = (13, 15, 5, 4, 3, 2, 6, 7, 8, 9, 10, 11, 1, 0, 12, 14);
var
  i, id: Byte;
begin
  CountAlive;
  for i := 0 to 15 do
    if aliveCnt > unitMax then
    begin
      id := LastFirst[i];
      if SwapFlag(id, 0) <> 0 then
      begin
        if id < 6 then solReserved[id] := 1;
        DeferEnemy(id);
      end;
    end;
end;

procedure ReleasePendingEnemy;
var
  id: Byte;
begin
  if (pendingCnt = 0) or (aliveCnt >= unitMax) then Exit;
  Dec(pendingCnt);
  id := pendingEnemy[pendingCnt];
  SwapFlag(id, 1);
  if id < 6 then solReserved[id] := 0;
  if id > 15 then paraReserved[id - 16] := 0;
  Inc(aliveCnt);
end;

procedure DamageWalker(dmg: Byte);
begin
  { A quarter less on the normal level, half of it on the easy one }
  asm {
    ldy level
    beq dmg_full
    lda dmg
    lsr
    cpy #2
    beq dmg_half
    lsr
dmg_half:
    sta $E6
    sec
    lda dmg
    sbc $E6
    sta dmg
dmg_full:
  };
  if trainer = 0 then
    if shield > dmg then shield := shield - dmg else shield := 0;
  flashTimer := 6;
  hudDirty := 1;
  PokeyPlay(SFX_HIT + 8 shl 4);
  if shield = 0 then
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
      if gameState = ST_PLAY then overTimer := OVER_TICKS;
      shake := 60;
      gameState := ST_OVER;
      RecordBest;
    end;
  end;
end;

{ (a - b) / d as a signed byte, towards zero }
function Part(a, b, d: Byte): Byte;
begin
  asm {
    ldy #$FF
    sec
    lda a
    sbc b
    php
    bcs part_more
    eor #$FF
    adc #1
    sec
part_more:
    iny
    sbc d
    bcs part_more
    tya
    plp
    bcs part_plus
    eor #$FF
    adc #1
part_plus:
    sta Result
  };
end;

procedure FirePlayerShot;
var
  i: Byte;
begin
  if (fireCool > 0) or (overheated <> 0) then Exit;
  for i := 0 to MAX_SH - 1 do
    if pshAct[i] = 0 then
    begin
      pshAct[i] := 1;
      AimGun;
      pshX[i] := gunX[7];
      pshY[i] := gunY[7];
      { Five steps; the last one ends exactly in the crosshair, see UpdateGame. }
      pshDx[i] := Part(cx, pshX[i], 5);
      pshDy[i] := Part(cy, pshY[i], 5);
      pshTx[i] := cx;
      pshTy[i] := cy;
      pshLife[i] := 5;
      fireCool := 5;
      heat := heat + 10;
      hudDirty := 1;
      if heat >= 100 then
      begin
        heat := 100;
        overheated := 1;
        PokeyPlay(SFX_OVERHEAT + 9 shl 4);
      end
      else
        PokeyPlay(SFX_GUN + 7 shl 4);
      Exit;
    end;
end;

procedure SpawnEnemyShot(ex, ey: Byte);
begin
  asm {
    sec                   ; at most 4, 3 or 2 in the air
    lda #MAX_ES
    sbc level
    sta $E6
    ldy #0
esh_look:
    lda adr.eshAct,y
    beq esh_free
    iny
    cpy $E6
    bne esh_look
    ldy #MAX_ES
    jmp esh_made
esh_free:
    lda #1
    sta adr.eshAct,y
    lda ex
    sta adr.eshX,y
    lda ey
    sta adr.eshY,y
    lda #55
    sta adr.eshLife,y
    lda #0
    sta adr.eshKind,y
    sty eshNew
    lda level             ; 16, 24 or 32 steps on their way
    asl
    asl
    asl
    adc #16
    sta PART.D
    lda wx
    clc
    adc #8
    sta PART.A
    lda ex
    sta PART.B
    jsr PART
    ldy eshNew
    lda PART.RESULT
    bne esh_moves
    lda #2
esh_moves:
    sta adr.eshDx,y
    lda #GY-20
    sta PART.A
    lda ey
    sta PART.B
    jsr PART
    ldy eshNew
    lda PART.RESULT
    sta adr.eshDy,y
    ; Rockets climb out of the tubes and curve down, see UpdateGame
    lda zoneNum
    cmp #2
    bne esh_made
    lda trainAct
    beq esh_made
    lda #$FE
    sta adr.eshDy,y
    lda #1
    sta adr.eshKind,y
esh_made:
    sty eshNew
  };
  if eshNew < MAX_ES then PokeyPlay(SFX_RIFLE + 4 shl 4);
end;

procedure UpdateInput;
const
  { Bits of the joystick for the codes 0..15: L J K + * and I - = }
  KeyDir: array[0..15] of Byte = (8, 4, 0, 0, 0, 2, 4, 8, 0, 0, 0, 0, 0, 1, 1, 2);
var
  heldKey, latchKey: Byte;
  kept: Word;
begin
  walkDir := 0;
  latchKey := STICK0 xor 15;
  if (SKSTAT and 4) = 0 then
  begin
    heldKey := KBCODE and $3F;
    if heldKey < 16 then latchKey := latchKey or KeyDir[heldKey]
    else if heldKey = KEY_Z then walkDir := 255
    else if heldKey = KEY_X then walkDir := 1
    else if (heldKey = KEY_SPACE) and (gameState = ST_PLAY) then FirePlayerShot;
  end;
  asm {
    lsr latchKey          ; up, down, left, right
    bcc aim_down
    lda cy
    cmp #13
    bcc aim_down
    sbc #3
    sta cy
aim_down:
    lsr latchKey
    bcc aim_left
    lda cy
    cmp #GY-4
    bcs aim_left
    adc #3
    sta cy
aim_left:
    lsr latchKey
    bcc aim_right
    lda cx
    cmp #7
    bcc aim_right
    sbc #3
    sta cx
aim_right:
    lsr latchKey
    bcc aim_done
    lda cx
    cmp #152
    bcs aim_done
    adc #3
    sta cx
aim_done:
  };

  latchKey := CH;
  if latchKey <> KEY_NONE then
  begin
    CH := KEY_NONE;
{$ifdef TRAINER}
    if latchKey = 42 then       { E }
    begin
      trainer := trainer xor 1;
      hudLives := $FF;
      hudDirty := 1;
    end;
    heldKey := 255;
    case latchKey of            { 1 2 3 4 }
      31: heldKey := 0;
      30: heldKey := 1;
      26: heldKey := 2;
      24: heldKey := 3;
    end;
    if (heldKey = 0) or ((heldKey < 4) and (zoneBase <> 0)) then
    begin
      if heldKey <> zoneNum then LoadZone(heldKey);
      jumpBoss := 1;
      ResetGame;
      Exit;
    end;
{$endif}
    if latchKey = KEY_D then NextLevel;
    if (latchKey = KEY_P) and (gameState = ST_PLAY) then
    begin
      { The picture stands still, any key goes on }
      PokeyInit;
      hudPos := HUD_ADDR + 681;
      HudClear(23);
      HudText(T_PAUSE);
      repeat until CH <> KEY_NONE;
      CH := KEY_NONE;
      hudMessage := 255;
      hudDirty := 1;
    end;
    if (latchKey and $3F) = KEY_RETURN then
      if gameState <> ST_PLAY then
      begin
        { A cleared zone leads to the next one, a lost game repeats it. }
        kept := 0;
        SaveBest;
        if (gameState = ST_CLEAR) and (zoneBase <> 0) then
        begin
          kept := (zoneNum + 1) and 3;
          if pictBase <> 0 then
          begin
            if kept = 0 then
            begin
              RecordBest;
              SaveBest;
              ShowPicture(1);
            end;
            ShowPicture(kept + 2);       { loads the zone as well }
            InitHud;
            sdmctl := $3E;
          end
          else LoadZone(kept);
          kept := 0;
          if zoneNum <> 0 then kept := score;
        end;
        ResetGame;
        score := kept;
        Exit;
      end;
  end;

  if (STRIG0 = 0) and (gameState = ST_PLAY) then
    FirePlayerShot;
end;

{ For screen coordinates (0..175) and radii up to 16,
  abs(a-b)<r iff Byte(a-b+r-1)<2*r-1. Inline each constant
  bound so 6502 uses a single unsigned comparison. }
procedure TickExplosions;
begin
  asm {
    ldy #0
    sty SPAWNEXPLOSION.EY
tick_blast:
    lda adr.expAct,y
    beq tick_next
    sec
    lda adr.expTimer,y
    sbc #1
    sta adr.expTimer,y
    bne tick_burns
    sta adr.expAct,y
    beq tick_next
tick_burns:
    ; A big one sets off a second one on its left, then a third one on its right
    cmp #8
    beq tick_left
    cmp #4
    bne tick_next
    lda adr.expAct,y
    cmp #2
    bne tick_next
    lda adr.expX,y
    adc #11               ; carry is set
    cmp #SCR_W-8
    bcs tick_next
    sta SPAWNEXPLOSION.EX
    lda adr.expY,y
    adc #3
    bne tick_more
tick_left:
    lda adr.expAct,y
    cmp #2
    bne tick_next
    lda adr.expX,y
    sbc #4
    bcc tick_next
    sta SPAWNEXPLOSION.EX
    lda adr.expY,y
    adc #0
tick_more:
    sta SPAWNEXPLOSION.EY
tick_next:
    iny
    cpy #MAX_EXP
    bne tick_blast
    lda SPAWNEXPLOSION.EY
    beq tick_done
    jsr SPAWNEXPLOSION
tick_done:
  };
  TickFalls;
end;

{ The rest of the world stays frozen after the last life or a cleared
  stage, but blasts finish and a lost walker falls apart. }
procedure UpdateEnd;
const
  OverDX: array[0..3] of Byte = (4, 16, 10, 7);
  OverDY: array[0..3] of Byte = (40, 26, 33, 12);
var
  i, bossX: Byte;
begin
  TickExplosions;
  if bossCol > 16 then bossX := Byte(bossCol - 16) shl 2 else bossX := 0;
  if overTimer = 0 then Exit;
  if gameState = ST_CLEAR then
  begin
    Dec(overTimer);
    flashTimer := 0;
    if overTimer < WRECK_TICK then
    begin
      if (trainAct <> 0) and (zoneNum <> 0) then
      begin
        Wreck(bossX + 12);
        Wreck(bossX + 32);
      end;
      trainAct := 0;
    end
    else if (overTimer and 7) = 0 then
    begin
      SpawnExplosion(bossX + 4 + (overTimer and 24), bossRow + 8 + (overTimer and 8));
      PokeyPlay(SFX_BLAST + 10 shl 4);
    end;
    Exit;
  end;
  if gameState <> ST_OVER then Exit;
  if overTimer = OVER_TICKS then
  begin
    asm {
    ldy #MAX_ES-1
    lda #0
over_shots:
    sta adr.eshAct,y
    cpy #MAX_SH
    bcs over_next
    sta adr.pshAct,y
over_next:
    dey
    bpl over_shots
    };
    climberAct := 0;
    bombTimer := 0;
    fireCool := 0;
    flashTimer := 0;
    walkMoved := 0;
  end;
  Dec(overTimer);
  if flashTimer > 0 then Dec(flashTimer);
  if (overTimer >= WRECK_TICK) and ((overTimer and 7) = 6) then
  begin
    i := (overTimer shr 3) and 3;
    SpawnExplosion(wx + OverDX[i], GY - OverDY[i]);
    flashTimer := 7;   { blasts are behind the players, so flash the hull }
    PokeyPlay(SFX_BLAST + 10 shl 4);
  end;
  if overTimer = 0 then SaveBest;
end;

procedure BossShot(x, y: Byte);
begin
  SpawnEnemyShot(x, y);
  muzzleX := x;
  muzzleY := y;
  muzzleT := 3;
  PokeyPlay(SFX_CANNON + 6 shl 4);
end;

{ Dozer: drives on until it rams the walker, then backs off.
  Rocket carrier: keeps its distance, fires pairs,
  one rocket from each row of tubes. Ship: circles above, fires bursts of two. }
procedure UpdateBoss;
var
  right, bx: Byte;
begin
  Inc(bossTick);
  if bossCol < 16 then
  begin
    Inc(bossCol);
    Exit;
  end;
  bx := Byte(bossCol - 16) shl 2;
  right := bx + bossPar[0] shl 3;
  case zoneNum of
    1: if bossDir = 0 then
       begin
         if bossTick and 7 = 0 then Inc(bossCol);
         if right > wx + 4 then
         begin
           bossDir := 1;
           DamageWalker(15);
         end;
       end
       else if bossCol > 17 then Dec(bossCol, 2)
       else bossDir := 0;
    2: if bossTick and 15 = 0 then
         if bossTick and 64 = 0 then Inc(bossCol) else Dec(bossCol);
    3: begin
         if bossDir = 0 then Inc(bossRow) else Dec(bossRow);
         if bossRow > 62 then bossDir := 1;
         if bossRow < 18 then bossDir := 0;
         if bossTick and 15 = 0 then
           if bossTick and 128 = 0 then Inc(bossCol) else Dec(bossCol);
       end;
  end;
  bx := Byte(bossCol - 16) shl 2;      { it may have moved }
  right := bossRow + bossPar[5];
  if carCd[0] = 0 then
  begin
    BossShot(bx + bossPar[4], right);
    carCd[0] := bossPar[3];
  end
  else
  begin
    carCd[0] := carCd[0] - 1;
    if (zoneNum > 1) and (carCd[0] = bossPar[3] - 6) then
    begin
      if zoneNum = 2 then Inc(right, 5);     { lower row of tubes }
      BossShot(bx + bossPar[4], right);
    end;
  end;
  { Half beaten: it burns. }
  if (carHp[0] <= 13) and (bossTick and 15 = 0) then
    SpawnExplosion(bx + 6 + (bossTick and 48) shr 1, bossRow + 8);
end;

{ Is the shot within rx, ry of this point? Then it is used up. }
function Hit(x, y, rx, ry: Byte): Byte;
begin
  asm {
    lda #0
    sta Result
    ldy shotNo
    lda adr.pshAct,y
    beq hit_no
    jsr hit_range
    bcs hit_no
    lda #0
    sta adr.pshAct,y
    inc Result
    bne hit_no
hit_range:                ; clears the carry when it is
    sec
    lda shotX
    sbc x
    clc
    adc rx
    clc
    sbc rx
    bcc hit_x
    cmp rx
    bcs hit_out
hit_x:
    sec
    lda shotY
    sbc y
    clc
    adc ry
    clc
    sbc ry
    bcc hit_out
    cmp ry
hit_out:
    rts
hit_no:
  };
end;

{ The shot against all machines. A table instead of a call for each: 0..2 mines, 3 and 4
  tanks, 5 tower, 6 truck, 7 helicopter, 8 bomber, 9 plane. The men are first: 10..12 on
  parachutes, 13 climber, 14 and 15 in the windows, 16..21 on the street. }
procedure HitMachines;
const
  MachPts: array[0..9] of Byte = (1, 1, 1, 20, 20, 8, 16, 16, 20, 12);
var
  k, mx, my, struck: Byte;
begin
  for k := 21 downto 0 do
  begin
    asm {
    lda #0
    sta struck
    ldy k
    lda mach_act,y
    jsr mach_peek
    beq mach_skip
    ldy k
    lda mach_x,y
    jsr mach_peek
    ldy k
    cpy #10
    bcc mach_machine
    adc #3                ; carry is set
    sta mx
    sta HIT.X
    lda #7
    sta HIT.RX
    lda #9
    sta HIT.RY
    cpy #16
    bcc man_above
    lda adr.solCd-16,y
    bpl man_upright
    lda shotY             ; over one who lies
    cmp #GY-7
    bcc mach_skip
man_upright:
    lda #GY-5
    bne mach_line
man_above:
    lda mach_y,y
    jsr mach_peek
    ldy k
    cpy #14
    bcs man_window
    adc #6
    bne mach_line
man_window:
    dec HIT.RY
    bne mach_line
mach_skip:
    jmp mach_done
mach_machine:
    jsr mach_box
    bne mach_line
mach_box:                 ; machine Y stands at A: fills the box for HIT, the line is left in A
    clc
    adc mach_dx,y
    sta mx
    sta HIT.X
    lda mach_rx,y
    sta HIT.RX
    lda mach_ry,y
    sta HIT.RY
    lda mach_y,y
    cmp #$70              ; an address below, a line of the street above
    bcs mach_boxed
    pha
    lda mach_ry,y         ; the middle is three lines less than the reach
    sbc #2                ; carry is clear
    sta my
    pla
    jsr mach_peek
    clc
    adc my
mach_boxed:
    rts
mach_line:
    sta my
    sta HIT.Y
    jsr HIT
    lda HIT.RESULT
    beq mach_out
    inc struck
    ldy k
    cpy #10
    bcs mach_dead
    lda mach_hp,y
    beq mach_dead         ; a mine
    jsr mach_peek
    sec
    sbc #1
    sta ($E0),y
    bne mach_out
mach_dead:
    inc struck
    ldy k
    lda mach_act,y
    jsr mach_peek
    lda #0
    sta ($E0),y
mach_out:
    jmp mach_done
    ; The byte at $0052 to $0060 or $0461 to $04FF. Leaves Y = 0.
mach_peek:
    sta $E0
    ldy #0
    cmp #$61
    bcc mach_low
    ldy #4
mach_low:
    sty $E1
    ldy #0
    lda ($E0),y
    rts
mach_act:
    .byte <adr.mineAct,<(adr.mineAct+1),<(adr.mineAct+2),<adr.tankAct,<(adr.tankAct+1),<truckAct,<towerAct,<heliAct,<bomberAct,<planeAct
    .byte <adr.paraAct,<(adr.paraAct+1),<(adr.paraAct+2),<climberAct,<adr.snAct,<(adr.snAct+1)
    .byte <(adr.solAct+0),<(adr.solAct+1),<(adr.solAct+2),<(adr.solAct+3),<(adr.solAct+4),<(adr.solAct+5)
mach_x:
    .byte <adr.mineX,<(adr.mineX+1),<(adr.mineX+2),<adr.tankX,<(adr.tankX+1),<truckX,<towerX,<heliX,<bomberX,<planeX
    .byte <adr.paraX,<(adr.paraX+1),<(adr.paraX+2),<climberX,<adr.snX,<(adr.snX+1)
    .byte <(adr.solX+0),<(adr.solX+1),<(adr.solX+2),<(adr.solX+3),<(adr.solX+4),<(adr.solX+5)
mach_hp:
    .byte 0,0,0,<adr.tankHp,<(adr.tankHp+1),<truckHp,<towerHp,<heliHp,<bomberHp,<planeHp
mach_y:
    .byte GY-4,GY-4,GY-4,GY-6,GY-6,GY-6,GY-14,<heliY,<bomberY,<planeY
    .byte <adr.paraY,<(adr.paraY+1),<(adr.paraY+2),<climberY,<adr.snY,<(adr.snY+1)
mach_dx:
    .byte 4,4,4,8,8,12,8,8,14,10
mach_rx:
    .byte 7,7,7,11,11,13,9,9,15,11
mach_ry:
    .byte 6,6,6,9,9,9,17,9,9,7
mach_done:
    };
    if struck = 1 then PokeyPlay(SFX_HIT + 6 shl 4)
    else if struck = 2 then
    if k > 9 then
    begin
      if k > 15 then my := GY - 8
      else if k > 13 then Inc(score, 50);
      SoldierDown(mx, my);
    end
    else
    begin
      Destroyed(mx, my, MachPts[k]);
      asm {
    lda k                 ; the men who are still in the truck are thrown out, as many as find room
    cmp #5
    bne cargo_done
    lda truckParked
    cmp #2
    beq cargo_done
    ldy #MAX_FALL-1
cargo_man:
    lda truckCargo
    beq cargo_done
    lda adr.fallY,y
    bne cargo_next
    dec truckCargo
    sta adr.fallM,y
    lda #GY-9
    sta adr.fallY,y
    tya                   ; by turns to the left and to the right
    lsr
    lda #TOSSED-32
    bcs cargo_way
    lda #TOSSED-48
cargo_way:
    sta adr.fallV,y
    tya
    asl
    asl
    adc truckX
    sta adr.fallX,y
cargo_next:
    dey
    bpl cargo_man
cargo_done:
      };
      if k > 6 then Drop(mx, my, 1)
      else if k > 4 then Wreck(mx)
      else if k > 2 then Burnt(mx, 8, Word(@TANK_WRECK));
      if k = 9 then NextDrone;
    end;
  end;
end;

{ The crosshair closes in on a machine below it: brackets for three steps, then a small ring until
  it is left or gone. Only a sign, the shots go where they went before. }
procedure LockOn;
begin
  asm {
    lda cx
    sta shotX
    lda cy
    sta shotY
    lda lockNo            ; the old one goes first where two overlap
    beq lock_search
    sta HITMACHINES.K
    jsr lock_test
    bcc lock_same
lock_search:
    lda #9
    sta HITMACHINES.K
lock_look:
    jsr lock_test
    bcc lock_new
    dec HITMACHINES.K
    lda HITMACHINES.K
    cmp #3
    bcs lock_look
    lda #0
    sta lockNo
    beq lock_shape
lock_new:
    lda HITMACHINES.K
    sta lockNo
    lda #4
    sta lockT
lock_same:
    lda #18
    ldy lockT
    beq lock_shape
    dec lockT
    beq lock_shape
    lda #9
lock_shape:
    sta lockArt
    jmp lock_done
lock_test:
    ldy HITMACHINES.K
    lda HITMACHINES.mach_act,y
    jsr HITMACHINES.mach_peek
    beq lock_none
    ldy HITMACHINES.K
    lda HITMACHINES.mach_x,y
    jsr HITMACHINES.mach_peek
    ldy HITMACHINES.K
    jsr HITMACHINES.mach_box
    sta HIT.Y
    jmp HIT.hit_range
lock_none:
    sec
    rts
lock_done:
  };
end;

{ =========================================================================
  The way to the next view. Every row of the display list points into the
  panorama itself, HSCROL does the rest: 25 steps of two pixels a second.
  The walker is painted into the panorama, one row after the other, behind
  the beam. Only called while buffer 2 is on the screen.
  ========================================================================= }
procedure WalkOn(target: Byte);
begin
  FillChar(Pointer($04B0), 100, 0);       { mines, bombs, blasts, all shots }
  heat := 0;
  overheated := 0;
  panDue := 1;
  DrawHud;
  panFine := scrollX;      { SetView changes it }
  SetView(0);
  asm {
    ; The entity block of page zero is free now, all of it is 0 again at the end.
w_first = $52            ; view, may be past the end: the panorama is a loop
w_dist  = $53            ; bytes to go
w_n     = $54
w_x     = $55
w_page  = $56
w_back  = $57            ; column of the walker at the target
w_fine  = $58
w_left  = $59
w_row   = $5A            ; running addresses
w_dirt  = $5C
w_clean = $5E
w_line  = $60
w_k     = $61
w_turn  = $62
w_step  = $63
    txa
    pha
    ldx #3
    lda #0
way_shots:
    sta adr.pEshAct,x
    sta adr.pTopY,x      ; three of them
    dex
    bpl way_shots
    sta pCoreY
    sta pFlash
    lda pHead            ; level, the holes stay
    and #4
    sta pHead
    lda panFine
    cmp target
    bcs way_ahead
    adc #PANO_WB
way_ahead:
    sta w_first
    sec
    sbc target
    sta w_dist
    clc
    adc #4
    sta w_x

    ; The street of the whole way: the clean one round and round, then the
    ; one on the screen, with all that lies there. Rows 137.. repeat 119..
    lda #<PAN_STREET
    sta w_row
    lda #>PAN_STREET
    sta w_row+1
    lda #<STREET
    sta w_dirt
    lda #>STREET
    sta w_dirt+1
    jsr low7.way_clean1
    ldx #0
way_street:
    cpx #7
    bne way_not_low
    lda #<(CLEAN_2+40)
    sta w_clean
    lda #>(CLEAN_2+40)
    sta w_clean+1
way_not_low:
    cpx #18
    bne way_not_again
    jsr low7.way_clean1
    sta w_dirt+1
    lda w_clean
    sta w_dirt
way_not_again:
    ; Clean part, from the right to the left
    lda w_row
    sta $E2
    lda w_row+1
    sta $E3
    sec
    lda w_clean
    sbc w_x
    sta $E0
    lda w_clean+1
    sbc #0
    sta $E1
    jsr low7.way_add40
    ldy w_x
way_round:
    dey
    bmi way_rounded
    tya
    sec
    adc #40
    cmp w_x
    bne way_same_round
    pha                   ; the next 40 bytes repeat these
    jsr low7.way_add40
    pla
way_same_round:
    lda ($E0),y
    sta ($E2),y
    jmp way_round
way_rounded:
    lda w_dirt
    sta $E0
    lda w_dirt+1
    sta $E1
    clc
    lda $E2
    adc w_x
    sta $E2
    bcc way_dirt
    inc $E3
way_dirt:
    ldy #40
    jsr low7.way_copy
    ; Row address for column 0 of the panorama
    clc
    lda w_row
    adc #4
    tay
    lda w_row+1
    adc #0
    sta $E1
    tya
    sec
    sbc target
    sta BG_LO+PANO_ROWS,x
    lda $E1
    sbc #0
    sta BG_HI+PANO_ROWS,x
    clc
    lda w_row
    adc #96
    sta w_row
    bcc way_row_page
    inc w_row+1
way_row_page:
    ldy #w_dirt
    jsr low7.way_next40
    ldy #w_clean
    jsr low7.way_next40
    inx
    cpx #25
    beq way_street_done
    jmp way_street
way_street_done:

    ; What is behind the walker
    lda wx
    lsr
    lsr
    clc
    adc target
    sta w_back
    lda #<PAN_CLEAN
    sta $E2
    lda #>PAN_CLEAN
    sta $E3
    ldx #81
way_behind:
    clc
    lda BG_LO,x
    adc w_back
    sta $E0
    lda BG_HI,x
    adc #0
    sta $E1
    ldy #64
    jsr low7.way_copy
    clc
    lda $E2
    adc #64
    sta $E2
    bcc way_behind_page
    inc $E3
way_behind_page:
    inx
    cpx #129
    bne way_behind

    jsr lowb.way_tables
    lda #0
    sta PAN_LIST+463
    sta PAN_LIST+$400+463
    sta w_n
    lda #>PAN_LIST
    sta PAN_LIST+464
    lda #>PAN_LIST+4
    sta PAN_LIST+$400+464
    sta w_page
    lda w_dist
    sta w_left
    cmp #40
    bcc way_turn
    sbc #40
way_turn:
    sta w_turn

    ; One step: two pixels in two VBL.
way_step:
    ; The last picture has just appeared; its first VBL is for the housework.
    lda w_n
    asl
    and #15
    sta w_fine
    bne way_same_list
    lda w_page
    eor #4
    sta w_page
    jsr way_list
    lda w_first
    sec
    sbc #4
    sta w_first
way_same_list:
    lda w_n
    cmp #19
    bcs way_turned
    ; Turn a row of the clean street
    tax
    jsr low7.way_clean1
    cpx #7
    bcc way_turn_low
    lda #<(CLEAN_2-280)
    sta w_clean
    lda #>(CLEAN_2-280)
    sta w_clean+1
way_turn_low:
    dex
    bmi way_turn_row
    ldy #w_clean
    jsr low7.way_next40
    jmp way_turn_low
way_turn_row:
    ldy #39
way_twice:
    lda (w_clean),y
    sta PAN_TURN,y
    sta PAN_TURN+40,y
    dey
    bpl way_twice
    sec
    lda #40
    sbc w_turn
    tax
    iny
way_turn_byte:
    lda PAN_TURN,x
    sta (w_clean),y
    inx
    iny
    cpy #40
    bne way_turn_byte
way_turned:
    ; In the second VBL the beam leaves the walker: from now on his rows may
    ; be changed for the next picture.
    lda $14
    sec
    sbc lastFlip
    beq way_turned
way_line:
    lda $D40B
    cmp #57
    bne way_line
    lda w_n
    beq way_first_step
    inc walkerFrame
way_first_step:
    lda walkerFrame
    and #7
    tax
    inx
    stx pPose
    and #2
    lsr
    sta pDrop
    lda w_fine
    sta panFine
    lsr
    and #1
    sta w_fine
    clc
    lda w_page
    lsr
    lsr
    and #1
    adc #3
    sta readyBuf
    ; Column of the walker, and the same in PAN_CLEAN
    lda w_n
    lsr
    adc #0
    sta $E4
    sec
    lda w_dist
    sbc $E4
    sta $E4
    clc
    adc w_back
    sta w_k
    lda #>PAN_CLEAN
    sta $E5
    ldx #81
    stx w_line
    lda pDrop
    beq way_cab
    ldy #1
    jsr low7.way_no_walker
way_cab:
    lda #<adr.SPR_WALKER
    sta $E0
    lda #>adr.SPR_WALKER
    sta $E1
    lda #24
    sec
    sbc pDrop
    tay
    jsr low7.way_rows
    ldx pPose
    lda way_leg_lo-1,x
    sta $E0
    lda way_leg_hi-1,x
    sta $E1
    ldy #24
    jsr low7.way_rows
    ; The gun points straight ahead: eight pixels in row 99.
    clc
    lda BG_LO+99
    adc w_k
    sta $E2
    lda BG_HI+99
    adc #0
    sta $E3
    lda w_fine
    asl
    asl
    ora #2
    tax
    ldy #2
way_gun:
    lda way_gun_ink,x
    ora ($E2),y
    sta ($E2),y
    dex
    dey
    bpl way_gun
    lda walkerFrame
    and #3
    bne way_quiet
    pla
    tax
    pha
  };
  PokeyPlay(SFX_STEP + 3 shl 4);
  asm {
way_quiet:
    lda readyBuf
    bpl way_quiet
    lda #$40             ; see InstallDLI
    sta $D40E
    lda #<way_front
    sta $0200
    lda #>way_front
    sta $0201
    lda #$C0
    sta $D40E
    inc w_n
    lda w_dist
    asl
    cmp w_n
    bcc way_there
    jmp way_step
way_there:
    pla
    tax
  };

  { Back to the buffers. The third one was not used here. The street comes
    home, without the walker. }
  zpSrc := PAN_STREET + 4;
  zpDst := STREET;
  asm {
    txa
    pha
    ldx #18
way_home:
    ldy #40
    jsr low7.way_copy
    clc
    lda $E0
    adc #96
    sta $E0
    bcc way_home_src
    inc $E1
    clc
way_home_src:
    lda $E2
    adc #40
    sta $E2
    bcc way_home_dst
    inc $E3
way_home_dst:
    dex
    bne way_home
    pla
    tax
  };
  SetView(target);
  zpMsk := PAN_CLEAN + 38 * 64;
  asm {
    lda wx
    lsr
    lsr
    sta w_k
    txa
    pha
    ldx #119
    ldy #10
    jsr low7.way_no_walker_plain
    ; Zero the part of page zero we used, the drawing below looks at it.
    ldx #w_step-w_first
    lda #0
way_zero:
    sta w_first,x
    dex
    bpl way_zero
    ldx #2
    lda #$FF
way_redraw:
    sta adr.bufScrollX,x
    dex
    bpl way_redraw
    pla
    tax
  };
  curBuf := 2;
  bufOff := 288;
  dirtyOff := 2 * MAX_DIRTY;
  walkMoved := 1;
  DrawBackground;
  DrawEntities;
  SnapshotPMG;
  readyBuf := 2;
  asm {
way_shown:
    lda readyBuf
    bpl way_shown
  };
  InstallDLI;
  zpMsk := PAN_CLEAN;
  asm {
    lda wx
    lsr
    lsr
    sta w_k
    txa
    pha
    ldx #81
    ldy #38
    jsr low7.way_no_walker_plain
    lda #0
    sta w_k
    sta w_line
    sta w_fine
    sta w_left
    sta curBuf
    sta bufOff
    sta bufOff+1
    sta dirtyOff
    pla
    tax
    jmp way_done

    ; DLI on the way: wide lines leave less time, so the one for the street comes
    ; a line earlier and the pushes make sure that WSYNC waits in the next.
way_front:
    pha
    lda $D40B
    cmp #$48
    beq way_front_street
    jmp INSTALLDLI.dli_front+4
way_front_street:
    pha
    pla
    pha
    pla
    sta $D40A
    jmp DLI_ADDR+15

way_gun_ink:
    .byte $3F,$FF,$C0,0,$03,$FF,$FC
way_leg_lo:
    .rept 8
      .byte <(adr.SPR_WALKER+720+144*#)
    .endr
way_leg_hi:
    .rept 8
      .byte >(adr.SPR_WALKER+720+144*#)
    .endr

    ; Addresses of all rows for the view w_first, four bytes earlier because
    ; a scrolled line is fetched wider.
way_list:
    sta $E3
    lda #3
    sta $E2
    ldx #0
way_list_row:
    ldy #$5E
    cpx #79
    beq way_dli
    cpx #113
    beq way_dli
    cpx #127
    bne way_no_dli
way_dli:
    ldy #$DE
way_no_dli:
    tya
    ldy #0
    sta ($E2),y
    clc
    lda BG_LO,x
    adc w_first
    sta $E0
    lda BG_HI,x
    adc #0
    sta $E1
    sec
    lda $E0
    sbc #4
    sta $E0
    bcs way_list_page
    dec $E1
way_list_page:
    ; The row above serves where ANTIC cannot go on: at the end of 4 KB and
    ; past the end of the two parts of the panorama.
    cmp #209
    bcc way_no_wrap
    lda $E1
    and #15
    cmp #15
    beq way_above
way_no_wrap:
    lda w_first
    cmp #49
    bcc way_list_put
    cpx #PANO_LOW-1
    beq way_above
    cpx #PANO_ROWS-1
    bne way_list_put
way_above:
    sec
    lda $E0
    sbc #PANO_WB
    sta $E0
    bcs way_list_put
    dec $E1
way_list_put:
    iny
    lda $E0
    sta ($E2),y
    iny
    lda $E1
    sta ($E2),y
    clc
    lda $E2
    adc #3
    sta $E2
    bcc way_list_next
    inc $E3
way_list_next:
    inx
    cpx #SCR_H
    bne way_list_row
    rts

way_here = *
    org $9E80
    .local low7,PAN_CODE
way_no_walker_plain:
    lda #0
    sta w_fine
way_no_walker:            ; the same without a shape
    lda #<PAN_EMPTY
    sta $E0
    lda #>PAN_EMPTY
    sta $E1
    stx w_line
    ; Paint Y rows of the shape at $E0, from w_line on, at column w_k, over the
    ; clean ones at $E4. w_fine: moved by two pixels.
way_rows:
    sty w_left
way_next_row:
    ldx w_line
    clc
    lda BG_LO,x
    adc w_k
    sta $E2
    lda BG_HI,x
    adc #0
    sta $E3
    ldy #0
    lda w_fine
    bne way_moved
way_plain:
    lda ($E0),y
    tax
    lda ($E4),y
    and adr.WALKER_HOLE,x
    ora adr.WALKER_INK,x
    sta ($E2),y
    iny
    cpy #6
    bne way_plain
    lda ($E4),y
    jmp way_seventh
way_moved:
    sty $E7               ; ink and hole which come over from the byte before
    lda #$F0
    sta $E6
way_moved_byte:
    .rept 3
      lda ($E0),y
      tax
      lda PAN_NIBBLE,x
      ora $E6
      and ($E4),y
      ora PAN_NIBBLE+64,x
      ora $E7
      sta ($E2),y
      lda PAN_NIBBLE+192,x
      sta $E7
      lda PAN_NIBBLE+128,x
      sta $E6
      iny
    .endr
    cpy #6
    bne way_moved_byte
    ora #$0F
    and ($E4),y
    ora $E7
way_seventh:
    sta ($E2),y
    clc
    lda $E0
    adc #6
    sta $E0
    bcc way_shape_page
    inc $E1
    clc
way_shape_page:
    lda $E4
    adc #64
    sta $E4
    bcc way_clean_page
    inc $E5
way_clean_page:
    inc w_line
    dec w_left
    beq way_rows_done
    jmp way_next_row
way_rows_done:
    rts
way_clean1:
    lda #<CLEAN_1
    sta w_clean
    lda #>CLEAN_1
    sta w_clean+1
    rts
way_add40:
    clc
    lda $E0
    adc #40
    sta $E0
    bcc way_added
    inc $E1
way_added:
    rts
way_next40:               ; the pointer at Y
    clc
    lda $0000,y
    adc #40
    sta $0000,y
    lda $0001,y
    adc #0
    sta $0001,y
    rts
way_halves:               ; A = high half moved down, Y = low half moved up
    pha
    asl
    asl
    asl
    asl
    tay
    pla
    lsr
    lsr
    lsr
    lsr
    rts
way_copy:                 ; Y bytes
    dey
    lda ($E0),y
    sta ($E2),y
    tya
    bne way_copy
    rts

way_code_end = *
    ert way_code_end > PAN_CODE+$100
    .endl
    org $9F80
    .local lowb,PAN_MORE
way_tables:
    ldy #0
    lda #11               ; the pair which covers nothing
way_empty:
    sta PAN_EMPTY,y
    sta PAN_EMPTY+$20,y
    iny
    bne way_empty
    ldx #49
way_nibble:
    lda adr.WALKER_HOLE,x
    jsr low7.way_halves
    sta PAN_NIBBLE,x
    tya
    sta PAN_NIBBLE+128,x
    lda adr.WALKER_INK,x
    jsr low7.way_halves
    sta PAN_NIBBLE+64,x
    tya
    sta PAN_NIBBLE+192,x
    dex
    bpl way_nibble
    ldx #29
way_tail:
    lda DL_ADDR,x         ; three of them, the rest is overwritten
    sta PAN_LIST,x
    sta PAN_LIST+$400,x
    lda DL_ADDR+151,x
    sta PAN_LIST+435,x
    sta PAN_LIST+$400+435,x
    dex
    bpl way_tail
    rts
    ert * > $B800
    .endl
    org way_here
way_done:
  };
end;

{ It bursts: grenades, rockets, drones and the car bomb. }
procedure Burst(x, y, damage: Byte);
begin
  SpawnExplosion(x, y);
  PokeyPlay(SFX_BLAST + 9 shl 4);
  if damage <> 0 then DamageWalker(damage);
end;

{ Soldier 0 of Berlin and L.A.: he stops at a distance, takes aim and lets go. }
procedure SpecialSoldier;
begin
  if (solX[0] + 56 < wx) or (solX[0] and 3 <> 0) then   { in front of a tank }
  begin
    asm {
    inc adr.solX
    lda level
    beq special_soon
    lda adr.solCd         ; time to take his place
    cmp #30
    bcs special_later
special_soon:
    lda #30
    sta adr.solCd
special_later:
    };
    Exit;
  end;
  if solCd[0] <> 0 then
  begin
    Dec(solCd[0]);
    if solCd[0] = 24 then PokeyPlay(SFX_CHARGE + 5 shl 4);
    Exit;
  end;
  solCd[0] := 100;
  SpawnEnemyShot(solX[0] + 6, GY - 9);
  if eshNew = MAX_ES then Exit;
  eshKind[eshNew] := 2;
  eshDx[eshNew] := 2;
  eshDy[eshNew] := 0;
  if zoneNum = 0 then
  begin
    { A grenade comes down after 28 steps. It can be shot, or left behind. }
    eshKind[eshNew] := 3;
    if solX[0] + 44 >= wx then eshDx[eshNew] := 1;
    eshDy[eshNew] := $FD;
  end;
end;

{ To and fro, a short stop, then down on the walker. The second one of a wave follows him, stops
  and burns the place below with a beam before it comes down. }
procedure UpdateDrone;
begin
  asm {
    lda planeDrop
    bne drone_waits
    jmp drone_low
drone_waits:
    dec planeDrop
    lda planeDrop
    lsr
    and #3
    ora #40               ; below the helicopter
    sta planeY
    lda planeDrop
    cmp #14
    bcs drone_flies
    cmp #13
    bne drone_aims
    lda planeX            ; the beam fills one byte
    ora #2
    sta planeX
    lda #$87              ; SFX_CHARGE
    jsr drone_noise
drone_aims:
    lda #0
    ldy droneLeft
    dey
    beq drone_way
    lda wx
    clc
    adc #2
    sta PART.A
    lda planeX
    sta PART.B
    lda #14
    sta PART.D
    jsr PART
    lda PART.RESULT
drone_way:
    sta droneDx
    jmp drone_done
drone_flies:
    lda planeX
    ldy droneLeft
    dey
    bne drone_moves
    cmp wx                ; after the walker
    tya
    rol
    sta droneBack
    lda planeX
drone_moves:
    ldy droneBack
    bne drone_left
    clc
    adc #2
    sta planeX
    cmp #101
    bcc drone_exit
    inc droneBack
    bne drone_exit
drone_left:
    sec
    sbc #2
    sta planeX
    cmp #20
    bcs drone_exit
    lda #0
    sta droneBack
drone_exit:
    jmp drone_done
drone_noise:
    sta WSOUND.POKEYPLAY.CUEID
    jmp WSOUND.POKEYPLAY
drone_over:               ; clears the carry over the walker
    clc
    lda planeX
    adc #8
    sec
    sbc wx
    cmp #24
    rts
drone_low:
    ldy droneLeft
    dey
    bne drone_dives
    lda beamT
    beq drone_dives
    dec beamT
    cmp #5
    bne drone_exit
    lda #$99              ; SFX_CANNON
    jsr drone_noise
    jsr drone_over
    bcs drone_exit
    lda #18
    sta DAMAGEWALKER.DMG
    jsr DAMAGEWALKER
    jmp drone_done
drone_dives:
    clc
    lda planeX
    adc droneDx
    sta planeX
    clc
    lda planeY
    adc #3
    sta planeY
    ldy #0
    cmp #81
    bcc drone_misses
    jsr drone_over
    bcs drone_misses
    ldy #18
drone_misses:
    sty BURST.DAMAGE
    lda planeY
    cpy #0
    bne drone_bursts
    cmp #GY-11
    bcc drone_done
drone_bursts:
    adc #3
    sta BURST.Y
    clc
    lda planeX
    adc #8
    sta BURST.X
    jsr BURST
    jsr NEXTDRONE
drone_done:
  };
end;

{ A man steps onto the street, if there is room for him. }
function NewSoldier(x: Byte): Byte;
begin
  asm {
    lda #0
    sta Result
    tay
new_look:
    lda adr.solAct,y
    ora adr.solReserved,y
    beq new_man
    iny
    cpy #MAX_SOL
    bne new_look
    beq new_done
new_man:
    lda x
    sta adr.solX,y
    lda level             ; below the hard level they look round first
    asl
    asl
    asl
    asl
    asl
    adc #48
    sta adr.solCd,y
    lda #1
    sta adr.solAct,y
    sta Result
new_done:
  };
end;

procedure UpdateGame;
const
  WideBits: array[0..3] of Byte = (3, 12, 48, 192);
var
  i, j, deadCars: Byte;
begin
  if gameState <> ST_PLAY then
  begin
    lockArt := 0;
    UpdateEnd;
    Exit;
  end;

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

  TickExplosions;
  LockOn;

  { Walker movement on the current screen + stomp infantry + mine step }
  walkMoved := 0;
  if walkDir <> 0 then
  begin
    if walkDir > 127 then
    begin
      if wx > 88 then begin Dec(wx, 2); Inc(walkerFrame); walkMoved := 1; end;
    end
    else
    begin
      if wx < 134 then begin Inc(wx, 2); Dec(walkerFrame); walkMoved := 1; end;
    end;

    if (stepTimer <> walkerFrame) and ((walkerFrame and 3) = 0) then
      PokeyPlay(SFX_STEP + 3 shl 4);
    stepTimer := walkerFrame;

    for i := 0 to MAX_SOL - 1 do
      if solAct[i] <> 0 then
        if (Byte(solX[i] + 11 - (wx + 8)) < 23) then
      begin
        solAct[i] := 0;
        SoldierDown(solX[i] + 4, GY);
      end;

    for i := 0 to MAX_MINE - 1 do
      if mineAct[i] <> 0 then
        if (Byte(mineX[i] + 9 - (wx + 8)) < 19) then
      begin
        mineAct[i] := 0;
        SpawnExplosion(mineX[i], GY - 4);
        PokeyPlay(SFX_BLAST + 9 shl 4);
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
      PokeyPlay(SFX_BLAST + 10 shl 4);
      DamageWalker(24);
    end;
  end;

  if climberAct <> 0 then
  begin
    if climberPhase = 0 then
    begin
      if climberX > Byte(wx + 13) then Dec(climberX, 2)
      else if climberX < Byte(wx + 11) then Inc(climberX, 2)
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
          SoldierDown(climberX, climberY + 5);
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
          PokeyPlay(SFX_CHARGE + 9 shl 4);
        end;
      end;
    end;
  end;

  { Supply crate drop & pickup }
  if crateAct <> 0 then
  begin
    if crateY < GY then Inc(crateY);
    if (Byte(crateX + 13 - (wx + 8)) < 27) then
    begin
      Supplies;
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
  if (planeAct <> 0) and (zoneNum = 3) then UpdateDrone
  else if planeAct <> 0 then
  asm {
    clc
    lda planeX
    adc #2
    sta planeX
    cmp #SCR_W-12
    bcc plane_flies
    lda #0
    sta planeAct
    beq plane_done
plane_flies:
    lda planeDrop
    beq plane_jump
    dec planeDrop
    jmp plane_done
plane_jump:
    lda planeX
    cmp #108
    bcs plane_done
    lda unitMax
    ldy pendingCnt
    bne plane_count       ; others wait already
    jsr COUNTALIVE
    lda aliveCnt
plane_count:
    sta aliveCnt
    ldy #0
plane_look:
    lda adr.paraAct,y
    ora adr.paraReserved,y
    beq plane_man
    iny
    cpy #MAX_PARA
    bne plane_look
    beq plane_done
plane_man:
    clc
    lda planeX
    adc #6
    sta adr.paraX,y
    lda planeY
    adc #8
    sta adr.paraY,y
    lda #38
    sta planeDrop
    lda aliveCnt
    cmp unitMax
    lda #1
    bcs plane_waits
    sta adr.paraAct,y
    bcc plane_done
plane_waits:
    sta adr.paraReserved,y
    tya
    adc #15               ; carry is set: 16 and more
    sta QUEUEENEMY.ID
    jsr QUEUEENEMY
plane_done:
  };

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
        { Wait on the ground if every infantry slot is in use or reserved. }
        paraY[i] := GY - 10;
        if NewSoldier(paraX[i]) <> 0 then paraAct[i] := 0;
      end;
    end;

  { Bomber + Falling Bombs AI }
  asm {
    lda bomberAct
    beq bomber_done
    clc
    lda bomberX
    adc #2
    sta bomberX
    cmp #SCR_W-16
    bcc bomber_flies
    lda #0
    sta bomberAct
    beq bomber_done
bomber_flies:
    lda bomberCd
    beq bomber_drops
    dec bomberCd
    jmp bomber_done
bomber_drops:
    ldy #34
    sty bomberCd
    lda bomberX
    cmp #20
    bcc bomber_done
    cmp #137
    bcs bomber_done
    ldy #0
bomber_look:
    lda adr.bombAct,y
    beq bomber_bomb
    iny
    cpy #MAX_BOMB
    bne bomber_look
    beq bomber_done
bomber_bomb:
    lda #1
    sta adr.bombAct,y
    sta adr.bombVy,y
    clc
    lda bomberX
    adc #10
    sta adr.bombX,y
    lda bomberY
    adc #10
    sta adr.bombY,y
bomber_done:
  };

  asm {
    ldy #MAX_BOMB-1
bomb_each:
    sty i
    lda adr.bombAct,y
    beq bomb_next
    lda frameCnt
    and #3
    bne bomb_falls
    lda adr.bombVy,y
    cmp #4
    bcs bomb_falls
    adc #1
    sta adr.bombVy,y
bomb_falls:
    clc
    lda adr.bombY,y
    adc adr.bombVy,y
    sta adr.bombY,y
    lda #0                ; Burst: no damage on the street
    sta BURST.DAMAGE
    lda adr.bombY,y
    cmp #GY
    lda #GY-6
    bcs bomb_bursts
    lda adr.bombY,y
    cmp #GY-WALKER_H
    bcc bomb_next
    lda adr.bombX,y
    sbc wx
    clc
    adc #1
    cmp #23
    bcs bomb_next
    lda #20
    sta BURST.DAMAGE
    lda #GY-16
bomb_bursts:
    sta BURST.Y
    lda adr.bombX,y
    sta BURST.X
    lda #0
    sta adr.bombAct,y
    jsr BURST
bomb_next:
    ldy i
    dey
    bpl bomb_each
  };

  { Truck AI }
  if truckAct <> 0 then
  begin
    if truckParked = 2 then
    begin
      { Car bomb: a warning, then straight on. }
      if (frameCnt and 7) = 0 then
      begin
        PokeyPlay(SFX_CHARGE + 7 shl 4);
        if truckCd = 0 then SpawnExplosion(truckX + 2, GY - 8);
      end;
      if truckCd <> 0 then Dec(truckCd)
      else
      begin
        truckX := truckX + 1 + frameCnt and 1;
        if Byte(truckX + 22) >= wx then
        begin
          truckAct := 0;
          Wreck(truckX + 12);
          Burst(truckX + 20, GY - 10, 30);
        end;
      end;
    end
    else if truckParked = 0 then
    begin
      if truckX < 20 then Inc(truckX)
      else
      begin
        truckParked := 1;
        truckCd := 15;
      end;
    end
    else if truckCargo > 0 then
    begin
      if truckCd > 0 then Dec(truckCd)
      else if pendingCnt = 0 then
      begin
        CountAlive;
        if aliveCnt < unitMax then
          if NewSoldier(truckX + 16) <> 0 then
          begin
            Dec(truckCargo);
            truckCd := 28;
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
      PokeyPlay(SFX_CANNON + 6 shl 4);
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
    if solAct[i] = 0 then
    else if (i = 0) and (specOn <> 0) then SpecialSoldier
    else
    begin
      asm {
        lda #0
        sta j
        ldy i
        lda adr.solCd,y
        bmi inf_down
        lda walkMoved         ; does the walker come for him?
        beq inf_calm
        lda walkDir
        bpl inf_calm
        clc
        lda adr.solX,y
        beq inf_calm
        adc #44
        cmp wx
        bcc inf_calm
        lda #PANIC
        sta adr.solCd,y
        lda frameCnt
        and #3
        beq inf_done          ; the closest ones are too slow
        lda adr.solX,y
        sbc #1
        sta adr.solX,y
        bcs inf_done
inf_calm:
        lda adr.solCd,y
        beq inf_fire
        cmp #PANIC
        bne inf_count
        lda #30
        bne inf_count
inf_down:
        cmp #129              ; he lies: no step, no shot, then up again
        bcs inf_lie
        lda #20
inf_lie:
        sbc #1
        sta adr.solCd,y
        bne inf_done
inf_fire:
        lda #56
        inc j
inf_count:
        sec
        sbc #1
        sta adr.solCd,y
        lda adr.solX,y
        clc
        adc #24
        cmp wx
        bcc inf_walk
        and #3                ; he stops on a whole byte, there he can stand and aim
        beq inf_done
        clc
inf_walk:
        lda adr.solX,y
        adc #1
        sta adr.solX,y
inf_done:
      };
      if j <> 0 then SpawnEnemyShot(solX[i] + 4, GY - 6);
    end;

  { Tank AI }
  for i := 0 to MAX_TANK - 1 do
    if tankAct[i] <> 0 then
    begin
      asm {
        ldy i
        lda adr.tankX,y
        cmp #52
        bcs tank_stands
        adc #1
        sta adr.tankX,y
tank_stands:
        lda #0
        sta j
        lda adr.tankCd,y
        beq tank_fire
        sec
        sbc #1
        cmp #127
        bne tank_set
        lda #59
        bcs tank_set
tank_fire:
        inc j
        lda #133              ; six steps with the flash, then 59 more
tank_set:
        sta adr.tankCd,y
      };
      if j <> 0 then
      begin
        SpawnEnemyShot(tankX[i] + 12, GY - 9);
        PokeyPlay(SFX_CANNON + 6 shl 4);
      end;
    end;

  { Update player shots }
  for i := 0 to MAX_SH - 1 do
    if pshAct[i] <> 0 then
    begin
      shotX := pshX[i] + pshDx[i];
      shotY := pshY[i] + pshDy[i];
      if pshLife[i] = 1 then
      begin
        shotX := pshTx[i];
        shotY := pshTy[i];
      end;
      if (pshLife[i] = 0) or (shotX >= SCR_W) or (shotY >= SCR_H) then
        pshAct[i] := 0
      else
      begin
        pshX[i] := shotX;
        pshY[i] := shotY;
        pshLife[i] := pshLife[i] - 1;

        shotNo := i;
        { Grenades and rockets burst in the air, below the hard level bullets as well }
        for j := 0 to MAX_ES - 1 do
          if eshAct[j] <> 0 then
            if (eshKind[j] and 2 or level) <> 0 then
              if Hit(eshX[j] + 1, eshY[j] + 2, 6, 7) <> 0 then
              begin
                eshAct[j] := 0;
                Inc(score, 50);
                hudDirty := 1;
                Burst(eshX[j], eshY[j], 0);
              end;

        HitMachines;

        { Shoot supply crate }
        if crateAct <> 0 then
          if Hit(crateX + 4, crateY - 6, 9, 11) <> 0 then Supplies;

        { Hit train boss cars }
        if (pshAct[i] <> 0) and (trainAct <> 0) then
          if zoneNum <> 0 then
          begin
            { The left edge may still be outside, so compare biased columns. }
            if (Byte((shotX shr 2) + 16 - bossCol) < Byte(bossPar[0] shl 1))
               and (Byte(shotY - bossRow - 2) < Byte(bossPar[1] - 2)) then
            begin
              pshAct[i] := 0;
              carHp[0] := carHp[0] - 1;
              hudDirty := 1;
              { Hits hold the dozer back. }
              if (zoneNum = 1) and ((carHp[0] and 3) = 0) and (bossCol > 17) then Dec(bossCol, 2);
              if (carHp[0] = 26) or (carHp[0] = 13) then
              begin
                { Two pieces of the armour are gone }
                BossHole(0);
                BossHole(0);
              end;
              if (carHp[0] = 0) or (carHp[0] = 26) or (carHp[0] = 13) then Destroyed(shotX, shotY, 10)
              else PokeyPlay(SFX_RICOCHET + 5 shl 4);
            end;
          end
          else if trainIn = 0 then for j := 0 to MAX_CAR - 1 do
            if (carHp[j] > 0)
               and (shotX >= carSx[j])
               and (shotX < carSx[j] + 20)
               and (shotY >= GY - CAR_H) then
            begin
              pshAct[i] := 0;
              carHp[j] := carHp[j] - 1;
              if carHp[j] = 0 then
              begin
                Destroyed(carSx[j] + 10, GY - 12, 10);
                Wreck(carSx[j] + 10);
                bufScrollX[0] := $FF;
                bufScrollX[1] := $FF;
                bufScrollX[2] := $FF;
              end
              else
                PokeyPlay(SFX_RICOCHET + 5 shl 4);
            end;

        { It has struck the street }
        if (pshAct[i] <> 0) and (pshLife[i] = 0) and (shotY > GY - 16) then
        begin
          PokeyPlay(SFX_RICOCHET + 2 shl 4);
          Duck(shotX);
        end;
      end;
    end;

  { Update enemy shots }
  shotWide := 0;
  for i := 0 to MAX_ES - 1 do
  begin
    j := 0;
    asm {
    ldy i
    lda adr.eshAct,y
    bne esh_flies
    jmp esh_none
esh_flies:
    clc
    lda adr.eshX,y
    adc adr.eshDx,y
    sta shotX
    cmp #SCR_W
    bcs esh_gone
    sta adr.eshX,y
    clc
    lda adr.eshY,y
    adc adr.eshDy,y
    sta shotY
    cmp #SCR_H
    bcs esh_gone
    sta adr.eshY,y
    sec
    lda adr.eshLife,y
    sbc #1
    sta adr.eshLife,y
    and #3
    bne esh_straight
    lda adr.eshKind,y
    lsr
    bcc esh_straight
    lda adr.eshDy,y       ; it falls faster and faster
    adc #0
    sta adr.eshDy,y
esh_straight:
    lda adr.eshKind,y
    cmp #2
    bne esh_thin
    lda adr.WideBits,y
    ora shotWide
    sta shotWide
esh_thin:
    lda adr.eshLife,y
    bne esh_lives
    sta adr.eshAct,y
esh_lives:
    sec
    lda shotX
    sbc wx
    cmp #20
    bcs esh_misses
    lda shotY
    cmp #GY-WALKER_H
    bcc esh_misses
    inc j                 ; 1 = a bullet, 2 = a grenade or a rocket
    lda adr.eshKind,y
    cmp #2
    bcc esh_gone
    inc j
    bne esh_gone
esh_misses:
    lda adr.eshKind,y
    cmp #3
    bne esh_none
    lda shotY
    cmp #GY-3
    bcc esh_none
    lda #3                ; the grenade lies on the street
    sta j
esh_gone:
    lda #0
    sta adr.eshAct,y
esh_none:
    };
    if j = 1 then DamageWalker(8 + zoneNum)
    else if j = 2 then Burst(shotX, shotY, 16)
    else if j = 3 then
    begin
      j := 0;
      if Byte(shotX + 8 - wx) < 36 then j := 10;
      Burst(shotX, GY - 6, j);
    end;
  end;

  { Train boss AI. After the shots: a new one is first shown right at the gun. }
  if (trainAct <> 0) and (trainIn = 0) then
  begin
    deadCars := 0;
    bossHp := 0;
    if zoneNum <> 0 then
    begin
      UpdateBoss;
      bossHp := carHp[0];
      if bossHp = 0 then deadCars := MAX_CAR;
    end
    else for i := 0 to MAX_CAR - 1 do
    begin
      bossHp := bossHp + carHp[i];
      if carHp[i] = 0 then
        Inc(deadCars)
      else if (i = 0) or (i = 2) then
      begin
        if carCd[i] = 0 then
        begin
          BossShot(carSx[i] + 18, GY - CAR_H + 4);
          carCd[i] := 40;
        end
        else
          carCd[i] := carCd[i] - 1;
      end;
    end;
    if hudBoss <> bossHp then hudDirty := 1;
    if (deadCars = MAX_CAR) and (gameState = ST_PLAY) then
    begin
      overTimer := 44;     { blasts first, see UpdateEnd }
      shake := 50;
      Inc(score, 1000);
      hudDirty := 1;
      PokeyPlay(SFX_BLAST + 10 shl 4);
      gameState := ST_CLEAR;
    end;
  end;

  { Wave / Leg / Armored Train progression }
  if (trainAct = 0) and (gameState = ST_PLAY) then
  begin
    CountAlive;
    if pendingCnt <> 0 then ReleasePendingEnemy;
    if (aliveCnt = 0) and (pendingCnt = 0) then
    begin
      i := ZONE_INFO[(zoneLeg shl 2) + waveNum - 1];
      if waveTimer > 0 then
        Dec(waveTimer)
      else if panDue = 0 then
      begin
        if waveNum = 4 then
        begin
          if zoneLeg <> 0 then SpawnTrain
          else
          begin
            zoneLeg := 1;
            waveNum := 1;
            panDue := 1;
          end;
        end
        else
        begin
          Inc(waveNum);
          panDue := 1;
        end;
      end
      else if scrollX <> i then
      begin
        { Buffer 2 is on the screen then, WalkOn needs the others. }
        if curBuf = 0 then WalkOn(i);
      end
      else
      begin
        panDue := 0;
        SpawnWave(zoneLeg, waveNum);
        waveTimer := 20 + level shl 4;
      end;
    end;
  end;
end;

{ Title (0) or victory (1): a full picture in buffer 0, three lines below.
  Colour 3 is red in the lowest rows, like the blood in the game. }
procedure ShowPicture(n: Byte);
var
  i: Byte;
begin
  Overlay;
  asm {
    jsr far_picture
    jmp done_picture
back_picture = *
    org LOADZONE.over_next
far_picture
  };
  FillChar(Pointer(SCREEN_ADDR), $1690, 0);
  FillChar(Pointer($D000), 8, 0);
  FillChar(Pointer(HUD_ADDR), 960, $55);
  asm {
    lda #$40             ; see InstallDLI
    sta $D40E
    lda #<DLI_ADDR       ; without players
    sta $0200
    lda #>DLI_ADDR
    sta $0201
    lda #$C0
    sta $D40E
  };
  sdlstl := DL_ADDR;
  sdmctl := $22;
  HudText(T_LOAD);
  curBuf := 1;           { LoadZone leaves the picture where it is }
  zoneSec := pictBase + n * 23;
  asm {
    ldy #0               ; all black until the picture is complete
    jsr pict_ink
  };
  LoadBlock(SCREEN_ADDR, 4080);
  LoadBlock(SCREEN_P2, 1680);
  asm {
    ldy #$0E
    jsr pict_ink
    lda #<(SECTOR+146)   ; the texts, up to an address of 0
    sta $E4
    lda #>(SECTOR+146)
    sta $E5
pict_text:
    jsr HUDTEXT.hud_print
    ldy #1
    lda ($E4),y
    bne pict_text
    jmp pict_lit
pict_ink:                ; Y is the brightest colour, 0 blackens the others as well
    sty $02C6
    sty DLI_ADDR+16
    lda SECTOR+144
    cpy #0
    bne pict_dark
    tya
pict_dark:
    sta $02C4
    lda SECTOR+145
    cpy #0
    bne pict_light
    tya
pict_light:
    sta $02C5
    sta DLI_ADDR+21
    rts
pict_lit:
  };
  if n = 1 then HudScore6(score);
  if n = 0 then
  begin
    { The sector behind the pictures }
    zoneSec := pictBase + 138;
    LoadBlock(Word(@best), 4);
    if (best xor bestCheck) <> $FFFF then best := 0;
    HudScore6(best);
  end;
  if n > 1 then
  begin
    asm {
    sec
    lda n
    sbc #2
    cmp zoneNum
    beq pict_zone
    sta LOADZONE.N
    jsr LOADZONE.far_zone
pict_zone:
    };
    HudText(T_FIRE);
  end;
  PokeyInit;
  CH := KEY_NONE;
  if n = 0 then NextLevel;
  { The button has to be released first. The level is chosen on the title. }
  asm {
pict_held:
    lda STRIG0
    beq pict_held
pict_next:
    sty i                 ; 0 = the stick was at rest
pict_wait:
    lda STRIG0
    beq pict_go
    ldy CH
    lda n
    bne pict_any
    cpy #KEY_D
    beq pict_level
    lda STICK0
    eor #15
    and #12
    beq pict_rest
    ldy i
    bne pict_wait
pict_level:
    lda #KEY_NONE
    sta CH
    jsr NEXTLEVEL
    ldy #1
    bne pict_next
pict_rest:
    sta i
pict_any:
    cpy #KEY_NONE
    beq pict_wait
pict_go:
  };
  InstallDLI;
  CH := KEY_NONE;
  lastKey := $FF;
  palNew := 1;
  { Buffer 0 stays on screen until the first new frame. }
  curBuf := 1;
  bufOff := 144;
  dirtyOff := MAX_DIRTY;
  asm {
    rts
    ert * > BUF1_P1+768
    org back_picture
done_picture
  };
end;

{ =========================================================================
  Main Program
  ========================================================================= }

begin
  sdmctl := 0;
  Pause;

  FillChar(Pointer($0400), $0140, 0);
  asm {
    ldy #$26
    lda #0
zero_low:
    sta $0052,y
    sta $00D4,y          ; up to $FA, nothing of the kernel is set yet
    dey
    bpl zero_low
  };
  InstallKernel;
  StreetBlasts;

  color4 := $00;
  color2 := $0E;

  InitRowTable;
  BuildDisplayList;
  sdlstl := DL_ADDR;
  InitPMG;
  InstallDLI;
  PokeyInit;
  PokeyTick;
  unitMax := MAX_ENEMIES;
  if pictBase <> 0 then
  begin
    ShowPicture(0);
    ShowPicture(2);
  end;
  SaveStreet;          { its second part was the disk buffer }
  sdmctl := 0;
  color0 := BERLIN_DARK;
  color1 := BERLIN_LIGHT;
  ResetGame;

  curBuf := 0;
  bufOff := 0;
  dirtyOff := 0;
  DrawBackground;
  DrawEntities;
  InitHud;
  SnapshotPMG;
  UpdateCrosshairPMG;

  sdlstl := DL_ADDR;
  Pause;
  sdmctl := $3E;

  curBuf := 1;
  bufOff := 144;
  dirtyOff := MAX_DIRTY;
  frameCnt := 0;
  repeat
    frameStart := Peek($14);
    Inc(frameCnt);
    UpdateInput;
    UpdateGame;
    if gameState = ST_PLAY then
      if (heliAct or planeAct or bomberAct) <> 0 then PokeyPlay(SFX_HELI)
      else if trainAct <> 0 then
      begin
        if zoneNum = 3 then PokeyPlay(SFX_HELI) else PokeyPlay(SFX_TRAIN);
      end
      else if (truckAct or tankAct[0] or tankAct[1]) <> 0 then PokeyPlay(SFX_TRUCK);

    DrawBackground;
    DrawEntities;
    if hudDirty <> 0 then DrawHud;
    { Three buffers: one is on screen, one may wait for its VBL and
      one is free. The VBI flips no more often than every second VBL,
      which keeps the 25 ticks/s limit. A busy tick starts the next one
      at once instead of idling until the beam returns. A light tick
      waits for the flip, so input is read as late as possible. }
    asm {
submit_wait:
      lda readyBuf
      bpl submit_wait
    };
    SnapshotPMG;
    readyBuf := curBuf;
    asm {
      lda $14
      sec
      sbc frameStart
      cmp #2
      bcs tick_go
flip_wait:
      lda readyBuf
      bpl flip_wait
tick_go:
    };
    if curBuf = 2 then
    begin
      curBuf := 0;
      bufOff := 0;
      dirtyOff := 0;
    end
    else
    begin
      Inc(curBuf);
      bufOff := bufOff + 144;
      Inc(dirtyOff, MAX_DIRTY);
    end;
  until False;
end.
