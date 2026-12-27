# Walker 0.3.0-gr15.38

- Nowe wybuchy, narysowane przez Codexa. Zniszczony czołg, ciężarówka lub wagon wybucha trzy razy: na środku, z lewej i z prawej.
- Z wysadzonej ciężarówki wylatują żołnierze, którzy jeszcze w niej siedzieli, najwyżej czterech naraz. Punktacja bez zmian.
- Wyrzucani żołnierze robią salto w ośmiu klatkach. Po wybuchu lecą wysoko, po zwykłym trafieniu nisko.
- Celownik namierza maszyny: najpierw nawiasy, potem mały pierścień. To tylko znak, strzały lecą tam, gdzie dawniej.
- War 2420: zimne wybuchy energetyczne, poduszkowiec w miejsce ciężarówki, nowy dron, pulsujące silniki statku i kule plazmy zamiast jego pocisków. Drugi dron fali staje nad robotem, przez pół sekundy pokazuje linię ostrzegawczą i strzela wiązką w dół. Można z niej zejść albo go zestrzelić.
- Nowe rysunki śmigłowców, czołgów, pociągu i trzech bossów.
- Kod obrazków i wczytywania stref leży na dyskietce i zajmuje pamięć tylko przy wczytywaniu.

Płynność (obrazów na sekundę, gr15.37 i teraz): statek 25,0 i 23,5, statek pod ogniem 24,3 i 21,5, fala War 2420 z dronem 24,7 i 23,3, wybuch ciężarówki 24,6 i 24,6.

Obrażenia automatu w kolejnych strefach (nie unika strzałów): HARD 508, 571, 702, 914; NORMAL 120, 120, 184, 242; EASY 42, 40, 27, 70.

Sprawdzone: 41 testów na Atari800 i A8 Web, w tym nowe tests/a8web/lock.mjs i effects.mjs. Porównanie obrazu klatka po klatce: 5794 klatki TV, 0 błędnych. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.37

- Nowe tła wszystkich czterech stref, narysowane przez Codexa od razu w rozdzielczości gry: zrujnowane kamienice i brama w Berlinie, palmy i wieżowce w Los Angeles, kopuły i minaret na Bliskim Wschodzie, rury i wieże w War 2420. Czyste kontury zamiast szumu z pomniejszonych grafik HTML.
- Berlin ma kolory: granatowe ruiny i ochrowe niebo zamiast szarości.
- Snajperzy stoją w narysowanych dla nich oknach, po dwa w każdym widoku.
- Najjaśniejszego koloru tło nie używa wcale, mają go tylko przeciwnicy, robot i wybuchy.

Sprawdzone: 19 testów Atari800 i testy A8 Web, w tym porównanie obrazu klatka po klatce. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.36

- Rozstawianie przeciwników na NORMAL i EASY, wzorem wersji na Amigę: pierwszy strzał w fali pada po ok. 4 s (EASY 4-6 s) zamiast po 1-1,6 s. Żołnierze z ciężarówki i spadochronów też najpierw się rozglądają. Przerwa między falami jest dłuższa.
- Tła stref 2-4 są ciemniejsze i spokojniejsze. Najjaśniejszy kolor mają tylko przeciwnicy, robot i wybuchy. Pas za głowami żołnierzy jest ciemny.
- Bliski Wschód bez dwóch słońc, które przewijały się razem z ulicą.
- Krew jaśniejsza i trochę większa. Żołnierze War 2420 są żółtawi zamiast czerwonawych, więc krew się od nich odcina. Na Bliskim Wschodzie są jaśniejsi.
- Zamówienie dla Codexa na nowe tła, czyste jak plansze między etapami: docs/GRAFIKA_DLA_CODEX.md.

Obrażenia automatu w kolejnych strefach (nie unika strzałów): HARD 540, 598, 756, 841; NORMAL 126, 127, 122, 215; EASY 42, 45, 27, 48.

Sprawdzone: 19 testów Atari800 i testy A8 Web. Porównanie obrazu klatka po klatce: 5724 klatki TV, 0 błędnych. Automat przeszedł kampanię na każdym poziomie. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.35

- Trzy poziomy trudności: HARD to dotychczasowa gra, NORMAL i EASY są nowe. Wybór na ekranie tytułowym drążkiem w lewo i w prawo albo klawiszem D (na początku NORMAL). D działa też w trakcie gry, poziom widać w panelu obok tarczy. Po zmianie w grze skład fali zmienia się od następnej fali.
- NORMAL i EASY: najwyżej 4 i 3 przeciwników naraz zamiast 6, lżejsze fale, 3 i 2 pociski naraz zamiast 4, obrażenia mniejsze o 25% i 50%, 4 i 5 żyć.
- NORMAL i EASY: pociski lecą wolniej, więc można z nich zejść, i można je zestrzelić karabinem.
- Wspinacz nadbiegający od prawej ma klatki biegu, wspina się dopiero na linie.
- Samolot, bombowiec, bomby, początek fali i ruch celownika w asm. Wolne 43 bajty.

Obrażenia automatu w kolejnych strefach (nie unika strzałów): HARD 480, 616, 722, 783; NORMAL 216, 256, 250, 404; EASY 44, 55, 82, 118.

Sprawdzone: 19 testów Atari800, testy A8 Web i nowy tests/a8web/levels.mjs. Porównanie obrazu klatka po klatce: 5724 klatki TV, 0 błędnych. Automat przeszedł kampanię na każdym poziomie. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.34

- Płonący żołnierz: z wybuchającego czołgu, ciężarówki lub wieży czasem wybiega człowiek w płomieniach, ucieka z rękami w górze, osuwa się i zostaje na ulicy. Nie strzela i nie liczy się do fali ani do wyniku.
- Bossowie stref 2-4 niszczeją: przy 26 i 13 punktach wybuch wyrywa po dwie dziury w pancerzu, od pierwszej unosi się nad nimi dym. Przy powtórzeniu strefy boss jest znów cały. Pociąg w Berlinie jak dotąd traci wagony.
- Jedna funkcja Part zamiast trzech procedur dzielenia z biblioteki Pascala, prostsze rysowanie strzałów. Wolne 25 bajtów.

Sprawdzone: 19 testów Atari800, testy A8 Web i nowy tests/a8web/damage.mjs (dziury, naprawa po GAME OVER, płonący). Porównanie obrazu klatka po klatce: 5724 klatki TV, 0 błędnych. Automat przeszedł dwie kampanie z rzędu. FPS z chodem i ogniem: fala 4 18,6 z płonącym na ekranie, 19,7 bez niego (gr15.33: 19,6), zagęszczona 22,2, pociąg 21,9. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.33

- Wybuch czołgu, ciężarówki, miny lub wieży rozrzuca stojących obok żołnierzy na obie strony. Każdy z nich daje 100 punktów.
- Gdy robot rusza na żołnierzy, najbliżsi zawracają i uciekają z rękami w górze. Nie strzelają wtedy, a stojących tuż przy robocie szarża nadal dogania.
- Duży wybuch wstrząsa obrazem: krótko przy czołgu i wagonie, dłużej przy śmierci bossa i robota.
- Naprawione: obok leżącego żołnierza bywała zielona kreska (błąd gr15.31 i gr15.32).
- Pociski wrogów i podział drogi strzału robota w asm, cztery zmienne zmniejszone do bajtu. Wolne 137 bajtów zamiast 57.

Sprawdzone: 19 testów Atari800, testy A8 Web i nowy tests/a8web/blast.mjs (rozrzut, wstrząs, panika). Porównanie obrazu klatka po klatce, teraz także w trakcie wstrząsu: 5724 klatki TV, 0 błędnych. Automat przeszedł całą kampanię. FPS z chodem i ogniem: fala 4 19,6 (gr15.31: 20,0), zagęszczona 22,1 (21,3), pociąg 22,2. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.32

- Trzech na czterech trafionych na ulicy żołnierzy wylatuje w powietrze (wcześniej co drugi). Czwarty osuwa się jak dotąd.

Sprawdzone: 19 testów Atari800 i testy A8 Web; tests/a8web/hurt.mjs liczy, że wylatuje 6 z 8. Reszta bez zmian od gr15.31. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.31

- Klawisz P zatrzymuje grę (napis PAUSE), dowolny klawisz ją wznawia. Dźwięk w tym czasie milczy.
- Robot z tarczą poniżej 60 ma dziury w pancerzu i sypie iskrami, poniżej 30 dodatkowo dymi jak dotąd. Skrzynka z zapasami naprawia go także na obrazku.
- Żołnierze biegną w ośmiu klatkach zamiast czterech: pełne dwa kroki, ugięcie nogi, lot nad ziemią i ruch karabinu. Co drugi strzela z klęku, padając widać rzut na ziemię, wstając klęk. Co drugi trafiony na ulicy wylatuje w powietrze i koziołkuje.
- Rysunki ludzi nie mają już masek, gra liczy je w locie (procedura Pose). Klatka zajmuje 20 bajtów zamiast 40. Trafienia w ludzi są we wspólnej tablicy z maszynami, sterowanie w jednej tablicy kierunków.

Sprawdzone: 19 testów Atari800, testy A8 Web i nowy tests/a8web/hurt.mjs (pauza, dziury, iskry, dwa rodzaje śmierci), automat przeszedł całą kampanię. FPS z chodem i ogniem: fala 4 20,0 (gr15.30: 20,4), zagęszczona 21,3 (22,2), pociąg 22,2 (bez zmian). Liczenie masek kosztuje do 4% szybkości. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.30

- Nowe rysunki od Codex: pociąg pancerny w Berlinie (działo, wagon, lokomotywa), granatnik, strzelec z wyrzutnią i dron. Rozmiary bez zmian. Zamówienie na grafikę jest w całości zrealizowane.
- Wartości startowe fal z jednej tablicy, wspólne rysowanie wraków, ciał i obrazków z maską. Wolne 129 bajtów zamiast 25, zachowanie bez zmian.

Sprawdzone: 19 testów Atari800 i testy A8 Web. Stan po SpawnWave porównany z gr15.29 bajt po bajcie w 128 przypadkach (strefy, etapy, fale), bez różnic. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.29

- Czołg strzela z błyskiem: lufa się cofa, a u wylotu widać ogień, osobny rysunek w każdej strefie (Codex).
- Ostatni wrak płonie, a dym unosi się nad ogniem (Codex). Płomień ma kolor strefy i czarną krawędź, bez niej ginął na jasnym tle domów.
- Nowy test tests/a8web/tankfire.mjs. Wolne 25 bajtów przed $9800.

Sprawdzone: 19 testów Atari800 i testy A8 Web. FPS z ogniem: fala 4 20,4, zagęszczona 22,2, pociąg 22,2. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.28

- Nowy ekran wygranej od Codex: żołnierz z flagą nad miastem. Ekran tytułowy zostaje z robotem.
- Miny, czołgi, ciężarówkę, wieżę i lotnictwo rysuje jedna pętla w asm z tych samych tablic co trafienia. Obraz i prędkość bez zmian, wolne 296 bajtów zamiast 189.
- Nowy dokument docs/PLAN.md: co zostało do wersji 1.0.

Sprawdzone: 19 testów Atari800 i testy A8 Web. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.27

- Przed każdą strefą jest obrazek od Codex z nazwą miejsca: Berlin 1944, Los Angeles 2019, Middle East, War 2420. Strefa wczytuje się pod nim, potem gra czeka na ogień lub klawisz.
- Obrazek pojawia się w całości, a nie paskami. Do tego czasu ekran jest czarny z napisem LOADING.
- Śmigłowiec w War 2420 ma wyraźniejsze wirniki i ogon.
- Napisy i kolory ekranów leżą na dyskietce razem z obrazkami, więc cztery nowe ekrany kosztują razem 18 bajtów pamięci.

Sprawdzone: 19 testów Atari800 i testy A8 Web; pictures.mjs przechodzi tytuł, wszystkie strefy i wygraną. Zmierzone w emulatorze bez skrótów SIO: obrazek po 3,6 s, obrazek i strefa razem 11,5 s. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.26

- Każda strefa ma już własne pojazdy i lotnictwo, 19 rysunków od Codex. Los Angeles: śmigłowiec, bombowiec i myśliwiec. Bliski Wschód: pick-up z karabinem, stary czołg, śmigłowiec, bombowiec i odrzutowiec. War 2420: poduszkowiec, niski czołg, śmigłowiec z dwoma wirnikami i bombowiec.
- Niebieskie kadłuby samolotów mają w każdej strefie własny kształt i wczytują się razem z pojazdami.

Sprawdzone: 19 testów Atari800 i testy A8 Web; test_emu_zones.py porównuje też niebieskie kadłuby z dyskietką. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.25

- Los Angeles ma własne pojazdy od Codex: opancerzoną furgonetkę i wóz szturmowy, z ruchem kół i gąsienic.
- Pojazdy i samoloty wczytują się teraz z dyskietki razem ze strefą, więc każda strefa może mieć własne. Bliski Wschód i War 2420 mają na razie te z Berlina. Kosztuje to 23 bajty pamięci.

Sprawdzone: 19 testów Atari800 i testy A8 Web; test_emu_zones.py porównuje też wczytane pojazdy z dyskietką. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.24

- Nowe dźwięki broni i wybuchów. Karabin ma krótki trzask i uderzenie zamiast zjeżdżającego tonu, wybuch ma huk i dudnienie przez 0,75 s zamiast 0,4 s, przegrzanie syczy jak para. Wysokość szumu jest lekko losowa, więc strzały nie brzmią identycznie.
- Karabin robota gra na innym kanale niż wybuchy, więc słychać go także w trakcie wybuchu.
- Obraz dyskietki ma 130 KB (Enhanced Density, 1040 sektorów po 128 bajtów) zamiast 180 KB. To format stacji Atari 1050.
- Trafienia w maszyny idą z jednej tablicy w asm, co zwolniło 254 bajty.
- Nowy dokument docs/ANALIZA_ASM.md: pomiar, gdzie idzie czas, i lista rzeczy do przepisania.

Sprawdzone: 19 testów Atari800 i testy A8 Web. Dźwięk zmierzony (głośność, barwa, długość), ale nikt go jeszcze nie ocenił ze słuchu. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.23

- Naprawione zamarzanie gry, które mogło się rzadko zdarzyć przy przejściu do następnej fali: adres przerwania obrazu był zmieniany w dwóch krokach i przerwanie mogło trafić między nie. Błąd był też w starszych wersjach.
- Żołnierz, który doszedł na pozycję, staje w rozkroku i celuje, a przy strzale widać błysk z karabinu. Wcześniej stał w pozie biegu.
- Granatnik i strzelec z wyrzutnią też celują w rozkroku.
- Obraz dyskietki ma 180 KB zamiast 360 KB.
- Skrypt budowania usuwa dziurę 279 bajtów, którą asembler zostawiał między kodem a danymi.

Sprawdzone: 19 testów Atari800 i testy A8 Web; test_overlap.py pilnuje, żeby adres przerwania zmieniał się tylko przy wyłączonym przerwaniu. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.22

- Trzej bossowie są narysowani ręcznie przez Codex zamiast pomniejszani z wersji HTML: wieża i gąsienice spychacza, wyrzutnia i kabina ciężarówki, dysze statku. Dwaj naziemni są o jeden odcień jaśniejsi niż w paczce, bo ich ciemny kolor był taki sam jak tło.
- Wybuch to 6 rysowanych klatek od Codex: błysk, kula ognia, pierścień, rozpad, odłamki, dym. Odłamki i dym nie mają już czarnych plam wokół.
- Koła ciężarówki i gąsienice czołgu ruszają się podczas jazdy i stoją, gdy pojazd stoi.
- Nowe sylwetki samolotu i bombowca; żołnierze w biegu mają drugą nogę w innym kolorze.

Sprawdzone: 19 testów Atari800 i testy A8 Web; steps.mjs sprawdza też, że koła zmieniają się razem z drogą. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.21

- Trafiony żołnierz nie zamienia się od razu w ciało: odrzuca go, uginają mu się nogi, osuwa się i pada (4 obrazki, 0,32 s). Pomysł, tempo i trzy nowe ciała pochodzą z paczki Walker GR15 Motion od Codex, cztery pozy są narysowane w stylu obecnych żołnierzy.
- Strącony snajper, spadochroniarz i wspinacz najpierw odchyla się do tyłu, a potem spada bezwładnie. Zachowuje kolor wojska.
- Nowe ekrany: tytułowy (robot, trzech żołnierzy, czerwony księżyc) i końcowy MISSION COMPLETE, oba od Codex.
- Usunięta druga klatka samolotu (była identyczna) i bombowca (różniła się jednym pikselem), co zwolniło 248 bajtów.

Sprawdzone: 19 testów Atari800, w tym dwa nowe od Codex (falls: śmierć krok po kroku we wszystkich trzech buforach, posters: oba ekrany), i testy A8 Web. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.20

- Żołnierze biegną w czterech fazach zamiast dwóch, faza zmienia się co 2 piksele drogi.
- Wspinacz na zmianę sięga lewą i prawą ręką.
- Pomysł na oba ruchy pochodzi z paczki Walker Motion od Codex, rysunki są w stylu obecnych żołnierzy.

Sprawdzone: 17 testów Atari800 i testy A8 Web; steps.mjs porównuje teraz wszystkie cztery fazy. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.19

- Wieża strażnicza to teraz kratownica z platformą, a skrzynka ma biały krzyż. Oba rysunki pochodzą z paczki Walker Plus od Codex.
- Reszta tej paczki została sprawdzona w grze i odłożona: powstała na wersji 0.2.5, a żołnierze, czołg i ciężarówka są w obecnych kolorach mniej czytelne.

Sprawdzone: 17 testów Atari800 i testy A8 Web. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.18

- Ludzie narysowani od nowa: hełm, twarz, karabin i wyraźny krok. Dotyczy piechoty, snajperów, spadochroniarzy, wspinacza, granatnika, strzelca z wyrzutnią i leżących.
- Skrzynka z jasną ramką i krzyżem lepiej odcina się od tła.
- Czołg ma własny wrak (wieża i opadnięta lufa), wrak ciężarówki jest czytelniejszy: żebra plandeki i pusta kabina.
- Pomysły na ramkę skrzynki i osobne wraki pochodzą z paczki grafik Antigravity; same rysunki są nowe, bo paczka powstała pod starsze znaczenie kolorów.

Sprawdzone: 17 testów Atari800 i testy A8 Web, w tym aim i player. Test snajpera dostał nowy karabin i błysk. Test playthrough celował najwyżej w linię 30, a snajper w najwyższym oknie stoi w linii 24, więc część przebiegów stała na ostatniej fali (tak samo w gr15.17); teraz celuje od linii 20. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.17

- Strzał leci dokładnie do celownika i tam się kończy: ostatni krok trafia co do piksela w jego środek, z małym błyskiem. Wcześniej pocisk leciał tylko w jego kierunku, z zaokrągleniem, i przelatywał dalej.
- Pocisk leci krócej (5 kroków zamiast do 26). Wróg stojący na jego drodze nadal może oberwać, tak jak w wersji HTML.

Sprawdzone: 17 testów Atari800 i wszystkie testy A8 Web, w tym dwa nowe: tests/a8web/aim.mjs (90 strzałów z trzech pozycji robota, każdy trafia w środek celownika) i tests/a8web/player.mjs (automatyczny gracz z joystickiem celuje we wrogów i przechodzi cały Berlin samymi strzałami). Test playthrough strzelał na oślep, więc teraz przesuwa celownik po ulicy. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.16

- Żołnierze, spadochroniarze i ludzik na robocie nie mają już czarnej otoczki.
- Krwi jest dużo mniej: małe plamy pod ciałami zamiast szerokich kałuż. Ciała leżą w kolorze munduru.
- Spokojniejsze tła: drobne plamki, które na dużym ekranie wyglądały jak szum, zlały się z otoczeniem (Berlin poniżej 7 pikseli, Bliski Wschód poniżej 5, Los Angeles i War 2420 poniżej 3).

Sprawdzone: 17 testów Atari800 i wszystkie testy A8 Web. Kod gry się nie zmienił, tylko grafiki. Użytkownik potwierdził, że dźwięk działa. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.15

- Żołnierze kładą się pod ostrzałem. Gdy pocisk robota uderzy w ulicę albo trafi kogoś obok, mniej więcej połowa żołnierzy w promieniu kilku kroków pada na ziemię na ok. 2 s. Leżący nie idzie i nie strzela, ale trudniej go trafić: strzał nad nim chybia. Potem wstaje i walczy dalej.
- Grenadier i żołnierz z wyrzutnią nie kładą się.
- Odchudzony kod: krótsze wywołania dźwięków i ruch piechoty w asemblerze. Mimo nowej funkcji wolnego miejsca jest więcej: 206 B zamiast 132 B.

Sprawdzone: 17 testów Atari800, wszystkie testy A8 Web i nowy test tests/a8web/duck.mjs (kto pada, kto nie, czy leżący stoi w miejscu i nie strzela, jaki strzał go trafia, czy wstaje). Porównanie obrazu klatka po klatce: 5654 klatki TV, 0 błędnych. FPS z chodem i ogniem: fala 4 19,23 (gr15.14: 19,35), zagęszczona 21,90 (21,74), pociąg 22,39 (22,39). Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u; trudności nie ocenił jeszcze człowiek.

## Wersja 0.3.0-gr15.14

- Żołnierze idą płynnie: co krok o 1 piksel. Wcześniej stali przez 4 kroki i przeskakiwali o 4 piksele. Nogi poruszają się zgodnie z przebytą drogą, a kto stoi, ten nie przebiera nogami.
- Czołg, śmigłowiec i dron też przesuwają się co piksel, ciężarówka co 2. Samolot i bombowiec zostały przy 4 pikselach, bo ich przesuwanie za bardzo spowalnia grę.

Sprawdzone: 17 testów Atari800, wszystkie testy A8 Web i nowy test tests/a8web/steps.mjs (obraz żołnierza, czołgu i ciężarówki liczony osobno dla każdej pozycji i porównany z buforem). FPS z chodem i ogniem: fala 4 19,35 (gr15.13: 20,41), zagęszczona 21,74 (24,00), pociąg 22,39 (22,39). Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.13

- Każda strefa ma nowe zachowanie wroga:
  - Berlin: grenadier staje przed robotem i rzuca granat łukiem. Wybuch zabiera 16 tarczy.
  - Los Angeles: żołnierz klęka z wyrzutnią na ramię i odpala rakietę lecącą nisko przy ziemi. Wybuch zabiera 16 tarczy.
  - Bliski Wschód: w czwartej fali ciężarówka po ok. 1,5 s rusza prosto na robota i ciągnie za sobą ogień. Zderzenie zabiera 30 tarczy, można ją rozbić po drodze.
  - War 2420: trzy drony na falę. Dron przelatuje, zawisa i nurkuje na robota (18 tarczy).
- Granaty i rakiety można zestrzelić (+50). Granatowi i dronowi można też zejść z drogi.
- Przed rzutem, strzałem i nurkowaniem jest ostrzeżenie: poza i dźwięk.
- Celowanie działka napisane w asemblerze: ok. 590 B mniej.

Sprawdzone: 17 testów Atari800, wszystkie testy A8 Web i nowy test tests/a8web/special.mjs (każdy nowy wróg osobno: trafia biernego robota za podaną liczbę punktów i każdego da się zestrzelić lub ominąć). Porównanie obrazu klatka po klatce: 13 111 klatek TV, 0 błędnych. FPS z chodem i ogniem: fala 4 20,41, pociąg 22,39, zagęszczona 24,00. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u; trudności i dźwięku nie ocenił jeszcze człowiek.

Ograniczenia: wolne ok. 190 B przed $9800, więc żołnierze nie kładą się jeszcze pod ostrzałem.

## Wersja 0.3.0-gr15.12

- Najlepszy wynik zapisuje się na dyskietce (ostatni sektor obrazu) po GAME OVER i po wygranej, a ekran tytułowy go pokazuje. Zapis jest próbowany raz: dyskietka chroniona lub wyjęta nie zatrzymuje gry.
- Panel: SCORE zamiast PTS. Znaki leżą teraz w równych polach po 4 piksele.
- Naprawione: po ekranie tytułowym i po zmianie strefy pierwszy snajper był biały albo w kolorze poprzedniej strefy; pod panelem ekranu tytułowego były przypadkowe kreski.
- Panel i odczyt dyskietki napisane krócej: wolne ok. 1000 B (wcześniej 150), gra jest też trochę szybsza.

Sprawdzone: 17 testów Atari800, wszystkie testy A8 Web i nowy test zapisu (nowa dyskietka, zapis, ponowne uruchomienie, gorszy wynik, dyskietka chroniona, brak dyskietki; żaden inny sektor się nie zmienia). FPS z chodem i ogniem: fala 4 20,41 (gr15.11: 20,00), zagęszczona 23,81 (23,44), pociąg 22,39 (22,22). Zapis sprawdzono tylko w emulatorze A8 Web, nie na prawdziwej stacji. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

Ograniczenia: przy zapisie obraz staje na chwilę (z chronioną lub wyjętą dyskietką do ok. 2 s). XEX niczego nie zapisuje.

## Wersja 0.3.0-gr15.11

- Dym nie przeskakuje: to teraz okno na wzór 16 linii, który przesuwa się w górę i nie ma szwu. Wcześniej trzy osobne kłęby co 8 kroków zmieniały kształt.
- Mniej kodu: wspólny SetRow liczy adresy wierszy. Wolne ok. 150 B (wcześniej 25).

Sprawdzone: 17 testów Atari800, wszystkie testy A8 Web (także płynne przejścia w czterech strefach). FPS z chodem i ogniem: fala 4 20,00, zagęszczona 23,44, pociąg 22,22. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

Decyzja użytkownika (25.12.2026): bez przewijania tła w czasie walki.

## Wersja 0.3.0-gr15.10

- Płynne przewijanie między falami: 25 kroków na sekundę po 2 piksele, sprzętowo (LMS w każdej linii i HSCROL). Robot idzie w miejscu, a kroki nóg zgadzają się z przesuwem ulicy. Razem z ulicą jadą ciała i wraki.
- Przejście między falami trwa ok. 1,3 s ruchu (wcześniej 2 s), do drugiej części etapu ok. 4 s.
- Podczas przejścia broń stygnie. Stare miny, skrzynie i dym znikają.
- Naprawione: najlepszy wynik dzielił bajt pamięci z rozbryzgiem krwi i mógł pokazać złą liczbę (błąd od gr15.8). Przerwanie obrazu mogło też zepsuć jeden wiersz robota.
- Kod uruchamiany tylko raz przy starcie leży teraz tam, gdzie potem są duszki, więc nie zajmuje pamięci gry.

Sprawdzone: nowy test liczy oczekiwany obraz niezależnie od gry i porównuje każdą klatkę TV przejść we wszystkich czterech strefach: 3048 klatek, 0 błędnych, 0 rozerwanych; po przejściu panorama jest nienaruszona, a ulica przesunięta dokładnie o długość drogi. Do tego 17 testów Atari800 i pozostałe testy A8 Web. FPS w walce bez zmian: fala 4 20,00, zagęszczona 23,44, pociąg 22,06. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

Ograniczenia: na początku i na końcu przejścia robot staje na ok. 0,2 s (przygotowanie i powrót do buforów). W czasie przejścia nie działa sterowanie. Robot chodzi w prawo o 2 piksele krócej (do 134). Wolne ok. 25 B przed $9800.

## Wersja 0.3.0-gr15.9

- Przewijanie tła między falami: robot sam idzie do następnego widoku, a miasto przesuwa się po 4 piksele razem z ciałami, wrakami, minami i dymem. Panorama jest zapętlona, więc przejście do drugiej części etapu też jest ciągłe. Podczas walki tło stoi.
- Czołg, ciężarówka, mina i skrzynia narysowane od nowa: plandeka i pancerz mają kolor armii danej strefy, widać lufę, koła i szoferkę.
- Z ostatniego wraku unosi się dym. Gdy tarcza spadnie poniżej 30, dymi robot.
- Paski HEAT i SHD oraz kolejka wrogów w krótszym kodzie (ok. 700 B mniej).

Sprawdzone: 17 testów Atari800, A8 Web bez błędnych klatek, sceny porównane z pełnym odrysowaniem, strzały bossów, tytuł i wygrana. Przewijanie: jeden krok (4 piksele) trwa ok. 6 ramek TV, czyli ok. 8 kroków na sekundę; przejście między falami trwa ok. 2 s, między częściami etapu ok. 4 s (po 8 pikseli). FPS z chodem i ogniem: fala 4 20,00 (gr15.8: 20,98), zagęszczona 23,44 (23,62), pociąg 22,06 (bez zmian). Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

Ograniczenia: przewijanie jest skokowe, nie płynne. Wolne ok. 80 B przed $9800.

## Wersja 0.3.0-gr15.8

- Pociąg pancerny wjeżdża z lewej strony zamiast pojawiać się na miejscu. Do zatrzymania nie strzela i nie da się go trafić.
- Lufa snajpera miga przez ok. pół sekundy przed strzałem.
- Najlepszy wynik od włączenia komputera: widać go obok GAME OVER.
- 700 B odzyskanej pamięci: najczęściej używane zmienne są na stronie zerowej, w miejscach, których system nie rusza przy odczycie dyskietki. Kod jest krótszy i odrobinę szybszy.

Sprawdzone: 17 testów Atari800, A8 Web bez błędnych klatek, strzały i klawisze bossów, sceny porównane z pełnym odrysowaniem, tytuł i wygrana. FPS z chodem i ogniem: fala 4 20,98, zagęszczona 23,62, pociąg po zatrzymaniu 22,06. Podczas wjazdu pociągu (25 kroków) prędkość nie była mierzona osobno. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

Ograniczenia: najlepszy wynik znika po wyłączeniu. Wolne ok. 450 B przed $9800.

## Wersja 0.3.0-gr15.7

- Snajperzy i spadochroniarze mają kolor żołnierzy danej strefy, śmigłowiec, samolot i bombowiec są niebieskie z jasną krawędzią, jak w wersji HTML. Kolor dają gracze PMG P1–P3, wolni nad robotem: przerwanie DLI w linii 79 oddaje ich potem robotowi.
- Maszyny latające nie mają już czarnej ramki: obrys jest cienki, a przy wirniku go nie ma.
- Trafiony snajper, spadochroniarz i ludzik na robocie spada na ulicę i dopiero tam zostaje ciało. Żołnierz trafiony na ulicy wylatuje w górę i pada. Strącone maszyny spadają w ogniu i zostawiają wrak.
- Szybciej: nogi robota i wagony pociągu nie są rysowane od nowa, gdy nic ich nie dotknęło; krótsza pętla odtwarzania tła.

Sprawdzone: 17 testów Atari800, A8 Web 7937 klatek bez błędnych (test zna teraz graczy nad robotem), nowy test porównuje 60 scen, w tym 44 z pociągiem, z pełnym odrysowaniem. FPS z chodem i ogniem: fala 4 20,83 (gr15.6: 21,58), zagęszczona 23,26 (23,62), pociąg 22,06 (20,69). Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

Ograniczenia: od linii 79 do 114 gracze należą do robota, więc spadochroniarz jest tam przez ok. 1,3 s szary, a spadający żołnierz przez chwilę biały. Kolor dostają naraz trzy cele nad robotem; samolot lub bombowiec, dla którego zabraknie gracza, jest szary. Przed $9800 zostało ok. 20 B.

## Wersja 0.3.0-gr15.6

- Krew: czerwony rozbryzg przy trafieniu (pociski PMG M2 i M3) i kałuże pod ciałami. Osobne przerwanie DLI zmienia kolor 3 na czerwony od linii 129.
- Ciała żołnierzy, plamy po rozdeptaniu i wraki czołgów, ciężarówek, wież, wagonów i bossów naziemnych zostają na ulicy do zmiany widoku. Są wmalowane w tło, więc dalej nic nie kosztują.
- Ekran tytułowy i ekran wygranej z wynikiem po War 2420, wczytywane z dyskietki. Czekają na przycisk ognia lub klawisz. Przegrana to nadal GAME OVER.
- Nadal 64 KB. Rysunek i maska robota zapisane jako numery 50 par bajtów zamiast dwóch tablic: 1,7 KB mniej. Wspólny test trafień w asemblerze. Wolne ok. 600 B.

Sprawdzone: 17 testów Atari800, A8 Web bez błędnych klatek (także pas krwi), nowy test ekranów tytułu i wygranej (wczytanie, czekanie na puszczenie i wciśnięcie ognia, wynik, powrót do Berlina z zerem). FPS z chodem i ogniem: fala 4 21,58 (gr15.5: 22,56), zagęszczona 23,62 (24,00), pociąg 20,69 (bez zmian). Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

Ograniczenia: żołnierz trafiony wysoko w powietrzu i strącony śmigłowiec lub samolot nie zostawiają ciała ani wraku. XEX nie ma dyskietki, więc nie pokazuje ekranu tytułowego ani wygranej.

## Wersja 0.3.0-gr15.5

- Pociąg pancerny narysowany od nowa: wagony z działami, kryte wagony i lokomotywa, 24 linie zamiast 14, z nitami, szczelinami, kołami i sprzęgami.
- Bossowie strzelają z luf. Wcześniej druga rakieta wyrzutni startowała ze środka ciężarówki, pocisk był widoczny dopiero po pierwszym kroku, a statek w ruchu strzelał 4 piksele obok działa.
- Rakiety wyrzutni wylatują kolejno z górnego i dolnego rzędu rur, wznoszą się i opadają łukiem. Są białe i cztery razy szersze od zwykłych pocisków. Statek strzela seriami po dwa z działa na dziobie.
- Błysk u wylotu lufy każdego bossa. Lufa spychacza jest ciągła i odcina się od tła.
- W pociągu strzelają dwa wagony z widocznymi działami, co 40 kroków (wcześniej trzy co 60).

Sprawdzone: 17 testów Atari800 i A8 Web bez błędnych klatek. Nowy test sprawdza, że każdy strzał każdego z czterech bossów zaczyna się dokładnie u wylotu narysowanej lufy. FPS z chodem i ogniem: pociąg 20,69 (gr15.4: 22,39), fala 4 22,56 (22,39), zagęszczona 24,00 (bez zmian). Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u; trudności nie ocenił człowiek.

## Wersja 0.3.0-gr15.4

Zamknięte: bossowie stref 2–4, kolor wybuchów, dźwięk 50 Hz, klawisze testowe. Otwarte: odsłuch i ocena trudności przez człowieka, prawdziwy sprzęt i oryginalny ROM, wyraźniejsza ciężarówka, ostrzeżenie o snajperze. Przed wydaniem publicznym wyłączyć TRAINER. Wolne w głównym obszarze: 85 bajtów, poza tym $065D–$067F.

---

# Walker 0.3.0-gr15.3

Zamknięte: cztery strefy z dyskietki na 64 KB. Osobna druga plansza Berlina porzucona, bo w HTML to prawie ten sam rysunek. Otwarte: bossowie stref 2..4 (HTML: zone-bosses.png), kolor wybuchów na ulicy, trudność oceniona przez człowieka, prawdziwy sprzęt i oryginalny ROM. Wolne w głównym obszarze: ok. 30 bajtów, wolne też $0618–$067F i część $0400–$047F.

---

# Walker 0.3.0-gr15.2

Zamknięte: pochylanie głowy, pojazdy, kontrola na drugim emulatorze. Otwarte: osobna panorama strefy 2, kolor wybuchów na ulicy, trudność oceniona przez człowieka, prawdziwy sprzęt.

---

# Walker 0.3.0-gr15.1

Kierunek: wersja HTML. Zamknięte: tło pełnoekranowe, robot, żołnierze, kolory. Otwarte: pochylanie głowy, wieża i pojazdy ładniejsze, osobna panorama strefy 2, ocena trudności, prawdziwy sprzęt, A8 Web, VM.

---

# Walker 0.2.5-gr8.6

Zamknięte: wydajność ciężkich scen, praca bez ROM-u systemu, cała kampania w ATR i XEX na 64 KB, przejście fal i pociągu bez usuwania wrogów (bot). Otwarte: czytelność małych celów, zróżnicowanie trafień, ostrzeżenie o snajperze, ocena trudności przez człowieka, VM, A8 Web, prawdziwy sprzęt i oryginalny ROM.

---

# Walker 0.2.5-gr8.5

Zamknięte: fazy chodu i lufa (zadanie 1), jedno trafienie na pocisk (zadanie 2), czytelny koniec gry. Otwarte: czytelność małych celów, zróżnicowanie trafień i ostrzeżenie o snajperze (zadanie 3), zwykłe przejście fal, BERLINB i pociąg bez usuwania wrogów (zadanie 4), VM i A8 Web. Ograniczenie: 68 bajtów wolnej pamięci przed PMG.

---

# Walker 0.2.5-gr8.4

Stan: gr8.3 plus poprawka pozy na granicy chodu. Środowisko pracy: kod na Macu (/Users/hubert/Desktop/walker/walker-gr8), kompilacja i testy w GitHub Actions (repo hubertst77/walker-atari-8bit, gałąź gr8-claude). Do zrobienia: osiem faz chodu na zrzutach (zadanie 1), zrzuty trafień P3, test przejścia fali i walki z pociągiem, VM i A8 Web na Macu.

---

# Walker 0.2.5-gr8.3

Osiem faz chodu, połączone przeguby tylnej nogi i kompensacja położenia stopy. P3 obsługuje błysk na lufie i iskry trafienia. Strzały startują na końcu lufy. Eksplozje mają sześć faz. Czarny wiersz 129 osłania zmianę palety DLI. Droga zaczyna się w 130. Wersja zachowuje limit sześciu jednostek i skok tła po fali.

Pomiary i szczegóły w GR8.md. W czwartej fali z chodem i ogniem 18,07 FPS. ATR i XEX sprawdzone w Atari800 na Macu, w VM Linux i w A8 Web.

---

# Walker · 0.2.5-gr8.2

Nowy Walker ma pięć klatek. M0–M3 pokazują wrogi ostrzał w kolorze. Ciężarówka i czołgi zachowują odstępy. Przyspieszono sprawdzanie trafień i liczenie aktywnych jednostek. W pomiarze chodu z ogniem w czwartej fali na Atari800 XL PAL uzyskano 20,41 FPS. [Pomiary i ograniczenia](GR8.md).

---

# Walker · 0.2.5-gr8.1

Osobny prototyp GR.8 z PMG i czterema DLI na ramkę. [Opis, testy i pomiary](GR8.md). Plansza 320 × 144, dwie monochromatyczne panoramy, nowe sylwetki. HUD w ANTIC E i celownik P0 zachowują kolor. Pliki kompilacji są lokalne. Poniżej zachowano dokumentację bazowej wersji 0.2.5.

---

# Stan projektu i analiza — Walker Atari 8-bit (v0.2.5-stage1, 2026-12-25)

## Aktualizacja 0.2.5 — czas klatek w walce

Zostaje kolorowy ANTIC E, dwa bufory, celownik P0 i DLI palety HUD. Tło przeskakuje o 32 piksele dopiero po fali. Zachowano sześć miejsc i kolejkę. Nowy kod 6502 odtwarza obszar Walkera kolumnami, korzysta z rozwiniętej pętli maskowania dla 1–7 bajtów i aktualizuje pamięć P0 przy zmianie wysokości. Krok symulacji trwa co najmniej dwa VBL, dzięki czemu po zniknięciu przeciwników ruch i zegary nie przyspieszają do 50 Hz. BSS kończy się na $93EA.

Atari800 XL PAL, Altirra OS, 60 iteracji na scenę. Wartości w FPS z RTCLOK, liczone jako 3000 / liczba VBL. Pomiar powtórzono na zachowanych plikach 0.2.4. Dla 0.2.5 wyniki ATR i XEX są zgodne.

| Scena | 0.2.4 | 0.2.5 |
|---|---:|---:|
| Postój i chód Z lub X | 24,39 | 24,39 |
| Strzał | 24,00 | 24,39 |
| Zagęszczona, strzał | 20,27 | 24,00 |
| Zagęszczona, Z | 24,59 | 25,00 |
| Zagęszczona, Z i strzał | 21,28 | 24,19 |
| Drugi odcinek, fala 4, strzał | 16,30 | 18,99 |
| Drugi odcinek, fala 4, Z | 21,58 | 25,00 |
| Drugi odcinek, fala 4, Z i strzał | 16,48 | 21,28 |
| Pociąg, strzał | 16,67 | 22,22 |
| Pociąg, Z | 16,67 | 25,00 |
| Pociąg, Z i strzał | 16,67 | 23,08 |

Benchmark podmienia wywołanie wejścia w RAM emulatora. Scena zagęszczona zaczyna z sześcioma wrogami i kończy z dwoma przy chodzie ze strzałem. Próba fali 4 wywołuje SpawnWave(1,4) na tle BERLINA i pomija czas SIO. Przy chodzie ze strzałem na obu końcach pomiaru jest sześciu aktywnych, liczba oczekujących spada z ośmiu do dwóch. Próba pociągu wywołuje SpawnTrain, zaczyna z pięcioma wagonami i 43 HP, kończy przy Z ze strzałem z czterema wagonami i 32 HP.

Dodatkowy zapis odstępów kosztuje 10 cykli na iterację. W fali 4 dla Z ze strzałem wystąpiło 40 klatek po 40 ms, 19 po 60 ms i jedna po 80 ms. Przy strzale w miejscu odpowiednio 22, 37 i jedna (18,87 FPS z rejestracją). W próbie startowej jedna klatka zajęła 100 ms. Nie są to gwarantowane minima. Pomiary samego wywołania rysowania korpusu w trzeciej iteracji bez ruchu dały ok. 126 i 127 linii PAL. Zysk dotyczy całej klatki, szczególnie odtwarzania i obsługi wielu obiektów.

Test SDL mierzy czas od zdarzenia do zmiany stanu gry. Klawiatura dała 1–3 VBL, emulowany joystick 1 VBL. Oba testy zwykłej sceny miały 224 odstępy po dwa VBL. W scenie zagęszczonej klawiatura dała 222 odstępy po dwa i jeden po trzy VBL, joystick 216 po dwa i pięć po trzy. Nie mierzono latencji fizycznego sprzętu ani monitora.

```sh
python3 tools/benchmark_fps.py build/walker.lst build/walker.atr
python3 tools/benchmark_fps.py build/walker.lst build/walker.atr --wave4
python3 tools/benchmark_fps.py build/walker.lst build/walker.atr --train
python3 tools/benchmark_fps.py build/walker.lst build/walker.atr --wave4 --timing
```

## Aktualizacja 0.2.4: walka i sterowanie

Zachowano statyczne ekrany i limit sześciu aktywnych przeciwników/pojazdów. Na początku zatłoczonej fali gra pozostawia bardziej różnorodny zestaw, w tym piechotę; odłożone jednostki nadal wchodzą z kolejki. Przyspieszono rysowanie snajperów i pocisków oraz przywracanie prostokątów panoramy.

Atari800 7.2.1, PAL, Altirra OS, 60 pełnych iteracji RTCLOK (`50 * klatki / VBL`), ATR:

| Scenariusz | 0.2.3 | 0.2.4 |
| --- | ---: | ---: |
| Postój | 24,39 FPS | 24,39 FPS |
| Strzał | 23,62 FPS | 24,00 FPS |
| Chód Z/X | 24,39 FPS | 24,39 FPS |
| Zagęszczona scena, strzał | 17,65 FPS | 20,27 FPS |
| Zagęszczona scena, chód Z | 18,07 FPS | 24,59 FPS |
| Zagęszczona scena, chód Z + strzał | 18,07 FPS | 21,28 FPS |
| Odcinek 2, fala 4, strzał | 16,22 FPS | 16,30 FPS |
| Odcinek 2, fala 4, chód Z | 16,67 FPS | 21,58 FPS |
| Odcinek 2, fala 4, chód Z + strzał | 16,48 FPS | 16,48 FPS |

W scenach zagęszczonych zmienił się początkowy dobór sześciu wrogów, co wpływa zarówno na przebieg walki, jak i czas renderowania. Wyniki to średnie emulowanego czasu, a nie gwarantowane minimum. W próbie fali 4 nadal występuje około 16,5 FPS przy jednoczesnym chodzie i strzelaniu.

Test `make emu-controls` obejmuje klawiaturę oraz emulowany port joysticka; sprawdza także jednoczesny Z/X i przycisk strzału. Mierzy czas od zdarzenia emulatora do zmiany stanu gry, bez czasu wyświetlenia i bez fizycznego joysticka. Testy regresyjne sprawdzają oba bufory, granice 4 KB, okna snajperów z błyskiem i ich odtwarzanie, pociski na granicach bajtów i ekranu, limit i kolejkę fali oraz wymuszoną progresję etapu. `make emu` przy braku Xvfb korzysta z wariantu SDL headless: uruchamia ATR i XEX, steruje ruchem oraz strzałem i weryfikuje zrzuty Atari800. Wariant ten wymaga dynamicznego Atari800 eksportującego `MEMORY_mem`, nagłówków SDL2, kompilatora C i Pillow.

## Aktualizacja 0.2.3: wydajność i sterowanie

Tło pozostaje statyczne w trakcie fali i przeskakuje o 32 piksele gry po jej pokonaniu. Na ekranie może być jednocześnie sześciu aktywnych przeciwników i pojazdów; pozostali z fali czekają w kolejce na zwolnienie miejsca. Zrzuceni spadochroniarze też mogą czekać w kolejce, a ciężarówka nie traci żołnierza przy braku miejsca. Miny, bomby lotnicze i pociski zachowują własne limity i nie są wliczane do szóstki; bomba przyczepiona przez wspinacza zajmuje miejsce po nim aż do wybuchu. Poprzedni układ fal i tempo pojawiania się wrogów uległy zmianie, ale przeciwnicy nie są usuwani z zaplanowanej fali.

Optymalizacja obejmuje przywracanie fragmentów tła, maskowanie sprite'ów, buforowanie lufy, rysowanie snajperów oraz bajtowe porównania odległości przy trafieniach. Poprzednia mapa pamięci błędnie podawała długość list ANTIC: każda ma 181 bajtów, więc poprzedni układ nadpisywał bajt końcowego skoku każdej listy. Poprawiona mapa jest w `ARCHITEKTURA_ATARI8BIT.md`; wszystkie trzy obszary pozostają w `$BC00..$BFA9`.

Pomiary Atari800 7.2.1, PAL, Altirra OS, 60 pełnych iteracji na RTCLOK (`50 * klatki / VBL`); ATR i XEX dały te same wyniki. Odniesienie to 0.2.2 z samą naprawą nakładania list, skompilowane osobno; obie wersje zmierzono poprawionym skryptem, ustawiającym oba bajty `walkDir`.

| Scenariusz | Odniesienie 0.2.2 | 0.2.3 |
| --- | ---: | ---: |
| Postój | 16,39 FPS | 24,39 FPS |
| Strzał | 15,38 FPS | 23,62 FPS |
| Chód Z / X | 16,39 FPS | 24,39 FPS |
| Zagęszczona scena, strzał | 12,61 FPS | 17,65 FPS |
| Zagęszczona scena, chód Z | 12,45 FPS | 18,07 FPS |
| Zagęszczona scena, chód Z i strzał | 12,93 FPS | 18,07 FPS |
| Odcinek 2, fala 4, strzał | 9,62 FPS | 16,22 FPS |
| Odcinek 2, fala 4, chód Z | 10,03 FPS | 16,67 FPS |
| Odcinek 2, fala 4, chód Z i strzał | 9,74 FPS | 16,48 FPS |

Zagęszczona próba zgłasza początkowo 6 żołnierzy, 2 czołgi i 2 snajperów; w 0.2.3 limit pozostawia aktywnych 2/2/2, a 4 żołnierzy czeka w kolejce. W próbie końcowej fali benchmark wywołuje w emulatorze prawdziwe `SpawnWave(1, 4)` na pierwszej panoramie, bez wliczania czasu ładowania dysku. Wersja odniesienia zaczyna z 14 aktywnymi jednostkami, a nowa z 6 aktywnymi i 8 w kolejce; podczas pomiaru mogą pojawić się dodatkowi spadochroniarze. Przy chodzie ze strzałem po 60 iteracjach nowa wersja miała 6 aktywnych i 6 oczekujących. Zmiana liczby jednostek jest częścią porównania, nie optymalizacją tej samej sceny. Wymuszenie jednoczesnego chodu i strzału w benchmarku nie dowodzi obsługi dowolnych jednoczesnych klawiszy. Wyniki są średnimi z emulowanych VBL, nie minimalnym FPS ani pomiarem fizycznego sprzętu.

`make emu-controls` wysyła zdarzenia SDL Z/X, SPACE, IJKL i strzałek w normalnej i zagęszczonej scenie, mierząc czas do zmiany stanu gry. Zaobserwowano 1–3 VBL w obu scenach; jest to pomiar od zdarzenia SDL do stanu gry, bez czasu wyświetlenia i fizycznego joysticka. Odstępy obserwowanych iteracji w 450 VBL: normalna scena 216 razy po 2 i 5 razy po 3 VBL; zagęszczona 57 razy po 2 i 111 razy po 3 VBL. Test strzałek wyłącza przypisanie ich do emulowanego joysticka (`-no-kbdjoy0 -no-kbdjoy1`); fizycznego joysticka nie testowano.

`make build`, `make smoke`, `make emu-regression` i `make emu-controls` przeszły. Test regresyjny sprawdza realne listy ANTIC i wszystkie wiersze, oba bufory dla czterech położeń tła, 27 zestawów pozycji i celowania lufy, granice trafień 12 typów celów, kolejkę i limit fali, zmianę fali i zawartość BERLINB po załadowaniu z ATR. Osobny test przeszedł w emulatorze osiem fal i pociąg, wymuszając usuwanie aktywnych przeciwników w pamięci; sprawdza progresję, a nie umiejętność gry. ATR i XEX uruchomiono w Atari800 i obejrzano zrzuty. Standardowe `make emu` nie wystartowało na tym Macu z powodu braku `xvfb-run`; zastosowano osobny przechwyt SDL. Test bota jest symulacją modelu.

## Aktualizacja 0.2.2: walka na statycznych ekranach

Podczas chodu i walki panorama jest nieruchoma. Po usunięciu wrogów zaliczanych do fali i upływie licznika przejścia następna fala pojawia się na fragmencie przesuniętym o 8 bajtów (32 piksele gry). Kolejne fale korzystają z przesunięć 0, 8, 16 i 24 bajtów. Przy ładowaniu drugiego odcinka przesunięcie wraca do zera. Ciągłe przewijanie ANTIC odłożono; mechanika walki i podwójne buforowanie pozostają aktywne.

W historycznym benchmarku 0.2.2 chód był wymuszany przez zapis tylko jednego bajtu 16-bitowego `walkDir`; wcześniejszy wynik jednoczesnego Z i strzału 12,35 FPS nie jest miarodajny. Skorygowane porównanie zamieszczono wyżej.

`make build` i `make smoke` przeszły. `make emu` na tym Macu nie uruchamia się bez `xvfb-run`; obraz ATR uruchomiono osobno w Atari800 z przechwyceniem zrzutów. W monitorze emulatora wymuszono koniec fali i koniec pierwszego odcinka, sprawdzając odpowiednio przejścia do fali 2/przesunięcia 8 oraz odcinka 2/przesunięcia 0.

## 1. Cel
Natywny port przeglądarkowej gry **WALKER** (`walker_itch_v7`, HTML5/JS, inspiracja Amiga) na **Atari 8-bit 64 KB (800XL/65XE), PAL**, jako bootowalny **`.atr` Enhanced Density 130 KB** + `.xex`. Język: **Mad-Pascal + MADS**. Gra ma 4 strefy (BERLIN 1944, LA 2019, MIDDLE EAST, WAR 2420), każda 2 odcinki + boss.

## 2. Lokalizacje
| Co | Gdzie |
| --- | --- |
| Repo GitHub | https://github.com/hubertst77/walker-atari-8bit (gałąź `main`; binarki + zrzuty z CI na gałęzi `ci-artifacts`) |
| Repo lokalne (VM) | `/home/antigravity/hubertst77/walker-atari-8bit` |
| Oryginał JS (referencja) | `/home/antigravity/walker_src` (`game.js` 1846 l., `sound.js`, `art/`) |
| Toolchain lokalny | `/home/antigravity/toolchain/{Mad-Assembler,Mad-Pascal}` (budowane przez `scripts/build_local.sh`) |
| Najnowsze binarki | `build/walker.xex`, `build/walker.atr` (lokalnie) lub `ci-artifacts` |

## 3. Struktura repo
- `src/walker.pas` — cała gra: Display List, DLI, PMG, blitter z maską (`BlitMasked`), HUD, fale `BERLIN_WAVES`, ładowanie odcinka 2/2 przez `SIOV`, encje (płaskie tablice równoległe), pętla.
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
| Sterowanie | `Z`/`X` chód, `SPACE` strzał, `IJKL` / strzałki lub Joystick 1 celowanie, `P` pauza, `RETURN` restart |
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

## 9. Audyt wydajności i wyniki v0.2.1-stage1

Punktem odniesienia był `main` z commitu `65bf66f`. Pomiar wykonano w Atari800 7.2.1 (800XL, PAL, Altirra OS) na 60 pełnych iteracjach pętli pierwszej fali. Monitor odczytuje `RTCLOK` (bajty `$12–$14`) na granicach próby. Przypadki strzału i chodu wymuszają wejście w RAM emulatora. Turbo skraca czas oczekiwania na pomiar, a wynik wynika z emulowanych VBL.

| Scenariusz | `65bf66f` XEX | v0.2.1 ATR i XEX | Starszy `walker_native` XEX |
| --- | ---: | ---: | ---: |
| Postój | 8,31 | 16,39 | 50,00 |
| Ciągły strzał | 3,59 | 15,15 | 50,00 |
| Chód Z | 6,07 | 9,01 | 41,10 |
| Chód X | 6,07 | 9,01 | 46,88 |

Wartości w klatkach gry na sekundę. Starszy port ma inną scenę, limity encji oraz tempo animacji chodu. Używa LMS i HSCROL w podejściu, a X cofa Walkera bez cofania kamery. Wyniki nie opisują obciążenia późniejszych fal ani prawdziwego Atari. Zgłoszonych 0,5 FPS nie odtworzono w tej próbie.

- Pełny HUD kosztował najwięcej przy strzelaniu. Pomiar między zakończeniem rysowania encji a początkiem kolejnej iteracji dawał średnio około 9,6 VBL na iterację. Po zmianie etykiety pozostają w buforze, a heat, osłona, cyfry i komunikat aktualizują się niezależnie.
- Podczas chodu sama panorama wymaga 3200 bajtów kopiowania na każdą klatkę. Poprawka eliminuje większość pracy per wiersz oraz ponowne wypełnianie statycznych pasów przy każdej zmianie kamery. Sprzętowe przewijanie pozostaje głównym kierunkiem dalszej pracy.
- Listing bazowego buildu ujawnił BSS do `$99FB`, co przecina przydział PMG od `$9800`. Nowy BSS kończy się na `$9549`. Granica jest teraz weryfikowana w `make smoke`.

Zgodnie z aktualną decyzją użytkownika ciągłe przewijanie LMS/HSCROL odłożono: walka odbywa się na statycznym tle, a widok zmienia się po fali. Kolejne optymalizacje należy oceniać przez reakcję i równomierność rozgrywki, szczególnie w zatłoczonych scenach i podczas walki z pociągiem; około 20 FPS jest kierunkiem, a nie sztywnym warunkiem.

```sh
make build
make smoke
python3 tools/benchmark_fps.py build/walker.lst build/walker.xex
python3 tools/benchmark_fps.py build/walker.lst build/walker.atr
```

Lokalnie kompilacja i komplet smoke przeszły. Na macOS cel `make emu` zatrzymał się na braku `xvfb-run`. Osobny przebieg na Atari800 800XL PAL uruchomił XEX oraz ATR i wykonał zrzuty po Z i strzale z rzeczywistej obsługi SDL. Test z monitora wywołał ten sam kod SIOV używany przy zmianie odcinka i restarcie i potwierdził zgodność obu pasków po 5120 B z danymi dysku.
