# Stan projektu i analiza — Walker Atari 8-bit (v0.2.0-stage1, 2026-12-24)

## 1. Cel
Natywny port przeglądarkowej gry **WALKER** (`walker_itch_v7`, HTML5/JS, inspiracja Amiga) na **Atari 8-bit 64 KB (800XL/65XE), PAL**, jako bootowalny **`.atr` DS/DD 360 KB** + `.xex`. Język: **Mad-Pascal + MADS**. Gra ma 4 strefy (BERLIN 1944, LA 2019, MIDDLE EAST, WAR 2420), każda 2 odcinki + boss.

## 2. Lokalizacje
| Co | Gdzie |
| --- | --- |
| Repo GitHub | https://github.com/hubertst77/walker-atari-8bit (gałąź `main`; binarki + zrzuty z CI na gałęzi `ci-artifacts`) |
| Repo lokalne (VM) | `/home/antigravity/hubertst77/walker-atari-8bit` |
| Oryginał JS (referencja) | `/home/antigravity/walker_src` (`game.js` 1846 l., `sound.js`, `art/`) |
| Toolchain lokalny | `/home/antigravity/toolchain/{Mad-Assembler,Mad-Pascal}` (budowane przez `scripts/build_local.sh`) |
| Najnowsze binarki | `build/walker.xex`, `build/walker.atr` (lokalnie) lub `ci-artifacts` |

## 3. Struktura repo
- `src/walker.pas` (~1500 l.) — cała gra: Display List, DLI, PMG, blitter z maską (`BlitMasked`), HUD, fale `BERLIN_WAVES`, ładowanie odcinka 2/2 przez `SIOV`, encje (płaskie tablice równoległe), pętla.
- `src/wsound.pas` — 14 efektów POKEY (port `sound.js`), `PokeyTick` raz na ramkę.
- `src/boot/bootloader.asm` — boot SIO, wyłącza BASIC, czyta katalog `WLK1` z sektora 4, `jmp (RUNAD)`.
- `src/generated/*.inc` — wygenerowane tabele i grafika etapu 1 (z `tools/`).
- `tools/` — konwertery PNG→2bpp, `make_atr.py` (spłaszcza segmenty XEX + `BERLINA`/`BERLINB` do katalogu ATR).
- `tests/` — `test_assets.py`, `test_atr.py`, `test_stage1_sim.py` (bot), `test_xex_memmap.py`, `test_smoke_ci.sh`, `verify_emu_screenshots.py`, `MANUAL_TESTS.md`.
- `scripts/build_local.sh`, `scripts/test_emu_local.sh` — lokalny odpowiednik CI.
- `.github/workflows/build.yml` — CI.

## 4. Pipeline
`make build` → `make smoke` → `make emu` (atari800 -xl -pal pod Xvfb, xdotool: SPACE×6, Z 1.1 s, SPACE×4; zrzuty `xex_screen/xex_action/xex_long/atr_screen.png`, heurystyczna weryfikacja kolorów/HUD). To samo w CI przy każdym pushu na `main`.

## 5. Status
| Obszar | Stan |
| --- | --- |
| Etap 1 BERLIN 1944 | **Kompletny i grywalny** (odcinki `1/2` i `2/2`): piechota, snajperzy w oknach, wspinacze z bombą (zrzucanie `Z`/`X`), ciężarówka, samolot + spadochroniarze, bombowiec + bomby, helikopter, czołgi, wieża strzelnicza, miny, skrzynki, animowane eksplozje, pociąg pancerny (5 wagonów, 43 HP) → `STAGE 1 CLEAR` |
| Boot ATR / XEX | Działa w `atari800` (800XL PAL) — `walker.atr` ładuje `BERLINB` przez `SIOV` na starcie Leg 2 (`BERLINA` przy restarcie); `walker.xex` działa też samodzielnie |
| Sterowanie | `Z`/`X` chód, `SPACE` strzał, `IJKL` / strzałki lub Joystick 1 celowanie, `RETURN` restart |
| Dźwięk | 14 efektów POKEY, kanały 0–3 |
| Etapy 2–4, bossowie | NIE zrobione (zasoby skonwertowane w `tools/convert_bosses.py`, kod brak) |

## 6. Rozbieżności względem oryginału (dalsze ulepszenia)
1. Osobny ekran tytułowy / intro tekstowe (obecnie gra startuje od razu od Fali 1 dla natychmiastowej akcji).
2. 32 pre-renderowane klatki lufy zamiast wektorowej linii z błyskiem strzału.
3. PAL/NTSC — brak korekty tempa dla NTSC (docelowo PAL 50 Hz).
4. Etapy 2–4 (LA 2019, Middle East, War 2420) + bossowie (Siege Dozer, Rocket Carrier, Assault Ship) + ekran zwycięstwa.

## 7. Znane pułapki techniczne
- Mad-Pascal 1.7.9: brak stałych tablic rekordów z nazwanymi polami; `Inc/Dec` na `arr[i].pole` nie działa; `Move(src, Pointer(addr), n)` bez `^`, źródło jako `@arr[i]`.
- Nie nazywać unitów jak unity biblioteki MP (`pokey`, `crt`, `graph`…) — MP bierze swój `lib/` pierwszy.
- `STICK0`, `STRIG0` itp. deklarować przez `absolute`.
- ANTIC: dane jednej linii nie mogą przekroczyć granicy 4 KB → drugi LMS na `$B000`.
- Arytmetyka współrzędnych: `SmallInt`, nie `ShortInt` (x≥128).
- Indeks czcionki HUD: `Word`.
- BASIC trzeba wyłączyć (`PORTB` `$D301` bit 1), inaczej `$A000–$BFFF` to ROM → śmieci/CIM.
- Mapa pamięci v0.2.0: kod `$2000–$97FF` (< `$9800`), PMG `$9800`, Ekran `$A000/$B000`, HUD `$B800`, DL `$BC00`.
- atari800 640×480: viewport 336×240 w x 152–488, y 120–360 (dla weryfikatora zrzutów).

## 8. Rekomendowana kolejność dalszych prac
1. Strefy 2–4 (LA 2019, Middle East, War 2420) ładowane z ATR przez `SIOV` + zmiana palety `ZONE_PAL_*`.
2. Bossowie stref 2–4 (`Siege Dozer`, `Rocket Carrier`, `Assault Ship`) + ekran zwycięstwa.
3. Ekran tytułowy, NTSC, test na prawdziwym sprzęcie (SIO2SD / FujiNet).

## 9. Ostatnie wyniki testów (v0.2.0-stage1, 2026-12-24)
| Test | Wynik |
| --- | --- |
| `make build` (`walker.xex` 29 222 B, `walker.atr` 368 272 B, 13 wpisów / 1368 z 1440 sektorów) | PASS |
| `make smoke` (`test_assets`, `test_stage1_sim` w tym wspinacze/bomba, `test_atr`, `test_xex_memmap`) | PASS (zero kolizji pamięci, `RUNAD=$50CA`) |
| `make emu` (`atari800 -xl -pal`: `xex_screen`, `xex_action`, `xex_long`, `atr_screen`) | PASS — ruiny, snajper w oknie, Walker, piechota, celownik, HUD; `PTS` rośnie `000000→000100`; `walker.atr` bootuje czysto |

