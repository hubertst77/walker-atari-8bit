# Stan projektu i analiza — Walker Atari 8-bit (v0.1.1-stage1, 2026-12-24)

## 1. Cel
Natywny port przeglądarkowej gry **WALKER** (`walker_itch_v7`, HTML5/JS, inspiracja Amiga) na **Atari 8-bit 64 KB (800XL/65XE), PAL**, jako bootowalny **`.atr` DS/DD 360 KB** + `.xex`. Język: **Mad-Pascal + MADS**. Gra ma 4 strefy (BERLIN 1944, LA 2019, MIDDLE EAST, WAR 2420), każda 2 odcinki + boss.

## 2. Lokalizacje
| Co | Gdzie |
| --- | --- |
| Repo GitHub | https://github.com/hubertst77/walker-atari-8bit (gałąź `main`; binarki + zrzuty z CI na gałęzi `ci-artifacts`) |
| Repo lokalne (VM) | `/home/antigravity/walker_atari` |
| Oryginał JS (referencja) | `/home/antigravity/walker_src` (`game.js` 1845 l., `sound.js`, `art/`) |
| Toolchain lokalny | `/home/antigravity/toolchain/{Mad-Assembler,Mad-Pascal}` (budowane przez `scripts/build_local.sh`) |
| Najnowsze binarki | `build/walker.xex`, `build/walker.atr` (lokalnie) lub `ci-artifacts` |

## 3. Struktura repo
- `src/walker.pas` (~1190 l.) — cała gra: Display List, DLI, PMG, blitter z maską (`BlitMasked`), HUD, fale, encje (płaskie tablice równoległe), pętla.
- `src/wsound.pas` — 14 efektów POKEY (port `sound.js`), `PokeyTick` raz na ramkę.
- `src/boot/bootloader.asm` — boot SIO, wyłącza BASIC, czyta katalog `WLK1` z sektora 4, `jmp (RUNAD)`.
- `src/generated/*.inc` — wygenerowane tabele i grafika etapu 1 (z `tools/`).
- `tools/` — konwertery PNG→2bpp, `make_atr.py` (spłaszcza segmenty XEX do katalogu ATR).
- `tests/` — `test_assets.py`, `test_atr.py`, `test_stage1_sim.py` (bot), `test_xex_memmap.py`, `test_smoke_ci.sh`, `verify_emu_screenshots.py`, `MANUAL_TESTS.md`.
- `scripts/build_local.sh`, `scripts/test_emu_local.sh` — lokalny odpowiednik CI.
- `.github/workflows/build.yml` — CI.

## 4. Pipeline
`make build` → `make smoke` → `make emu` (atari800 -xl -pal pod Xvfb, xdotool: SPACE×6, Z 1.1 s, SPACE×4; zrzuty `xex_screen/xex_action/xex_long/atr_screen.png`, heurystyczna weryfikacja kolorów/HUD). To samo w CI przy każdym pushu na `main`. Dodatkowo test ręczny w https://a8.aygun.me/a8/emu (Sfotty Pie).

## 5. Status
| Obszar | Stan |
| --- | --- |
| Etap 1 BERLIN 1944 | Grywalny: 4 fale, piechota, czołg, helikopter, miny, skrzynki, pociąg pancerny (5 wagonów, 43 HP) → `STAGE 1 CLEAR` |
| Boot ATR / XEX | Działa w atari800 (800XL PAL, z BASIC i bez) — zrzuty 2026-12-24 |
| Dźwięk | 14 efektów, kanały 0–3 |
| Etapy 2–4, bossowie | NIE zrobione (zasoby skonwertowane w `tools/convert_bosses.py`, kod brak) |

## 6. Rozbieżności względem oryginału (TODO Etapu 1)
1. Brak: snajperzy w oknach, wspinacze z bombą (potrząsanie Z/X), bombowiec + bomby, samolot, spadochroniarze, ciężarówka, wieża.
2. Brak obrotu lufy w 32 kierunkach (jest uproszczona lufa), brak sprite'ów wybuchów (piksele).
3. Odcinek `berlin_b` (2/2) nie ładowany z ATR — panorama tylko A.
4. PAL/NTSC — brak korekty tempa dla NTSC.
5. Brak ekranu tytułowego / game over z pełnym tekstem jak w JS.

## 7. Znane pułapki techniczne
- Mad-Pascal 1.7.9: brak stałych tablic rekordów z nazwanymi polami; `Inc/Dec` na `arr[i].pole` nie działa; `Move(src, Pointer(addr), n)` bez `^`, źródło jako `@arr[i]`.
- Nie nazywać unitów jak unity biblioteki MP (`pokey`, `crt`, `graph`…) — MP bierze swój `lib/` pierwszy.
- `STICK0`, `STRIG0` itp. deklarować przez `absolute`.
- ANTIC: dane jednej linii nie mogą przekroczyć granicy 4 KB → drugi LMS na `$A000`.
- Arytmetyka współrzędnych: `SmallInt`, nie `ShortInt` (x≥128).
- Indeks czcionki HUD: `Word`.
- BASIC trzeba wyłączyć (`PORTB` `$D301` bit 1), inaczej `$A000–$BFFF` to ROM → śmieci/CIM.
- atari800 640×480: viewport 336×240 w x 152–488, y 120–360 (dla weryfikatora zrzutów).

## 8. Rekomendowana kolejność dalszych prac
1. Snajperzy + wspinacze (najbardziej charakterystyczne mechaniki).
2. Odcinek `berlin_b` (ładowanie sekcji z ATR przez SIOV przy włączonym OS).
3. Bombowiec, spadochroniarze, ciężarówka.
4. Obrót lufy 32 kierunki + sprite'y wybuchów.
5. Strefy 2–4 + bossowie (Siege Dozer, Rocket Carrier, Assault Ship), ekran zwycięstwa.
6. NTSC, test na sprzęcie.

## 9. Ostatnie wyniki testów (v0.1.1-stage1, 2026-12-24)
| Test | Wynik |
| --- | --- |
| `make smoke` (lokalnie + CI run 51656050331) | PASS |
| atari800 lokalnie w VM (XEX start, XEX po sekwencji klawiszy, XEX po 20 s, ATR boot) | PASS — ruiny, Walker, piechota, celownik, HUD; PTS rośnie (000100→000200) |
| a8.aygun.me/a8/emu (XL/XE 64K PAL), `walker.xex` | Bootuje, gra działa 49 fps, bez crasha; tło przewija się po Z, SHD spada (wróg trafia). HEAT/PTS nie zmieniły się → SPACE z narzędzia przeglądarki prawdopodobnie nie dotarł jako klawisz trzymany — do sprawdzenia ręcznie |
| a8.aygun.me, `walker.atr` | NIE testowane (narzędzie przeglądarki nie pozwala wgrać pliku 360 KB) — ATR sprawdzony tylko w atari800 |
