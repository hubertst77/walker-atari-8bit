# Walker 0.2.5-gr8.6

## Co ograniczało szybkość

Profil cykli (lokalna kopia Atari800 licząca cykle na adres, z DMA), wersja gr8.5, 60 kroków:

| Scena | Praca na krok | Czekanie na VBL | FPS | FPS bez czekania |
|---|---:|---:|---:|---:|
| Zagęszczona, Z i ogień | 56 988 | 15 935 | 24,39 | 31,2 |
| Fala 4, ogień | 75 417 | 20 625 | 18,52 | 23,6 |
| Pociąg, Z i ogień | 67 340 | 16 843 | 21,13 | 26,4 |

Kolumna bez czekania to przeliczenie, nie pomiar. Limit gry to 25 kroków/s.

## Inne tryby obrazu

Zmierzono sam wpływ DMA przez podmianę SDMCTL w gr8.5 (obraz jest wtedy niepoprawny, liczy się tylko czas).

| Wariant, fala 4 z ogniem | FPS | Wniosek |
|---|---:|---|
| GR.8, 40 bajtów (obecny) | 18,52 | |
| Wąski obraz, 32 bajty | 20,55 | utrata 20% szerokości planszy za około 5% cykli |
| Bez DMA PMG | 20,55 | odpada, PMG rysuje celownik i pociski |
| Bez obrazu, granica teoretyczna | 24,59 | |

ANTIC E (GR.15, 160 pikseli, 4 kolory) ma tyle samo bajtów co GR.8, więc nie przyspiesza. ANTIC D (72 wiersze, 4 kolory) zmniejszyłby kopiowanie i odtwarzanie o połowę; z profilu wynika szacunkowo 27% mniej pracy, kosztem połowy szczegółów w pionie. Nie budowano prototypu. Pozostajemy przy GR.8.

## Rozwiązanie

InstallKernel wyłącza przerwania i ROM (PORTB = $FE), kopiuje litery fontu i BERLINB pod ROM i ustawia własny wektor NMI. KernelNMI zastępuje VBI systemu: zegar $12..$14, rejestry-cienie, joystick, zatrzask klawisza (CH). DLI nadal przez $0200. IRQ są wyłączone. RESET wymusza zimny start.

Trzy bufory: jeden na ekranie, jeden gotowy, jeden rysowany. VBI przełącza najwyżej co drugi VBL, więc limit 25 kroków/s zostaje. Krok trwający 2 VBL lub dłużej nie czeka, krótszy czeka na przełączenie, żeby odczytać sterowanie możliwie późno. PMG rysuje VBI z migawki (SnapshotPMG) w chwili przełączenia klatki, do której należy.

Mapa RAM pod ROM:

| Zakres | Zawartość |
|---|---|
| $C000–$CFEF, $D800–$DE8F | bufor 2, podział w wierszu 102; przeskok to $810, nie 16 bajtów |
| $DE90–$DFDF | listy prostokątów, 3 × 28 |
| $E100–$E1FF | litery fontu |
| $E400–$F7FF | nieużywana panorama |
| $F800–$FB5F | ROW_ADDR, 432 adresy |
| $FFFA–$FFFF | wektory |

Wolne: $DFE0–$E0FF, $E200–$E3FF, $FB60–$FFF9 (łącznie ponad 1,9 KB) i $1E88–$1FFF (używane przez haki testów). DATA/BSS kończy się na $972C, czyli 212 bajtów przed PMG (gr8.5: 68).

SelectPanorama zamienia obie panoramy miejscami. Usunięto ładowanie SIO i nieużywaną SIN_TAB. BERLINB jest dołączana do XEX jako segment $A000 (tools/append_panorama.py), a krótki kod INIT wyłącza wcześniej BASIC.

## 128 KB

Dodatkowe banki 130XE widać w oknie $4000–$7FFF, czyli w środku kodu gry, i nie przyspieszają procesora. Na etap Berlin nie są potrzebne. Sens miałyby przy kolejnych strefach lub muzyce, jako opcja obok wersji 64 KB.

## Wyniki GR.8.6

Atari800, 60 iteracji po 6 krokach rozgrzewki, RTCLOK PAL. ATR i XEX identyczne. Obie wersje mierzone tym samym narzędziem.

| Próba | gr8.5 | gr8.6 |
|---|---:|---:|
| Start, wszystkie warianty | 25,00 | 25,00 |
| Zagęszczona: ogień / Z / Z i ogień | 24,19 / 25,00 / 24,39 | 24,19 / 25,00 / 24,39 |
| Fala 4: ogień / Z / Z i ogień | 18,52 / 24,79 / 19,74 | 22,90 / 24,79 / 23,81 |
| Pociąg: ogień / Z / Z i ogień | 22,39 / 23,26 / 21,13 | 23,08 / 24,59 / 24,19 |

Logika jest związana z liczbą kroków, więc ciężkie sceny biegną też szybciej w czasie rzeczywistym.

Nowe testy: test_emu_machines.py (ATR i XEX na 800XL, 800XL z BASIC-iem, 130XE, XEGS), test_emu_playthrough.py (cała kampania bez usuwania wrogów; tarcza i życia odnawiane, więc to test postępu i stabilności, nie trudności). Test tempa w test_emu_controls.py zmieniono: krok może zacząć się 1 VBL po spóźnionym, ale dziesięć kroków trwa co najmniej 19 VBL.

---

# Walker 0.2.5-gr8.5

Koniec gry. DamageWalker przy ostatnim życiu ustawia overTimer = 52. UpdateGame w stanie innym niż ST_PLAY woła UpdateEnd: wybuchy odliczają dalej, a dla ST_OVER co 8 kroków powstaje kolejny na robocie. Od overTimer < 14 rysowane są tylko nogi (ostatnie 24 wiersze SPR_WALKER_0) i DrawCaption. Napis korzysta z fontu OS ($E100), podwójna szerokość i wysokość, wiersze 3 i 22, bez wpisu na listę dirty, bo ResetGame i tak odświeża oba bufory. Pętla fal i warunek zwycięstwa nad pociągiem wymagają teraz ST_PLAY, więc śmierć w tej samej klatce nie zamieni się w wygraną.

Trafienia. Pętle piechoty, snajperów, spadochroniarzy, czołgów i min kończą się po pierwszym trafieniu. To lekko podnosi trudność przy grupach żołnierzy.

Lufa. AimGun liczy początek od (wx and $FC) + 9 i GY - 29 + cabDrop, czyli od narysowanej kabiny.

Osiem faz chodu. Zmierzono wiersz stóp w obu buforach przez 15 kroków w lewo i w prawo: stopa w podporze stoi w miejscu co do piksela. Rysunku nóg nie zmieniano. Uwaga dla testów: wx i walkerFrame muszą mieć zgodną parzystość jak w grze (wx 124, faza 0), inaczej pomiar pokaże pozorny poślizg.

## Wyniki GR.8.5

GitHub Actions, Atari800 z git, 60 iteracji, RTCLOK PAL. ATR i XEX identyczne.

| Próba | Ogień | Z | Z i ogień |
|---|---:|---:|---:|
| Zagęszczona | 24,19 | 25,00 | 24,39 |
| Fala 4 | 18,52 | 24,79 | 19,74 |
| Pociąg | 22,22 | 23,08 | 21,13 |
| Start | 24,39 | 24,39 | |

Pociąg z chodem spadł względem gr8.4 z 24,00 do 23,08, pozostałe różnice nie przekraczają 0,2.

Pamięć: DATA/BSS kończy się na $97BB, do PMG ($9800) zostało 68 bajtów. Przed kolejnymi efektami trzeba odzyskać miejsce.

Nowe testy: test_emu_multihit.py, test_emu_gun_walk.py, test_emu_game_over.py. Wszystkie trzy oblewają na gr8.4. Testy renderera, działa, strzałów, snajpera i PMG używały ST_OVER jako zamrożonego świata, teraz używają stanu 3 z OVERTIMER = 255. Arkusze klatek: tools/scene_shots.py (rekonstrukcja z pamięci, nie zrzut emulatora).

---

# Walker 0.2.5-gr8.4

Zmiana: pozycja na granicy chodu (zadanie 1 z CLAUDE_CODE.md). Dodano zmienną walkMoved, ustawianą w UpdateGame tylko wtedy, gdy wx faktycznie się zmienił. Rysowanie wybiera pozę spoczynku, gdy walkMoved = 0. Poza tym walkDir i walkerFrame działają bez zmian, więc zrzucanie wspinacza i dźwięk kroków są nietknięte. Przed poprawką test tests/test_emu_walk_limit.py oblewał (zamrożony krok na obu granicach, fazy 1, 2, 3, 5), po poprawce przechodzi. Dowód także w drugą stronę: wersja bez poprawki oblała test w CI po przywróceniu kodu.

Celność (zadanie 2): symulacja tych samych wzorów (FirePlayerShot, krok = odległość/7 z zaokrągleniem, okna trafień żołnierza). Strzał w sam cel trafia w 20000 z 20000 przypadków. Przy celowniku obok celu (odchylenie 10 px lub więcej) około 2% trafień ginie z powodu przeskoku kroku, przy 6 px 0,2%. Uznano za pomijalne, kodu nie zmieniano. To symulacja, nie test dynamiczny na emulatorze.

## Wyniki GR.8.4

GitHub Actions, Ubuntu, Atari800 z git (atari800/atari800, -rdynamic), 60 iteracji, RTCLOK PAL. ATR i XEX dały identyczne wyniki. Wejście w benchmarku wymuszane w RAM. Benchmark trzyma Z aż robot dojdzie do granicy, więc wyniki z chodem wzrosły przez tanią pozę spoczynku, a nie przez przyspieszenie swobodnego chodu.

| Próba | Ogień | Z | Z i ogień |
|---|---:|---:|---:|
| Zagęszczona | 24,19 | 25,00 | 24,19 |
| Fala 4 | 18,52 | 24,79 | 19,87 |
| Pociąg | 22,39 | 24,00 | 21,28 |
| Start | 24,39 | | |

Dla porównania gr8.3: fala 4 z chodem i ogniem 18,07, pociąg 19,48, zagęszczona 23,62.

Testy: emu-controls, renderer, restore, blit, gun, sniper, shots, wave_limit, walk_limit, combat, campaign (11 z 11). Wyniki i logi: gałąź ci-regression repozytorium hubertst77/walker-atari-8bit.

Pliki XEX i ATR zbudowano w CI. Wcześniejsze wydania kompilowano lokalnie, więc różnice bajtów mogą wynikać z innej wersji Mad-Pascala (gr8.3 z CI różni się od wydania o 12 bajtów).

---

# Walker 0.2.5-gr8.3

Osiem faz chodu, połączone przeguby tylnej nogi i kompensacja położenia stopy. P3 obsługuje błysk na lufie i iskry trafienia. Strzały startują na końcu lufy. Eksplozje mają sześć faz. Czarny wiersz 129 osłania zmianę palety DLI. Droga zaczyna się w 130. Wersja zachowuje limit sześciu jednostek i skok tła po fali.

## Wyniki GR.8.3

Atari800 na macOS, 60 iteracji, pomiar RTCLOK PAL. Wyniki ATR i XEX są zgodne. Wejście w benchmarku jest wymuszane w RAM. Zmieniła się celność, więc przebieg starcia może się różnić. Fala 4 i pociąg używają tła BERLINA i pomijają ładowanie SIO.

| Próba | Ogień | Z | Z i ogień |
|---|---:|---:|---:|
| Zagęszczona | 24,19 | 25,00 | 23,62 |
| Fala 4 | 18,63 | 24,79 | 18,07 |
| Pociąg | 22,39 | 24,19 | 19,48 |

Start, strzał, Z i X osobno dały 24,39 FPS. Testy SDL wykazały 1–3 VBL do zmiany stanu klawiaturą i 1–2 VBL joystickiem. Smoke, start, PMG, renderowanie, kolizje, kolejka i wymuszone przejście kampanii przeszły. Test kampanii usuwa wrogów w RAM. Nie wykonano pełnego przejścia ręcznego. XEX zajmuje 29 380 B, ATR 368 272 B, koniec BSS $9541.

W tymczasowej VM Linux ARM64 z libatari800 7.2.1, XL PAL, oba nośniki dały 60 kroków na 123 VBL podczas ruchu Z/X z triggerem. Przed dodaniem czarnego wiersza próbny build wykazał 19/119 ramek z jasnością 14 zamiast 4 na pierwszym wierszu drogi. Po zmianie 0 odchyleń w 952 parach pikseli na plik. Pomiar obejmuje osiem kolumn po lewej, a nie cały ekran. Logi build/vm-before.log i build/vm3.log, instrukcja w tests/vm/README.md.

W Chrome na https://a8.aygun.me/a8/emu sprawdzono XL/XE 64K PAL. XEX reagował na Z i spację, wynik wzrósł do 100. ATR z D1 reagował na X i spację, widoczny błysk P3 i zmiana HEAT. Przywrócono początkowe 128K. Licznik strony nie służył do pomiaru FPS gry.

---

# WALKER 0.2.5-gr8.2

Plansza nadal pracuje w ANTIC F. Tło przesuwa się po fali. W jednej chwili walczy do sześciu jednostek. W czwartej fali drugiego odcinka test kolejki potwierdził wejście wszystkich 14 zaplanowanych jednostek.

## Zmiany w walce

- Pięć nowych bitmap robota obejmuje postój i cztery fazy kroku. Przeguby nóg, stopy, kabina i punkt obrotu działa mieszczą się w dotychczasowym prostokącie 48 × 48. Generator to `tools/gr8.py`.
- Pociski przeciwników mają po 4 × 3 piksele GR.8. M0–M3 korzystają z trybu piątego gracza, GPRIOR $11 i COLOR3 $3C. Po VBL kod czyści poprzednie linie strony $9B00 przed połączeniem nowych par bitów. Nie wymaga to dodatkowych prostokątów do odtworzenia. P0 zachowuje celownik, P1 i P2 wskazują snajperów. Bomby pozostają w bitmapie.
- Ciężarówka jedzie od 0 do 20, pierwszy czołg w konwoju od 28 do 52, drugi zajmuje pozycję 72. Współrzędne są logiczne. Test przez 32 kroki sprawdza przerwy po wyrównaniu do bajtów. Piechota nadal może przebiec przed innym obiektem.
- Porównania odległości dla współrzędnych ekranowych wykorzystują zawijanie liczb 8-bitowych. Dla a,b od 0 do 175 oraz promienia r od 1 do 16 warunek `Byte(a+r-1-b)<2*r-1` obejmuje dokładnie odległości mniejsze od r. Licznik sumuje binarne flagi aktywności w ASM. Zapalnik jest liczony osobno. Koniec BSS $930A, XEX 28 822 B, ATR DS/DD 368 272 B.

## Pomiary w Atari800 XL PAL

60 iteracji, FPS = 3000 / przyrost RTCLOK. Identyczne wyniki ATR i XEX. Te same polecenia w RAM i scenariusze co w gr8.1. Zmiana szyku zmienia przebieg trafień. Próba fali 4 i pociągu używa BERLINA i pomija czas SIO.

| Próba | gr8.1 FPS | gr8.2 FPS |
|---|---:|---:|
| Postój, ogień, Z, X osobno | 24,39 | 24,39 |
| Zagęszczona, ogień | 23,81 | 23,81 |
| Zagęszczona, Z | 25,00 | 25,00 |
| Zagęszczona, Z i ogień | 24,00 | 24,19 |
| Fala 4, ogień | 18,75 | 18,75 |
| Fala 4, Z | 25,00 | 25,00 |
| Fala 4, Z i ogień | 20,83 | 20,41 |
| Pociąg, ogień | 21,74 | 21,90 |
| Pociąg, Z | 24,79 | 25,00 |
| Pociąg, Z i ogień | 22,56 | 22,73 |

Fala 4, Z i ogień, po zmianie szyku przed optymalizacją kolizji 156 VBL, po optymalizacji 147 VBL. Osobny pomiar odstępów dał 34 kroki po 40 ms, 25 po 60 ms i jeden 80 ms. Test SDL wykazał od 1 do 3 VBL od klawiatury do zmiany stanu gry i 1 VBL przy emulowanym joysticku. Nie obejmuje opóźnienia monitora. Kampania w teście automatycznym wymusza usuwanie wrogów.

Galeria `build/rozwoj-gr8.html` zestawia po dziewięć próbek trzech scen z poprzednią wersją. Odtworzenie z zapisanych zrzutów i logów wymaga `python3 tools/gallery.py --previous`. Poniższe wyniki historyczne dotyczą gr8.1.

---

# WALKER 0.2.5-gr8.1 · prototyp Atari XL PAL

Wersja porównawcza korzysta z mechaniki 0.2.5-stage1. Plansza ma 320 × 144 piksele w ANTIC F, 1 bit na piksel. Pozostało 160 jednostek logiki w poziomie. Jeden krok współrzędnej odpowiada dwóm pikselom GR.8. Przy celowaniu, kolizjach i ruchu zachowano ten sam zakres. Sprite’y nadal wyrównują się do bajtu. Po zakończeniu fali przesunięcie wynosi 8 bajtów, czyli 64 piksele GR.8. Tło w trakcie fali pozostaje nieruchome. Obowiązuje limit sześciu aktywnych jednostek i kolejka.

## Czytelność

Piechota ma dwie klatki z hełmem i karabinem, w rozdzielczości 16 × 10. Czołg ma lufę i gąsienice, ciężarówka skrzynię ładunkową i koła. Zmieniono też samoloty, spadochron, helikopter, minę i wagony. Jednopikselowa czarna krawędź oddziela sprite od tła w granicach maski. Kontur i detale Walkera bazują na dotychczasowych klatkach. Obie panoramy wykorzystują rysowane kontury budynków i fragmenty tekstur z materiałów projektu. Różnice wynikają z trybu ekranu oraz nowej grafiki.

Na zrzucie dense-000 w wycinku x=16..103, y=143..151 obejmującym czołg i piechotę liczba jasnych pikseli RGB (211,211,211) wzrosła z 16 do 221. To miara ilości jasnego rysunku przy tych samych ustawieniach emulatora. Ocenę kształtów ułatwia galeria. W tłoku czołg i ciężarówka czasem nadal na siebie zachodzą. Snajper korzysta z szarości swojej strefy. Jego pozycję wskazuje jasny znacznik.

## Sprzęt

- Dwie listy ANTIC mają po 181 bajtów. Linie 45, 79 i 128 wyzwalają DLI przed kolejnymi obszarami obrazu. Czwarte DLI przy separatorze przywraca paletę HUD w ANTIC E. Procedura 71 B w $0680 używa VCOUNT i WSYNC. Test na zrzutach Atari800 wykazał poziomy szarości 51 dla drogi, 104 dla zabudowy i 211 dla piechoty.
- P0 obsługuje złoty celownik. P1 i P2 wskazują dwóch snajperów niezależnie, także na tej samej wysokości. P3 pozostaje wolny. HUD i celownik zachowały kolor. Plansza jest monochromatyczna.
- Oba tryby wymagają 40 bajtów na wiersz. Bufor gry zajmuje 5760 B. Koniec BSS wypada na $94BA, poniżej PMG $9800. XEX zajmuje 29 312 B, o 200 B więcej od wersji 0.2.5. Obraz ATR DS/DD ma 368 272 B z nagłówkiem.

## Pomiar porównawczy

Atari800, XL PAL, Altirra OS, 60 iteracji na scenę, FPS = 3000 / przyrost RTCLOK w VBL. Tabela zawiera pomiary bez dodatkowego zapisu odstępów. Wyniki GR.8 dla ATR i XEX były zgodne. Wejście w benchmarku jest wymuszane w RAM. Testy SDL sterowania uruchamiano oddzielnie. Pomiar fali 4 drugiego odcinka i pociągu uruchamia ich procedury na tle BERLINA i pomija czas SIO. W próbie Z ze strzałem dla fali 4 na początku i na końcu jest sześciu wrogów, kolejka maleje z 8 do 2. Scena zagęszczona zaczyna z sześcioma, kończy z dwoma. Pociąg zaczyna z 5 wagonami i 43 HP, kończy z 4 i 32 HP.

| Scena | ANTIC E FPS | GR.8 FPS | VBL E / F |
|---|---:|---:|---:|
| Postój, strzał, Z, X osobno | 24,39 | 24,39 | 123 / 123 |
| Zagęszczona, strzał | 24,00 | 23,81 | 125 / 126 |
| Zagęszczona, Z | 25,00 | 25,00 | 120 / 120 |
| Zagęszczona, Z i strzał | 24,19 | 24,00 | 124 / 125 |
| Fala 4, strzał | 18,99 | 18,75 | 158 / 160 |
| Fala 4, Z | 25,00 | 25,00 | 120 / 120 |
| Fala 4, Z i strzał | 21,28 | 20,83 | 141 / 144 |
| Pociąg, strzał | 22,22 | 21,74 | 135 / 138 |
| Pociąg, Z | 25,00 | 24,79 | 120 / 121 |
| Pociąg, Z i strzał | 23,08 | 22,56 | 130 / 133 |

Dodatkowy przebieg z rejestracją każdej iteracji (10 cykli narzutu) w fali 4 przy Z ze strzałem dał 37 odstępów po 40 ms, 22 po 60 ms i jeden 80 ms. Test klawiatury pokazał 1–3 VBL do zmiany stanu, emulowany joystick 1–2 VBL. Testy nie mierzą opóźnienia fizycznego monitora i kontrolera. Test kampanii usuwa przeciwników w pamięci, aby zweryfikować przejścia.

## Odtwarzanie

W katalogu prototypu z zainstalowanymi Atari800, Pillow, SDL2 i kompilatorem C wykonaj poniższe polecenia. Generator ma własne źródła w art/. Do galerii potrzebna jest też sąsiednia wersja walker-antigravity-audit z jej plikami build/walker.lst i walker.atr.

```sh
make assets
TOOLCHAIN=/tmp/walker-toolchain make build
make smoke
make emu-pmg
make emu-controls
make emu-regression
for scene in '' --wave4 --train; do
  python3 tools/benchmark_fps.py build/walker.lst build/walker.atr $scene >"build/gr8-atr$scene.log"
  python3 tools/benchmark_fps.py ../walker-antigravity-audit/build/walker.lst ../walker-antigravity-audit/build/walker.atr $scene >"build/color$scene.log"
done
python3 tools/benchmark_fps.py build/walker.lst build/walker.atr --wave4 --timing
python3 tools/compare_scenes.py
python3 tools/gallery.py
```

Galeria zawiera 54 oryginalne zrzuty emulatora. Próbki F10 są wyzwalane przy tych samych wartościach licznika iteracji. Faza odświeżenia może się nieznacznie różnić.
