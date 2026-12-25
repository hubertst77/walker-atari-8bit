# Analiza techniczna — Walker (`walker_itch_v7.zip`)

Data analizy: 2026-12-24  
Źródło: [walker_itch_v7.zip](file:///home/antigravity/upload/ee236365-e71d-4409-ab61-d1dc36e66817/walker_itch_v7.zip) (rozpakowane do [walker_src](file:///home/antigravity/walker_src))

---

## 1. Streszczenie wykonawcze

Dołączony pakiet to przeglądarkowy prototyp gry **Walker** (build v7 z 2026-11-22) w HTML5/Canvas/JavaScript, który **już od podstaw został zaprojektowany pod parametry Atari 8-bit**:

- Logiczna siatka graficzna wynosi `160 × 180` px (`PIXEL_X = 960 / 160 = 6`, `PIXEL_Y = 3`), co bezpośrednio odpowiada trybowi **ANTIC Mode E (BASIC Graphics 15: 160×192, 4 kolory, 2 bpp)**.
- Pasek HUD ma rozmiar `160 × 24` px i używa ściśle **4-kolorowej palety** (`HUD_PALETTE`).
- Wszystkie 8 panoram tła (4 strefy × 2 sekcje) ma **dokładnie 4 unikalne kolory**, mimo że pliki `zones/*.png` mają w nagłówku tablicę 256 wpisów.
- Większość sprite'ów (Walker, wieżyczka/działo, piechota, spadochroniarze, ciężarówka, helikopter, wagony pociągu w całości, bomba) ma **dokładnie 3 kolory nieprzezroczyste + przezroczystość**.
- Moduł [sound.js](file:///home/antigravity/walker_src/sound.js) wprost naśladuje **POKEY** (fale prostokątne, szum taktowany 15-bitowym LFSR, 4-bitowa obwiednia głośności `0..15`).

**Wniosek:** Projekt jest bardzo dobrym punktem wyjścia do natywnego portu na Atari 8-bit (6502 + ANTIC/GTIA/POKEY) uruchamianego z obrazu dyskietki **`.atr`** na prawdziwym sprzęcie. Nie jest to jednak bezpośrednia konwersja kodu JS — wymaga przepisania logiki i silnika renderującego na **6502 Assembler (lub C + ASM w cc65)** oraz konwersji assetów do formatu binarnego 2bpp i obrazów strefowych na dyskietce.

---

## 2. Struktura projektu źródłowego

| Plik | Rozmiar | Rola |
| --- | ---: | --- |
| [index.html](file:///home/antigravity/walker_src/index.html) | 473 B | Host HTML, canvas `960×540` |
| [game.js](file:///home/antigravity/walker_src/game.js) | 71 959 B (1845 linii) | Cała logika gry, fale, bossowie, kolizje, renderowanie, HUD |
| [sound.js](file:///home/antigravity/walker_src/sound.js) | 4 632 B (112 linii) | Syntezator SFX i pętli otoczenia inspirowany POKEY |
| [VERSION.txt](file:///home/antigravity/walker_src/VERSION.txt) | ~800 B | Opis zmian v7 i skróty testowe |
| [tests/regression.js](file:///home/antigravity/walker_src/tests/regression.js) | 223 linie | Testy regresyjne kampanii (wszystkie przechodzą w Node) |
| `art/` | ~1,5 MB | Wszystkie grafiki PNG (120+ plików) |

Uruchomienie [tests/run.sh](file:///home/antigravity/walker_src/tests/run.sh) kończy się sukcesem (`Campaign completed with seed 17/31/93/177`, weryfikacja pozycji snajperów, uniformów, min, pociągu, bossów i strzałów).

---

## 3. Mechanika gry i zakres kampanii

### 3.1. Strefy i progresja
Gra zawiera **4 strefy**, każda podzielona na **2 sekcje (`leg 0` i `leg 1`)** o długości logicznej `WORLD = 6000` (czyli `~1000` pikseli w siatce 160px). Łącznie **8 fal na strefę** (4 na sekcję) + **boss na końcu sekcji 2**:

| Strefa | Nazwa | Panoramy tła | Boss końcowy |
| :---: | --- | --- | --- |
| 0 | `BERLIN 1944` | `berlin-route-mono` (1012×192), `berlin-route2-mono` (840×192) | **Pociąg pancerny** (5 wagonów, 3 uzbrojone, łączne HP: 43) |
| 1 | `LOS ANGELES 2019` | `zones/la-a`, `zones/la-b` (1000×192) | **SIEGE DOZER** (HP: 25, strzał pojedynczy) |
| 2 | `MIDDLE EAST` | `zones/me-a`, `zones/me-b` (1000×192) | **ROCKET CARRIER** (HP: 28, salwa 2 pocisków z przerwą) |
| 3 | `WAR 2420` | `zones/war-a`, `zones/war-b` (1000×192) | **ASSAULT SHIP** (HP: 34, latający w X/Y, salwa 2 pocisków) |

### 3.2. Sterowanie i logika gracza
- **Ruch Walkera (lewo/prawo):** `Z` / `X` (przewijanie świata wyłącznie w lewo; ograniczone przez `advanceLimit()`).
- **Celowanie:** strzałki (`ArrowLeft/Right/Up/Down`) — celownik `CROSSHAIR` poruszany w granicach `x ∈ [0..160]`, `y ∈ [0..136]`.
- **Strzał:** `Space` — szybki ogień z przegrzewaniem (`heat`, próg `100`, chłodzenie do `30` po przegrzaniu).
- **Ważna cecha v7:** pocisk gracza ma zapamiętane współrzędne ekranowe celu w momencie strzału i tam się kończy (nawet gdy kamera się przesuwa).
- **Walka wręcz / deptanie:** idący Walker rozdeptuje piechotę w zasięgu stóp (`footReach`).
- **Wspinacze (climbers):** wchodzą na plecy Walkera; gracz musi naprzemiennie naciskać `Z`/`X` (2 potrząśnięcia) albo ich zestrzelić, zanim podłożą bombę (`78` klatek do wybuchu).
- **Skróty testowe w JS:** `1–4` wybór strefy, `7–0` skok do bossa, `Enter` nieśmiertelność podczas gry / restart po końcu, `P` pauza, `M` wyciszenie.

**Uwaga dla portu na Atari 8-bit:** klawiatura + joystick to naturalny duet. Rekomendowany układ docelowy:
- **Joystick 1 (port 1):** ruch celownika + `FIRE` = strzał, **lub**
- **Joystick 1 + klawiatura (`Z`/`X`):** klasyczny układ z oryginału (lewa ręka `Z`/`X` = chód Walkera, prawa ręka joystick = celowanie i strzał). Można też dodać **tryb jednego joysticka** lub **mysz ST/Amiga** (jeśli sprzęt docelowy ją ma) jako opcję.

### 3.3. Typy przeciwników i obiektów
- **Piechota** (2/3 grenadierzy, 1/3 strzelcy) + animacje śmierci (`kneel`, `fall`, `down`) + 3 warianty zwłok + plamy krwi.
- **Snajperzy** na stałych współrzędnych w oknach ruin (`BERLIN_WAVES` i `ZONE_SNIPER_POSTS`).
- **Wspinacze (climbers)** z liną i bombą czasową.
- **Ciężarówki** (wysadzają po 6 żołnierzy w określonym punkcie ekranu).
- **Czołgi** (strzelają pociskami wybuchowymi `shell`).
- **Wieżyczki (`tower`)** (stałe umocnienia, HP 6, blokują marsz aż do podejścia/zniszczenia).
- **Samoloty** (zrzucają spadochroniarzy) i **spadochroniarze** (po wylądowaniu zmieniają się w piechotę).
- **Helikoptery** (zawisają i strzelają; po zestrzeleniu wrak spada z obrotem).
- **Bombowce** (zrzucają bomby z powietrza).
- **Miny** (wybuchają po wejściu Walkera lub trafieniu).
- **Skrzynie z zaopatrzeniem** (opadają na spadochronie; +40 Shield, zerowanie przegrzania, +100 pkt).
- **Efekty:** pociski smugowe (`TRACERS`, 16 kierunków × 2 długości), kurz, odłamki, wybuchy (6 klatek), płomień lufy (3 klatki), leje (`scorch`).

### 3.4. Zależność od czasu i fizyki
- Pętla gry pracuje na stałym kroku `STEP_MS = 1000 / 60` (**60 Hz NTSC**).
- Na Atari **PAL (50 Hz)** trzeba będzie skalować prędkości o `6/5` (np. stały akumulator ticków albo dostrojone prędkości w liczbach stałoprzecinkowych **8.8 / 8.4**), aby tempo gry było zbliżone do wersji JS.
- Kod JS używa `Math.hypot`, `Math.atan2`, `Math.sin` i liczb zmiennoprzecinkowych — na 6502 zastąpimy to **tablicami look-up (sin/cos, atan2, wektory pocisków)** i arytmetyką **stałoprzecinkową 16-bit**.

---

## 4. Inwentaryzacja zasobów graficznych i budżet 2bpp

Poniżej zestawienie rzeczywistych wymiarów PNG, liczby unikalnych kolorów oraz surowego rozmiaru w formacie **Atari 2bpp (4 piksele na bajt)** *przed kompresją*.

### 4.1. Panoramy tła (gotowe 4 kolory!)

| Plik | Wymiar PNG | Unikalne kolory | Paleta RGB | Surowe 2bpp (pełne 192 linii) | Po przycięciu do 144 linii |
| --- | :---: | :---: | --- | ---: | ---: |
| `berlin-route-mono.png` | 1012×192 | 4 | `#000/#444/#888/#ccc` | 48 576 B | 36 432 B |
| `berlin-route2-mono.png` | 840×192 | 4 | `#000/#444/#888/#ccc` | 40 320 B | 30 240 B |
| `zones/la-a.png` | 1000×192 | 4 | `#0c060d/#45254a/#8a4a95/#d070e0` | 48 000 B | 36 000 B |
| `zones/la-b.png` | 1000×192 | 4 | `#0c060d/#45254a/#8a4a95/#d070e0` | 48 000 B | 36 000 B |
| `zones/me-a.png` | 1000×192 | 4 | `#0d0903/#4d3515/#9a6a2a/#e8a040` | 48 000 B | 36 000 B |
| `zones/me-b.png` | 1000×192 | 4 | `#0d0903/#4d3515/#9a6a2a/#e8a040` | 48 000 B | 36 000 B |
| `zones/war-a.png` | 1000×192 | 4 | `#040c0b/#18453d/#308a7a/#48d0b8` | 48 000 B | 36 000 B |
| `zones/war-b.png` | 1000×192 | 4 | `#040c0b/#18453d/#308a7a/#48d0b8` | 48 000 B | 36 000 B |
| **Łącznie** | | | | **368,1 KB** | **276,1 KB** |

**Wniosek:** Całość panoram **nie mieści się jednocześnie w 64 KB ani 128 KB RAM**, ale **jedna sekcja (~30–36 KB surowo, a po kompresji ZX0/RLE lub podziale na kafelki/kolumny jeszcze mniej!)** mieści się swobodnie w pamięci i może być ładowana z dyskietki `.atr` przed rozpoczęciem sekcji lub strumieniowo.

### 4.2. Sprite'y gotowe do konwersji (ściśle 3 kolory + przezroczystość)

| Zasób | Rozmiar klatki | Klatki | Surowe 2bpp | Uwagi |
| --- | :---: | :---: | ---: | --- |
| Walker korpus (`idle` + `walk`) | 40×68 (w JS rysowane jako ~27×53!) | 9 | 6 120 B | Po przeskalowaniu do natywnego 27×53 będzie jeszcze mniejsze (~3,4 KB)! |
| Walker głowa (`head-0..4`) | 48×48 | 5 | 2 880 B | Lewo/prawo przez odbicie lustrzane (flip). |
| Walker działo (`walker-gun.png`) | 52×52 | 32 (8×4) | 21 632 B | **Kluczowa optymalizacja:** przycięcie do ciasnego bbox + odbicie lustrzane (tylko 16 kierunków) zmniejszy rozmiar do ~4–6 KB! |
| Pociąg pancerny (intact) | 24–36 × 14–18 | 5 | 653 B | Bardzo kompaktowe. |
| Czołg (`tank/00`) | 36×16 | 1 | 144 B | |
| Ciężarówka (`truck/00` + `wreck`) | 28×16 / 28×9 | 2 | 175 B | |
| Helikopter (`helicopter-v2` + `wreck`) | 40×20 / 32×11 | 5 | 888 B | |
| Piechota (`infantry/00..04`) | 5×10 | 5 | 100 B | 4 zestawy uniformów różnią się *wyłącznie paletą*! |
| Spadochroniarz (`paratrooper/00..03`) | 10×25 | 4 | 300 B | Jak wyżej — nie trzeba duplikować bitmap. |
| Śmierć + zwłoki | 6–9 × 8–11 | 6 | 150 B | Jak wyżej. |
| Bomba (`bomb.png`) | 5×10 | 1 | 20 B | |

### 4.3. Zasoby wymagające redukcji kolorów / przeskalowania

| Zasób | Rozmiar | Kolory nieprzezroczyste | Wymagana akcja |
| --- | :---: | :---: | --- |
| `enemies/zone-bosses.png` | 1881×836 RGBA (1,16 MB!) | 151 364 | Przyciąć wg `crop`/`damagedCrop` z `ZONE_BOSSES`, przeskalować do rozmiaru docelowego Mode E (np. 42×41, 46×53, 54×57) i skwantyzować do 3 kolorów + transparent. Po konwersji: **~3–4 KB łącznie** za wszystkie 3 bossy! |
| `enemies/aircraft-v2/00..01` | 48×20 | 4 | Redukcja z 4 → 3 kolory. |
| `enemies/bomber/00..01` | 60×24 | 4 | Redukcja z 4 → 3 kolory. |
| `enemies/supply.png` | 18×24 | 4 | Redukcja z 4 → 3 kolory. |
| `enemies/mine-0..1` | 11×5 | 5 | Redukcja z 5 → 3 kolory (lub PMG). |
| `enemies/tower-v2` + `wreck` | 26×38 | 5–6 | Redukcja do 3 kolorów. |
| `enemies/tank-wreck`, `train/*-wreck` | 24–36 × 14–18 | 5 | Redukcja do 3 kolorów. |
| `enemies/blood/*` | 12–15 × 8–14 | 22+ | Przeskalowanie + kwantyzacja (albo rysowanie 1 kolorem + mała plama). |
| `effects/explosion/*`, `muzzle/*`, `variants/*` | 25–80 px | setki | Przeskalowanie do siatki Mode E i kwantyzacja do 3 kolorów + transparent (albo proceduralne animacje błysków z wykorzystaniem rejestrów kolorów/PMG). |

---

## 5. Analiza audio (`sound.js` → POKEY)

Wszystkie **14 efektów** w [sound.js](file:///home/antigravity/walker_src/sound.js) składa się z prostych prymitywów: fala prostokątna (`square`) lub szum LFSR (`noise`) z liniowo-wykładniczym przemiatanym okresem i 4-bitową obwiednią głośności:

| Cue | Składniki | Mapowanie na POKEY |
| --- | --- | --- |
| `step` | 2× square + 1× noise | 2 kanały (niski thump + krótki szum) |
| `gun` | 3× noise (seria) + 1× square | 2 kanały (seria AUDC1=$8x + thump AUDC2=$Ax) |
| `blast` | 2× noise + 1× square | 2 kanały z priorytetem (najwyższy priorytet SFX) |
| `soldier` | 2× square + 1× noise | 1 kanał (szybki sweep) |
| `ricochet` | 1× noise | 1 kanał |
| `hit` | 1× square + 1× noise | 2 kanały |
| `overheat` | 2× square (dwuton) | 1 kanał |
| `charge` | 2× square (narastający) | 1 kanał |
| `grenade` | 1× square + 1× noise | 1 kanał |
| `rifle` | 1× noise | 1 kanał |
| `cannon` | 1× noise + 1× square | 2 kanały |
| `truck` (loop) | tone + noise | 1 kanał tła (niski priorytet) |
| `helicopter` (loop) | tone + noise | 1 kanał tła (pulsujący AUDC) |
| `train` (loop) | tone + noise | 1 kanał tła (rytmiczny stukot) |

**Wniosek:** 4 kanały POKEY w zupełności wystarczą! Wystarczy prosty **menedżer priorytetów SFX** (wybuchy/strzał gracza > trafienie/alarm > broń wrogów > ambience).

---

## 6. Środowisko narzędziowe w VM

Sprawdzenie bieżącej maszyny:
- `python3` + **Pillow (`PIL`)** — zainstalowane (gotowe do budowy pipeline'u konwersji PNG → 2bpp / maski / tablice `.bin`).
- `node` — zainstalowane (działają istniejące testy regresyjne).
- `cc65` (`2.19-1`) i `atari800` (`5.0.0`) — **dostępne w `apt`**, jeszcze niezainstalowane.
- `mads` / `dir2atr` — nie ma w systemowym repo; możemy zainstalować/skompilować w kolejnym kroku albo generować obraz `.atr` własnym lekkim skryptem w Pythonie (format nagłówka ATR to tylko 16 bajtów + sektory DOS 2.0 / 2.5 lub własny boot-loader bez narzutu DOS!).

---

## 7. Główne wyzwania i ryzyka

1. **Rozmiar obrazu dyskietki `.atr`:**
   - Standardowy dysk SS/SD (90 KB) **nie wystarczy** na wszystkie 4 strefy z oryginalnymi panoramami (po 30–36 KB surowo na sekcję).
   - **SS/ED (130 KB, 1040 sektorów × 128 B)** — ciasno, wymagałby silnej kompresji ZX0 lub uproszczenia teł.
   - **SS/DD (180 KB, 720 sektorów × 256 B)** lub **DS/DD (360 KB)** / **bootowalny dysk niestandardowy (np. 360 KB–720 KB)**: idealny komfort dla wszystkich 8 panoram + bossów + audio, w pełni kompatybilny ze współczesnymi loaderami (SIO2SD, FujiNet, Ultimate Cart, Altirra, Atari800).
   - *Rekomendacja:* docelowo **SS/ED (130 KB)** lub **DD (180 KB)** dla 1 strefy na dysk albo **DS/DD (360 KB)** jako jeden kompletny dysk z całą grą!
2. **Limit 4 kolorów w ANTIC Mode E vs czytelność:**
   - Tła mają już 4 kolory, ale na ekranie trzeba wyraźnie odróżnić **Walkera, pociski, celownik i wrogów**.
   - Rozwiązanie: stonowana paleta tła (np. ciemniejszy zakres luminancji 0–6) + **PMG dla celownika (`P0`), pocisków (`M0–M3`), ognia lufy / błysków trafień (`P1–P3`)** oraz ewentualne **DLI** zmieniające rejestry `COLPF*` pomiędzy strefą nieba, ziemi i HUD-u.
3. **Wydajność renderowania soft-sprite'ów na 6502 (1.79 MHz):**
   - Walker + działo + 8–12 żołnierzy + pojazdy + wybuchy to sporo bajtów do blittingu w każdej ramce.
   - Konieczne: **podwójne buforowanie ekranu** (2 × ~6 KB w RAM) **lub** precyzyjny **restore background (dirty rectangles)** z czystego bufora panoramy (który i tak musimy trzymać w pamięci przy przewijaniu!).
   - Przy około 50 Hz PAL tempo i regularność rozgrywki zależą od obciążenia. Około 20 FPS jest praktycznym kierunkiem dla tej gry, a nie sztywnym standardem Atari; należy też mierzyć reakcję sterowania i zagęszczone sceny.
4. **Pamięć RAM (64 KB vs 128 KB):**
   - Wariant **Atari 65XE / 800XL (64 KB RAM)**: wymaga wyłączenia ROM OS (pod `$C000–$FFFF` zyskujemy dodatkowe ~14 KB RAM) + ładowania sekcji z `.atr`. Budżet bardzo napięty, ale wykonalny!
   - Wariant **Atari 130XE (128 KB RAM)**: dodatkowe **4 banki po 16 KB (`$4000–$7FFF`)** pozwalają trzymać w RAM całą bieżącą panoramę (obie sekcje lub szybkie przewijanie bez przycinek), sprite'y i oba bufory ekranu jednocześnie.
   - **Rekomendacja:** zaprojektować silnik pod **64 KB RAM** jako bezpieczną bazę (działa na każdym 800XL/65XE/130XE!), a bankowanie 130XE potraktować jako opcjonalne przyspieszenie/cache.
