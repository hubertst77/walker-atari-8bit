# Changelog — Walker Atari 8-bit

Format: [Keep a Changelog](https://keepachangelog.com/), wersjonowanie SemVer + sufiks etapu.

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
