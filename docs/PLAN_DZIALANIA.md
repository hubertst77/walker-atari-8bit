# Plan działania — Walker Atari 8-bit (`.atr`)

Data: 2026-12-24  
Powiązane dokumenty: [ANALIZA_TECHNICZNA.md](file:///home/antigravity/docs/ANALIZA_TECHNICZNA.md), [ARCHITEKTURA_ATARI8BIT.md](file:///home/antigravity/docs/ARCHITEKTURA_ATARI8BIT.md)

---

## Podsumowanie faz

```mermaid
flowchart LR
    F0["Faza 0: Toolchain i repo"] --> F1["Faza 1: Pipeline assetów"]
    F1 --> F2["Faza 2: Szablon Display List + ATR"]
    F2 --> F3["Faza 3: Vertical Slice (Berlin)"]
    F3 --> F4["Faza 4: Pełna mechanika + Audio"]
    F4 --> F5["Faza 5: Strefy 2-4 + Bossowie"]
    F5 --> F6["Faza 6: Testy na sprzęcie i release"]
```

---

### Faza 0 — Przygotowanie środowiska i struktury projektu
**Cel:** powtarzalny build `.xex` i `.atr` jednym poleceniem (`make`).
- [ ] Zainstalować `cc65` (`ca65`, `ld65`) i `atari800` z `apt` (opcjonalnie dołożyć `mads`, jeśli zdecydujemy się na czysty ASM w składni MADS).
- [ ] Utworzyć strukturę katalogów:
  - `src/` — kod 6502 ASM / C (loader, video/DLI, sprites, physics, waves, pokey, hud)
  - `tools/` — skrypty Python (konwerter PNG → 2bpp, kafelkowanie panoram, kwantyzacja bossów, generator `.atr`)
  - `build/` — pliki pośrednie, `.xex`, `.atr`
- [ ] Przygotować `Makefile` i prosty test uruchamiający wynik w emulatorze `atari800`.

**Kryterium ukończenia:** zbudowanie pustego, bootowalnego obrazu `walker.atr`, który wyświetla ekran startowy w emulatorze.

---

### Faza 1 — Pipeline konwersji grafiki i danych
**Cel:** automatyczne przekształcenie zasobów z [walker_src/art](file:///home/antigravity/walker_src/art) do formatu binarnego Atari 2bpp.
- [ ] Napisać skrypt `tools/convert_sprites.py`:
  - przeskalować Walkera (`idle`, `walk 00..07`, `head 0..4`) oraz `walker-gun.png` (przycięte bbox + odbicie lustrzane) do 2bpp + maska;
  - wygenerować pre-shifted wersje (`0..3 px`) dla piechoty i spadochroniarzy;
  - zredukować do 3 kolorów + transparent: `aircraft-v2`, `bomber`, `supply`, `tower-v2`, `mine`, wraki oraz efekty (`explosion`, `muzzle`, `blood`).
- [ ] Napisać skrypt `tools/convert_bosses.py`:
  - wyciąć klatki z `zone-bosses.png` wg `crop`/`damagedCrop` z `game.js`, przeskalować do wymiarów Mode E i skwantyzować do 3 kolorów + transparent.
- [ ] Napisać skrypt `tools/convert_zones.py`:
  - przyciąć 8 panoram do `144` linii wysokości, skonwertować do 2bpp, wdrożyć deduplikację kafelków/kompresję i zmierzyć realny rozmiar każdej sekcji.
- [ ] Zapisać tabele `sin/cos`, `atan2`, `TRACERS` i `HUD_FONT` w formacie `.inc`/`.s`.

**Kryterium ukończenia:** pełny raport rozmiarów wszystkich skonwertowanych danych (potwierdzenie, że każda sekcja mieści się w limicie RAM i cały pakiet mieści się w `.atr`).

---

### Faza 2 — Szkielet wideo, wejścia i bootowalny `.atr`
**Cel:** stabilny obraz na ekranie i działający loader dyskowy.
- [ ] Zaimplementować **Display List** dla ANTIC Mode E (144 linii gry + 24 linie HUD).
- [ ] Dodać **DLI** (podział kolorów niebo / ziemia / HUD) i **VBI** (zegar klatek, odczyt wejścia, liczniki).
- [ ] Skonfigurować **PMG** (`P0` = celownik, `M0–M3` = pociski smugowe).
- [ ] Napisać obsługę wejścia: `Z`/`X` (ruch) + Joystick Port 1 (celownik + Fire) + pauza.
- [ ] Napisać generator `tools/make_atr.py` i boot-loader SIO (wykorzystujący `SIOV`) ładujący plik silnika gry z `.atr`.

**Kryterium ukończenia:** celownik płynnie lata po ekranie, HUD renderuje się poprawnie w 4 kolorach, `.atr` bootuje czysto.

---

### Faza 3 — Vertical Slice: Berlin 1944 (grywalny prototyp)
**Cel:** potwierdzić wydajność silnika sprite'ów i grywalność na docelowym sprzęcie.
- [ ] Wyświetlić i przewijać panoramę `berlin-route-mono` w tle.
- [ ] Zaimplementować renderowanie i animację Walkera (chód, bob głowy, obrót działa 32 kierunki).
- [ ] Dodać strzelanie z celem zablokowanym w momencie wystrzału, przegrzewaniem (`HEAT`) i smugaczami na `M0–M3`.
- [ ] Dodać podstawową piechotę (ruch, strzał, śmierć, rozdeptanie przez Walkera).
- [ ] Zmierzony czas wykonania ramki i reakcja sterowania podczas typowej i intensywnej walki (praktyczny kierunek około 20 FPS; nie jest to sztywny wymóg).

**Kryterium ukończenia:** można chodzić, celować, strzelać i eliminować wrogów w Berlinie 1944 w obrazie `.atr`.

---

### Faza 4 — Pełna mechanika i dźwięk POKEY
**Cel:** komplet funkcji z `game.js` w ramach strefy 1 (Berlin 1944).
- [ ] Dodać pozostałych przeciwników: czołg, ciężarówka (z desantem), wieżyczka, samolot + spadochroniarze, helikopter, bombowiec, miny, snajperzy, wspinacze + bomba czasowa, skrzynie z zaopatrzeniem.
- [ ] Zaimplementować pełny system fal (`WAVE_POINTS`, `advanceLimit()`), licznik combo i wynik (`PTS`).
- [ ] Dodać **pociąg pancerny** (5 wagonów, wieżyczki, wraki, finałowe eksplozje).
- [ ] Zaimplementować **silnik POKEY** (wszystkie 14 cue SFX z priorytetami + ambience pojazdów).
- [ ] Zaimplementować ładowanie sekcji 2 (`berlin-route2-mono`) z `.atr` po ukończeniu sekcji 1.

**Kryterium ukończenia:** pełna, możliwa do przejścia od początku do końca strefa 1 (`BERLIN 1944`) z dźwiękiem POKEY.

---

### Faza 5 — Strefy 2–4, bossowie i ekran zwycięstwa
**Cel:** kompletna kampania jak w `walker_itch_v7.zip`.
- [ ] Dodać dane i palety dla `LOS ANGELES 2019`, `MIDDLE EAST`, `WAR 2420` (z unikalnymi kolorami uniformów i pozycjami snajperów).
- [ ] Zaimplementować 3 bossów (`SIEGE DOZER`, `ROCKET CARRIER`, `ASSAULT SHIP`) z ich logiką ruchu, salw i hitboxów wielokątnych/uproszczonych.
- [ ] Zaimplementować ekran tytułowy (start, wybór sterowania/testów), `GAME OVER` i ekran końcowy `MISSION COMPLETE` (`drawVictory()`).
- [ ] Spakować wszystkie sekcje do finalnego obrazu `walker.atr` (180 KB lub 360 KB).

**Kryterium ukończenia:** cała 4-strefowa kampania możliwa do ukończenia bez restartu komputera.

---

### Faza 6 — Weryfikacja na prawdziwym Atari i wydanie
- [ ] Testy PAL (50 Hz) i NTSC (60 Hz) w emulatorach (`atari800` / Altirra) — korekta prędkości i kolorów (palety NTSC/PAL mają inne przesunięcie barw!).
- [ ] Test na prawdziwym sprzęcie (SIO2SD / FujiNet / stacja dysków) — weryfikacja bootloadera, timingów DLI, głośności POKEY i stabilności pamięci.
- [ ] Opublikowanie gotowego `.atr` + krótkiej instrukcji uruchomienia i sterowania.

---

## Decyzje do potwierdzenia przed startem Fazy 0

1. **Docelowa pamięć:** czy celujemy przede wszystkim w **Atari 800XL/65XE (64 KB RAM)** z ładowaniem sekcji z `.atr`, czy zakładamy minimum **130XE (128 KB RAM)**?
2. **Język implementacji:** czysty **6502 Assembler (`ca65` / `mads`)** dla maksymalnej wydajności, czy **hybryda C (`cc65`) na logikę fal/UI + ASM na blitter/DLI/POKEY**?
3. **Format `.atr`:** **180 KB (SS/DD)** jako standardowy obraz dla SIO2SD/FujiNet, czy walczymy o **130 KB (SS/ED)** pod klasyczne stacje 1050?
4. **Sterowanie:** klasyczne **`Z`/`X` + Joystick**, czy priorytet ma pełna obsługa jednego **Joysticka**?
