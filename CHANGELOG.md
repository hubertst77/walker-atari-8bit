# Changelog — Walker Atari 8-bit

Format: [Keep a Changelog](https://keepachangelog.com/), wersjonowanie SemVer + sufiks etapu.

## [0.2.0-stage1] — 2026-12-24
### Dodane
- Kompletny Etap 1 (**BERLIN 1944**, odcinki `1/2` i `2/2`):
  - **Snajperzy w oknach** ruin z błyskiem strzału i detekcją trafień (+150 PTS).
  - **Wspinacze z bombą** (`climber` + `attachedBomb`): wspinają się na plecy Walkera, zrzucanie naprzemiennym `Z`/`X` (2 potrząśnięcia) lub zestrzeleniem; alarm `SHAKE Z/X-BOMB!` na HUD.
  - **Ciężarówka** (dowóz piechoty), **samolot + spadochroniarze**, **bombowiec + bomby**, **wieża strzelnicza** (`tower`).
  - **Animowane eksplozje** (`SPR_EXP_0..2`), błysk lufy przy strzale oraz przywrócone celowanie klawiaturą (`IJKL` / strzałki).
  - **Ładowanie odcinka `BERLINB` (2/2)** z obrazu `.atr` przez `SIOV` (`$E459`) w trakcie przejścia do Leg 2 (z bezpiecznym fallbackiem dla samodzielnego `.xex`), oraz przywracanie `BERLINA` przy restarcie.
### Zmienione
- Mapa pamięci przesunięta na PMG `$9800`, Ekran `$A000/$B000`, HUD `$B800`, Display List `$BC00`, co daje `$2000–$97FF` (30 KB) na kod i dane.
- Rozszerzone testy (`tests/test_stage1_sim.py`, `tests/test_atr.py`, `tests/test_xex_memmap.py`).

## [0.1.1-stage1] — 2026-12-24
### Zmienione
- Moduł dźwięku `src/pokey.pas` → `src/wsound.pas` (`unit wsound`): nazwa kolidowała z wbudowanym `lib/pokey.pas` Mad-Pascala (błąd `Identifier not found 'POKEYPLAY'` przy buildzie lokalnym).
- `Makefile` przepisany pod rzeczywisty flow (cele `build`, `smoke`, `emu`, `test`, `run`, `clean`).
- Dokumentacja: faktyczna mapa pamięci w `docs/ARCHITEKTURA_ATARI8BIT.md`, nowe `docs/STAN_PROJEKTU.md`, `docs/CONTINUATION_PROMPT_CHATGPT.md`, zaktualizowane `README.md`, `tests/MANUAL_TESTS.md`.
### Dodane
- `scripts/build_local.sh` — lokalny build identyczny z CI (MADS + Mad-Pascal budowane do `~/toolchain`).
- `scripts/test_emu_local.sh` — atari800 (800XL PAL) pod Xvfb + xdotool + weryfikacja zrzutów, dodatkowy zrzut po 20 s (soak).
- `VERSION`, `CHANGELOG.md`.
### Infrastruktura
- VM ma pełny dostęp do sieci (apt, github.com, a8.aygun.me); `git push` działa bezpośrednio.
- Test webowy: XEX uruchomiony w a8.aygun.me (bez crasha); ATR tylko w atari800.

## [0.1.0-stage1] — 2026-12-24 (commit 41d2708)
### Dodane
- Grywalny Etap 1 BERLIN 1944: fale piechoty, czołg, helikopter, miny, skrzynki, Armored Train (5 wagonów) → `STAGE 1 CLEAR`, `RETURN` = restart.
- Sterowanie: Z/X chód, SPACE strzał, strzałki / IJKL celowanie, joystick port 1.
- HUD z DLI, podwójnie buforowany (`hudBuf` + `Move`), 6-cyfrowy wynik (`HudScore6`).
- Bootloader SIO (`src/boot/bootloader.asm`), obraz DS/DD 360 KB (`tools/make_atr.py`).
- CI GitHub Actions: build → smoke → atari800 + xdotool → zrzuty na gałąź `ci-artifacts`.
### Naprawione
- „CPU Crashed (CIM)”: kolizja PMG/ekranu z kodem, skok bootloadera w nagłówek XEX, aktywny ROM BASIC.
- Zawijanie ekranu na granicy 4 KB (drugi LMS na $A000).
