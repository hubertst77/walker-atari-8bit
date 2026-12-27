# WALKER • Maszyny i bossowie

Dla Claude. Baza gr15.37, 963c2f0. W codex_sprites.py jest 26 rysunków w rozdzielczości gry. Zastępują dotychczasowe klatki w tych samych wymiarach. Palety, współrzędne strzałów, hitboxy, kolejność wagonów i czasy animacji pozostają w grze.

| Klucze S | Rozmiar | Zmiana |
|---|---|---|
| HELI_0…3, HELI_B_0…3 | 16×12 | Dwie fazy wirników, ciemne szyby, wyraźniejsze podwozie. |
| TANK, TANK_1…3 | 16×12 | Wizjery, linia pod wieżą i płyty pancerza. |
| TANK_FIRE, TANK_FIRE_1…3 | 16×6 | Górna połowa po strzale z cofniętą lufą. |
| TANK_TRACKS, TANK_TRACKS_1…3 | 16×3 | Druga faza gąsienic, wspólna maska. |
| TRAIN_0…2 | 20×24 | Działo, wagon ze wzmocnionymi drzwiami i parowóz z dużymi kołami. Układ 0,1,0,1,2. |
| BOSS_DOZER | 48×32 | Szczeliny obserwacyjne, kratki, żebrowany lemiesz. |
| BOSS_CARRIER | 40×36 | Dwie prowadnice, podzielona szyba i piasty. |
| BOSS_SHIP | 48×32 | Ciemna osłona kabiny, iluminatory i trzy dysze. |

## Integracja w tools/gr15.py

1. Tuż po utworzeniu CODEX, przed TRAIN, wczytaj dodatkowy słownik.

```python
machines_art = ast.literal_eval((ART / 'codex/maszyny/codex_sprites.py').read_text().split('S = ', 1)[1])
CODEX.update(machines_art)
```

2. Po definicji HAND ustaw `HAND['TANK'] = CODEX['TANK']`. Berlin korzysta z HAND. Pozostałe trzy czołgi, cztery błyski i cztery pary gąsienic pobierze obecny generator.
3. **Uwaga na HELI_1.** W CODEX to Los Angeles, w słowniku zwracanym przez sprites() to drugi wirnik Berlina. W sprites() zastąp inicjalizację dwóch śmigłowców z small() następującą pętlą. Zachowaj dalsze wypełnianie s.

```python
s = {}
for i, key in enumerate(('HELI_0', 'HELI_B_0')):
    name = f'HELI_{i}'
    s[name], SOLID[name] = by_hand(CODEX[key])
```

4. W air_shapes() usuń podstawianie `SOLID['helicopter-v2/00.png']` i `SOLID['helicopter-v2/02.png']`. Teraz machine() zwraca prawidłowe solid również dla Berlina. Zachowaj asercję `assert (tint(q, solid, 2) == bits).all()` dla drugiej fazy. Oba wirniki muszą dać identyczne PMG. W próbie skrypt sprawdz.py podstawia maski także pod dawne klucze PNG dla zgodności z gr15.37.
5. Uruchom generator gr15.py oraz pełną budowę ATR/XEX. Odśwież stage1_assets.inc, high_ram.bin, train.bin i campaign.bin. Pozostaw boss_sprite() z rozjaśnianiem i korekcją szyb. Wygeneruj boss_holes() z nowego pancerza. W War 2420 sprawdź nakładanie dysz z opcjonalnymi JET z paczki efekty. Tutaj dysze są częścią statycznego kadłuba.

## Sprawdzenie

Z korzenia repo, Python z NumPy i Pillow. Przed integracją uruchom `python3 -B art/codex/maszyny/sprawdz.py`. Po regeneracji dodaj `--bin`, aby sprawdzić dane maszyn, masek, błysków, otworów, PMG i pociągu w plikach binarnych. Skrypt nie zapisuje plików. Jest przeznaczony dla formatu gr15.37.

W oddzielnej kopii wygenerowano próbny build. Każda strefa ma 13 056 B, XEX 39 680 B jak w bazie. Porównania to zrzuty Atari800 XL PAL z walker-test.atr. Lewa strona przedstawia gr15.37, prawa podmianę grafik. Monitor ustawił pozycje i zatrzymał aktualizację gry. HUD i skład fal są testowe.

- [Śmigłowce i czołgi](maszyny.png)
- [Drugi wirnik, gąsienice i odrzut](strzal.png)
- [Pociąg i bossowie](bossowie.png)
- [Kadry w skali emulatora](gra.png)

Po integracji sprawdź w ruchu wejście pociągu od lewej, odłączanie wagonów, cztery otwory po trafieniach, błysk z każdej lufy oraz przejście War → Berlin. Pełnej kampanii, wydajności i rzeczywistego sprzętu nie sprawdzono.

W próbnej wersji przeszły test_emu_zones, test_emu_renderer, test_emu_restore i test_emu_pmg. Pełny test_emu_headless zgłasza fałszywy alarm o ekranie systemowym. W pierwszym kadrze ATR błękit zajmuje 33,26% badanego fragmentu Berlina przy progu 25%. PNG z bazowego ATR i po zmianach są identyczne bajt w bajt. W osobnym przebiegu bez analizy koloru przeszły start, ruch i strzał ATR/XEX, a uzyskane zrzuty posłużyły do testu PMG. Propozycja dla Claude — w verify_emu_screenshots.py wykrywać jednolite niebieskie tło także na podstawie liczby odcieni i obecności HUD.
