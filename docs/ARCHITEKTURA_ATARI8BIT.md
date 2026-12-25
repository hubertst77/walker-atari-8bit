# Architektura portu natywnego Atari 8-bit (`.atr`)

Data: 2026-12-24  
Powiązane dokumenty: [ANALIZA_TECHNICZNA.md](file:///home/antigravity/docs/ANALIZA_TECHNICZNA.md), [PLAN_DZIALANIA.md](file:///home/antigravity/docs/PLAN_DZIALANIA.md)

---

## 1. Platforma docelowa

| Parametr | Bazowa konfiguracja | Opcjonalne rozszerzenie |
| --- | --- | --- |
| Komputer | **Atari 800XL / 65XE (64 KB RAM)** | Atari 130XE (128 KB RAM) — cache sekcji |
| System TV | **PAL (50 Hz)** (główny) + poprawki prędkości **NTSC (60 Hz)** | — |
| Nośnik | Bootowalny obraz **`.atr`** (własny lekki loader SIO, bez narzutu DOS!) | 180 KB (SS/DD) lub 360 KB (DS/DD) |
| Kontroler | `Z`/`X` (chód) + Joystick Port 1 (celownik + Fire) | Tryb 1-joystick / mysz ST |
| Toolchain | `ca65`/`ld65` (lub `mads`) + Python/Pillow (konwerter assetów) | `atari800` / Altirra do testów |

---

## 2. Układ ekranu (ANTIC Display List + DLI)

Cel: wierne odwzorowanie geometrii wersji JS (`160×180`) w natywnym trybie **ANTIC Mode E (`$0E`, 160×192, 4 kolory, 40 bajtów/linię)**:

```text
Linie 000..023  (24 linie) : Blank / margines górny (oszczędza cykle DMA + miejsce na kod)
Linie 024..167 (144 linie) : Pole gry — ANTIC Mode E (LMS + opcjonalnie HSCROL), 40 B/linię = 5 760 B
  ├─ 024..119 : Niebo + ruiny (DLI: ciemniejsza/chłodniejsza paleta strefy)
  └─ 120..167 : Ziemia / droga (DLI: wyraźna linia horyzontu GY + lepszy kontrast ciał/min)
Linie 168..169  (2 linie)  : Separator / DLI zmieniające paletę na HUD_PALETTE
Linie 170..193  (24 linie) : HUD — ANTIC Mode E, 40 B/linię = 960 B (dokładnie 160×24 px z JS!)
```

### Przydział kolorów w polu gry (Mode E + DLI)
| Rejestr | Pole gry (Berlin 1944) | HUD (stały) |
| --- | --- | --- |
| `COLBK` (tło, kolor 0) | `#000000` (czarny) | `#120a06` (ciemny brąz) |
| `COLPF0` (kolor 1) | ciemnoszary (ruiny / cień) | `#482419` (brąz) |
| `COLPF1` (kolor 2) | jasnoszary (ściany / korpus) | `#b06a42` (bursztyn/miedź) |
| `COLPF2` (kolor 3) | bardzo jasny (niebo / highlights) | `#f5e6c9` (kremowy tekst) |

Dla pozostałych stref (`LA 2019`, `EAST`, `WAR 2420`) ładujemy osobną tablicę 4 kolorów z palety Atari (`$00..$FF`) — dokładnie zgodnie z rampami z [ANALIZA_TECHNICZNA.md](file:///home/antigravity/docs/ANALIZA_TECHNICZNA.md).

### Przydział PMG (Player/Missile Graphics)
| Obiekt PMG | Zastosowanie | Dlaczego? |
| --- | --- | --- |
| **Player 0** | **Celownik (`CROSSHAIR`)** | Zawsze ostry, złoty/żółty (`COLPM0`), zero narzutu na bufor ekranu, nie niszczy tła! |
| **Player 1** | **Błysk lufy / trafienia / granat / bomba** | Akcent kolorystyczny niezależny od 4 kolorów Mode E. |
| **Player 2 + 3** | **Wyróżnienie Walkera (np. wizjer/sylwetka) albo bossa** | Lepsze odcięcie gracza od 4-kolorowego tła. |
| **Missiles 0..3** | **Pociski smugowe (tracers) gracza i wrogów** | Czerwone/jasne pociski widoczne na każdym tle, minimalny koszt CPU. |

---

## 3. Silnik graficzny i przewijanie tła

### 3.1. Przechowywanie panoramy
Oryginalna sekcja to `~1000` kolumn w siatce `160px`, ale w pamięci Mode E jedna linia `1000 px` to `250 bajtów`. Przy wysokości pola gry `144` linie:
- Surowa sekcja: `250 × 144 = 36 000 B` (za dużo dla nieskompresowanego bufora w 64 KB RAM jednocześnie z kodem i sprite'ami).

**Strategia rozwiązania (wybór do doprecyzowania w Fazie 2):**
1. **Wariant A (rekomendowany dla 64 KB RAM — wysoka jakość):** panorama zapisana w pionowych **kafelkach / pasach (np. 16×144 px lub 8×8 px)** z deduplikacją powtarzalnych bloków (np. niebo, ziemia, puste fragmenty). W połączeniu z lekką kompresją daje typowo **10–18 KB na sekcję** zamiast 36 KB.
2. **Wariant B (prostszy, dla 130XE):** cała surowa panorama w bankach rozszerzonej pamięci (`$4000–$7FFF`), 3 banki po 16 KB na sekcję.

### 3.2. Renderowanie obiektów (Soft-Sprites)
Ponieważ mamy **4 bajty = 16 px**? Nie — w Mode E **1 bajt = 4 piksele**:
- **Pre-shifted sprites:** dla często rysowanych, małych obiektów (piechota 5×10, spadochroniarze) trzymamy 4 wersje przesunięte o `0, 1, 2, 3` piksele w prawo + maskę przezroczystości. Zero przesuwania bitowego w pętli rysującej!
- **Bufor podwójny** (2 × `5 760 B` = `11 520 B`) **lub** pojedynczy ekran z listą brudnych prostokątów (`dirty rects`) przywracanych z bufora czystego tła.
  - Przy przewijaniu poziomym tylko gdy gracz idzie w lewo (`Z`), **najprostszy i najszybszy jest podwójny bufor** lub **kolumnowe przerysowanie tła + soft-sprites z kopii tła**.
- **Walker:** nie potrzebuje przesuwania co 1 px w klatkach chodu — rysujemy go w stałej pozycji względnej do ekranu (albo przesuwamy kamerę o `1` bajt = `4` px co kilka ticków), co drastycznie upraszcza blitting dużego robota (`~27×53` px).

---

## 4. Mapa pamięci RAM (64 KB)

### 4.0. FAKTYCZNA mapa w v0.2.1-stage1 (obowiązująca — zweryfikowana testem `tests/test_xex_memmap.py`)

```text
$0680 - $06FF : procedura DLI (kolory HUD)
$0700 - $07FF : bufor katalogu SIOV (WLK1)
$0800 - $0FF7 : ekran Buffer 1, wiersze 0–50 (LMS #1)
$1000 - $1E87 : ekran Buffer 1, wiersze 51–143 (LMS #2 — podwójne buforowanie bez migotania!)
$1E88 - $1F67 : listy dirty rectangles dla obu buforów
$2000 - $97FF : kod, assety i BSS Mad-Pascal
$9800 - $9FFF : PMG (celownik / pociski)
$A000 - $AFEF : ekran Buffer 0, wiersze 0–101 (LMS #1)
$B000 - $B68F : ekran Buffer 0, wiersze 102–143 (LMS #2 — ANTIC nie przekracza granicy 4 KB!)
$B800 - $BBBF : bitmapa HUD w Mode E (aktualizowana polami)
$BC00 - $BCB4 : Display List 0
$BCB5 - $BD69 : Display List 1
$BD6A - $BFA9 : tablica adresów wierszy obu buforów
$A000-$BFFF   : ROM BASIC WYŁĄCZONY przez PORTB ($D301) w bootloaderze i w programie
```

> [!NOTE]
> Poniższa sekcja 4.1 to pierwotny projekt (cc65/$4000). Pozostawiona historycznie — nie odpowiada kodowi.

### 4.1. Projekt pierwotny (historyczny)

```text
$0000 - $00FF : Zero Page (wskaźniki, zmienne krytyczne gry, rejestry audio, tmp blittera)
$0100 - $01FF : Stos 6502
$0200 - $02FF : Wektory OS (tylko podczas ładowania SIO, potem wolne przy wyłączonym OS)
$0400 - $07FF : Bufory systemu / tablice lookup (sin/cos, atan2, maski przesunięć)
$0800 - $3FFF : Kod gry + silnik sprite'ów + silnik POKEY + logika fal (~14 KB)
$4000 - $47FF : PMG Base (2 KB, wyrównane do 2 KB dla ANTIC!)
$4800 - $5FFF : Ekran bufor A (Mode E, 144×40 = 5 760 B + HUD 960 B ≈ 6.7 KB — lub $4800..$62FF)
$6300 - $7AFF : Ekran bufor B (tylko pole gry 5 760 B)
$7B00 - $7FFF : Display List + procedura DLI + VBI
$8000 - $BFFF : Dane aktywnej sekcji (skompresowana/kafelkowa panorama + dane fal + boss, ~16 KB)
$C000 - $CFFF : Sprite'y aktywnej strefy (Walker, działo, piechota, pojazdy — pod OS ROM? NIE dla $D000-$D7FF!)
$D000 - $D7FF : Rejestry sprzętowe GTIA/POKEY/PIA/ANTIC (NIETYKALNE!)
$D800 - $FFFF : Pod ROM OS: dodatkowe ~10 KB na stałe sprite'y Walkera/działa/efektów!
```

*Uwaga:* Podczas ładowania kolejnej sekcji z dyskietki `.atr` (przez `SIOV` `$E459`) na moment przywracamy ROM OS (`PORTB = $FF`), wczytujemy pakiet danych do `$8000–$BFFF`, po czym ponownie wyłączamy OS (`PORTB = $FE`) i uruchamiamy pętlę gry. **To sprawdzona, niezawodna technika ze sceny Atari 8-bit.**

---

## 5. Architektura audio (POKEY)

- Wywołanie silnika dźwięku raz na ramkę w przerwaniu **VBI** (`50 Hz PAL` / `60 Hz NTSC`).
- 4 kanały logiczne mapowane na sprzętowe `AUDF1–4 / AUDC1–4`:
  - **Kanał 0:** główny SFX (wybuchy, strzał Walkera — najwyższy priorytet).
  - **Kanał 1:** drugi głos SFX (thump basowy, uderzenia, przegrzanie, alarm bomby).
  - **Kanał 2:** broń wrogów (karabin, granat, rykoszet, działo).
  - **Kanał 3:** ambience (silnik ciężarówki, łopaty helikoptera, stukot pociągu).
- Dane każdego cue jako krótka tablica bajtów: `[czas_trwania, audf_start, audf_delta, audc_typ, vol_start, vol_decay]`. Łącznie wszystkie 14 efektów zajmie **< 400 bajtów**!

---

## 6. Format dyskietki `.atr` i loader

Nie potrzebujemy DOS-a (który zabiera pamięć i miejsce na dyskietce). Projektujemy **prosty, bootowalny obraz `.atr`**:
- **Rozmiar:** `180 KB` (SS/DD, 720 sektorów × 256 B) — wystarczający zapas na całą kampanię 4 stref (panoramy po kompresji/kafelkowaniu + sprite'y + bossowie + kod + muzyczka/SFX). W razie potrzeby bez problemu rozszerzymy do `360 KB` (DS/DD).
- **Sektor 1–3:** Boot loader Atari (wywołuje `SIOV`, wyświetla prosty ekran `LOADING WALKER...`, wczytuje główny silnik gry do RAM i skacze do adresu startowego).
- **Sektory danych:** prosta tablica katalogu w sektorze 4 (`offset_sektora`, `liczba_sektorów`, `adres_docelowy_RAM`) dla:
  1. Jądro gry + sprite'y bazowe (Walker, piechota, pojazdy).
  2. Strefa 0 (Berlin 1944 — sekcja A, sekcja B, pociąg).
  3. Strefa 1 (LA 2019 — sekcja A, sekcja B, Siege Dozer).
  4. Strefa 2 (Middle East — sekcja A, sekcja B, Rocket Carrier).
  5. Strefa 3 (War 2420 — sekcja A, sekcja B, Assault Ship + ekran zwycięstwa).

Taki układ jest maksymalnie **niezawodny na prawdziwym Atari** (z napędem 1050/XF551, SIO2SD, FujiNet, Ultimate Cart, SDrive-MAX).
