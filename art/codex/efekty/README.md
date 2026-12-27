# WALKER • instrukcja dla Claude’a • GR15.37

Baza `963c2f0`, Atari 800XL/65XE 64 KB PAL. Zestaw jest propozycją do integracji. Pracuj w swojej kopii silnika. Zachowaj palety, robot, tła i sterowanie. Najpierw zbuduj wersję bazową i zapisz mapę pamięci i pomiar czasu klatek. Po każdym etapie porównaj te same sceny. Nie zakładaj wolnego miejsca na podstawie changelogu starszego wydania.

## 1. Pierwszy build • wymiana danych

W `tools/gr15.py` zaraz po wczytaniu CODEX odczytaj drugi słownik tak samo jak pierwszy. Zostaw oryginalny katalog rysunków jako bazę.

```python
FX = ast.literal_eval((ART / 'codex/efekty/codex_sprites.py').read_text().split('S = ', 1)[1])
for key in ('TRUCK_3', 'TRUCK_WHEELS_3', *(f'EXPLOSION_{i}' for i in range(6))):
    CODEX[key] = FX[key]
```

Przy tworzeniu SPR_DRONE w generatorze użyj `by_hand(FX['DRONE'])`. W `air_shapes(n)` dla drona użyj `tint(*by_hand(FX['DRONE'] if n == 3 else DRONE), 2)`. Zachowaj stare przypisanie DRONE na potrzeby wcześniejszych stref. Dron pojawia się wyłącznie w War. Sprawdź spójność maski oraz barw po przejściu przez granicę PMG. Nie importuj całego FX do CODEX.

- EXPLOSION_0…5, 12×12. Błysk, kula ognia, pęknięcie, rozpadający się pierścień, odłamki, dym. Zachowaj istniejące maski generowane z nowych klatek przez keyline dla 0–2 i q > 0 dla 3–5. Po 36 B na fazę i tyle samo na maskę. Łącznie 216 + 216 B oraz istniejące 216 B dla ulicy. Zostaw 12 taktów logiki i obecny dobór rdzenia M2/M3.
- TRUCK_3, 24×12. Trzy dysze i cień na jezdni. TRUCK_WHEELS_3, 24×3, zastępuje dolne linie. Identyczny obrys pozwala użyć obecnej różnicy XOR w vehicles(3). Sprawdź, czy napęd pulsuje też na postoju. Jeśli zatrzymuje się wraz z ruchem, w War wybieraj fazę zegarem. Zachowaj wysokość i kolizję.
- DRONE, 16×7. Podmiana 28 B danych i 28 B maski. Nie zmieniaj kolejności AIR. W tym kroku bez zmiany ataku.

## 2. Większa detonacja pojazdu

W src/walker.pas zachowaj MAX_EXP = 3. W HitMachines oznacz zniszczenie czołgu lub ciężarówki (k = 3, 4, 5). W Destroyed zostaw punktację, SoldierDown, Duck, drgania, dźwięk i losowanie płonącego żołnierza tylko przy głównym trafieniu. Odłamki są już narysowane. Nie dodawaj osobnych pocisków.

Proponowany rytm w taktach logiki od trafienia, względem ex, ey, w pikselach GR.15 i liniach:

| Takt | Środek | Warunek |
|---|---|---|
| 0 | ex, ey | zwykłe SpawnExplosion, pierwszeństwo |
| 4 | ex − 8, ey − 5 | wolne miejsce |
| 8 | ex + 8, ey − 3 | wolne miejsce |

Wykorzystaj expAct = 2 dla głównego efektu po udanym przydziale, o ile wszystkie odczyty traktują dowolną niezerową wartość jako aktywną. W TickExplosions po dekrementacji przy 8 i 4 zleć wyłącznie SpawnExplosion z expAct = 1. Odzyskaj środek jako expX + 4, expY + 6. Wykonaj przydział po pętli, aby nowej fazy nie skrócić. Przy dwóch żądaniach w tym samym takcie można pominąć drugie. Pomiń efekt poza ekranem przed odejmowaniem typu Byte. Sprawdź pełny prostokąt 12×12 po wyrównaniu X do bajtu. Nie nadpisuj wybuchów bossa. Na początek można wdrożyć tylko takt 4.

## 3. Namierzanie • informacja o celu

P0 ma 8 bitów na wiersz, używamy siedmiu, środek (3,4) pozostaje stały. CROSS z gry przy braku celu. Nad żywym pojazdem pokaż LOCK_0 przez 3 takty, potem LOCK_1 do utraty celu. Po zmianie celu zacznij od nowa. Bez przyciągania celownika i bez zmiany toru pocisku. Zachowaj kolor P0 ustawiany w ker_cross, również $AE w strefie 2.

| Faza | 9 bajtów szesnastkowo, bit 7 po lewej |
|---|---|
| LOCK_0 | C6 82 82 00 10 00 82 82 C6 |
| LOCK_1 | 38 44 44 00 54 00 44 44 38 |

W UpdateGame sprawdzaj cx, cy względem aktywnych maszyn, używając geometrii HitMachines. Zacznij od dwóch czołgów, ciężarówki i śmigłowca. Nie wywołuj samego HitMachines, bo rozlicza trafienia. Przy nakładaniu zachowaj bieżący cel, dopóki nadal pasuje. Identyfikator i licznik można spakować w bajcie. W SnapshotPMG przekaż fazę obok pCy. W UpdateCrosshairPMG obecne beq cursor_same pomija zapis, gdy Y jest stałe. Pomijaj tylko przy tym samym Y **i** fazie. Przy samym przełączeniu fazy nadpisz dziewięć wierszy bez kasowania. Przy ruchu Y wyczyść stare wiersze. Zresetuj stan na starcie, po śmierci, przy zmianie fali i strefy. Koszt samych wzorów to 18 B. Zmierz osobno kod, stan i czas VBI.

## 4. War 2420 • dodatki w kolejności prób

1. **ENERGY_0…5**. Zamiennik sześciu klatek, identyczny format. Najpierw build próbny z ENERGY zamiast EXPLOSION. Do wersji strefowej proponuję na dysku osobny blok 432 B na zestaw (dane i maski) ładowany w obecne tablice przy zmianie strefy. Zadbaj o przywrócenie zwykłych klatek po powrocie do Berlina. Sprawdź zapisywalność obu tablic i adresy w listingu. StreetBlasts działa raz z kodu pod $9C60, później nadpisywanego przez InitPMG. Nie wywołuj go ponownie z LoadZone. Przenieś konwersję do trwałego kodu albo doładuj również 216 B wersji ulicznej. Zaktualizuj pakowanie ATR i adresy sektorów, jeśli rozszerzasz format. W War wyłącz pomarańczowy rdzeń tylko dla detonacji, pozostaw krew, płomienie i pociski. Jeśli zabraknie miejsca, zostaw zwykłe eksplozje we wszystkich strefach.
2. **JET_0/1**. Dwa pióropusze 8×8 do trzech dysz ASSAULT SHIP. Względem lewego górnego rogu statku użyj (9,28), (19,28), (29,28). Zmieniaj fazę co trzy takty. Najpierw spróbuj jednej animowanej dyszy środkowej. Przy ruchu uwzględnij obcięcie statku i odtworzenie dolnych czterech linii poza jego obrysem. Dwa wzory z maskami kosztują razem 64 B. Nie modyfikuj bufora uszkodzeń bossa.
3. **DRONE_CHARGE**, 16×7. Obrys identyczny jak DRONE, można współdzielić maskę. Zmieniają się wyłącznie wiersze 3–6. Powiąż ładowanie z istniejącym sygnałem przy planeDrop = 13 w UpdateDrone. Dla jasnego rdzenia sprawdź wpływ nakładki tint. Najpierw użyj tej fazy jako zapowiedzi obecnego nurkowania.
4. **BEAM_0/1**, kafle 4×4. Dla drugiego drona w fali zamiast nurkowania zatrzymaj X przy rozpoczęciu ładowania. Przez 13 taktów pokaż linię przerywaną, potem przez 4 ciągłą. Początek w planeY + 7, koniec na GY. Kafel ustaw w X = planeX + 6. Przy X niewyrównanym do bajtu potrzebne przesunięcie lub rysowanie pikseli. Odtwarzaj cały pionowy pas z uwzględnieniem obu bajtów i granicy ulicy. Kolizję sprawdź tylko raz w chwili odpalenia z faktyczną osią wiązki. Po zestrzeleniu anuluj atak. Zakończ przez NextDrone. Nie zabieraj M2/M3 pociskom. Zmierz koszt długiego pasa.
5. **ORB_0/1**, 8×6. Opcjonalny pulsujący pocisk statku. Zacznij od jednego. Użyj pozycji i czasu życia obecnego strzału, ukryj odpowiadającą mu kreskę PMG, zachowaj możliwość zestrzelenia. Dwie klatki z maskami to 48 B. Rój zostaw na osobny etap, bo obecnie NextDrone wysyła drony kolejno i współdzieli stan samolotu.

## Odbiór

Uruchom z korzenia repo `python3 -B art/codex/efekty/sprawdz.py` przed integracją (NumPy i Pillow). Po zmianach zbuduj ATR i XEX oraz wykonaj testy test_emu_renderer.py, test_emu_zones.py i test_emu_campaign.py zgodnie z konfiguracją repo. Sprawdź na Atari800 PAL 64 KB wejście w cel ruchem wyłącznie poziomym, cel przejeżdżający pod nieruchomym P0, utratę celu, dwa jednoczesne zniszczenia przy brzegu, zajęte M2/M3, przejście przez linię 115, powrót z War do Berlina i brak śladów w kolejnych buforach. Porównaj czas najcięższych klatek i zapas RAM z bazą. Przy spadku płynności rezygnuj najpierw z kuli i dodatkowych dysz.

Podgląd PNG pokazuje 24 rysunki i obecny CROSS. GIF to makieta na mapie War z umowną paletą, bez emulacji nakładek PMG i pełnego renderera. Pokazuje kilka efektów razem dla oceny czytelności. Czasy GIF nie stanowią pomiaru wydajności.
