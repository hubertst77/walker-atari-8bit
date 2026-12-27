# Przekazanie 0.3.0-gr15.38

- Nowe wybuchy, narysowane przez Codexa. Zniszczony czołg, ciężarówka lub wagon wybucha trzy razy: na środku, z lewej i z prawej.
- Z wysadzonej ciężarówki wylatują żołnierze, którzy jeszcze w niej siedzieli, najwyżej czterech naraz. Punktacja bez zmian.
- Wyrzucani żołnierze robią salto w ośmiu klatkach. Po wybuchu lecą wysoko, po zwykłym trafieniu nisko.
- Celownik namierza maszyny: najpierw nawiasy, potem mały pierścień. To tylko znak, strzały lecą tam, gdzie dawniej.
- War 2420: zimne wybuchy energetyczne, poduszkowiec w miejsce ciężarówki, nowy dron, pulsujące silniki statku i kule plazmy zamiast jego pocisków. Drugi dron fali staje nad robotem, przez pół sekundy pokazuje linię ostrzegawczą i strzela wiązką w dół. Można z niej zejść albo go zestrzelić.
- Nowe rysunki śmigłowców, czołgów, pociągu i trzech bossów.
- Kod obrazków i wczytywania stref leży na dyskietce i zajmuje pamięć tylko przy wczytywaniu.

Wolne 66 bajtów przed $9800.

Płynność (obrazów na sekundę, gr15.37 i teraz): statek 25,0 i 23,5, statek pod ogniem 24,3 i 21,5, fala War 2420 z dronem 24,7 i 23,3, wybuch ciężarówki 24,6 i 24,6.

Obrażenia automatu w kolejnych strefach (nie unika strzałów): HARD 508, 571, 702, 914; NORMAL 120, 120, 184, 242; EASY 42, 40, 27, 70.

Sprawdzone: 41 testów na Atari800 i A8 Web, w tym nowe tests/a8web/lock.mjs i effects.mjs. Porównanie obrazu klatka po klatce: 5794 klatki TV, 0 błędnych. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.37

- Nowe tła wszystkich czterech stref, narysowane przez Codexa od razu w rozdzielczości gry: zrujnowane kamienice i brama w Berlinie, palmy i wieżowce w Los Angeles, kopuły i minaret na Bliskim Wschodzie, rury i wieże w War 2420. Czyste kontury zamiast szumu z pomniejszonych grafik HTML.
- Berlin ma kolory: granatowe ruiny i ochrowe niebo zamiast szarości.
- Snajperzy stoją w narysowanych dla nich oknach, po dwa w każdym widoku.
- Najjaśniejszego koloru tło nie używa wcale, mają go tylko przeciwnicy, robot i wybuchy.

Wolny 1 bajt przed $9800. Przed następną funkcją najpierw odzyskać pamięć.

Sprawdzone: 19 testów Atari800 i testy A8 Web, w tym porównanie obrazu klatka po klatce. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.36

- Rozstawianie przeciwników na NORMAL i EASY, wzorem wersji na Amigę: pierwszy strzał w fali pada po ok. 4 s (EASY 4-6 s) zamiast po 1-1,6 s. Żołnierze z ciężarówki i spadochronów też najpierw się rozglądają. Przerwa między falami jest dłuższa.
- Tła stref 2-4 są ciemniejsze i spokojniejsze. Najjaśniejszy kolor mają tylko przeciwnicy, robot i wybuchy. Pas za głowami żołnierzy jest ciemny.
- Bliski Wschód bez dwóch słońc, które przewijały się razem z ulicą.
- Krew jaśniejsza i trochę większa. Żołnierze War 2420 są żółtawi zamiast czerwonawych, więc krew się od nich odcina. Na Bliskim Wschodzie są jaśniejsi.
- Zamówienie dla Codexa na nowe tła, czyste jak plansze między etapami: docs/GRAFIKA_DLA_CODEX.md.

Wolny 1 bajt przed $9800. Przed następną funkcją najpierw odzyskać pamięć.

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

Wolne przed $9800: 59 bajtów. Na dyskietce wolne 18 stron po 256 bajtów (4,5 KB).

Sprawdzone: 19 testów Atari800, testy A8 Web i nowy tests/a8web/hurt.mjs (pauza, dziury, iskry, dwa rodzaje śmierci), automat przeszedł całą kampanię. FPS z chodem i ogniem: fala 4 20,0 (gr15.30: 20,4), zagęszczona 21,3 (22,2), pociąg 22,2 (bez zmian). Liczenie masek kosztuje do 4% szybkości. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.30

- Nowe rysunki od Codex: pociąg pancerny w Berlinie (działo, wagon, lokomotywa), granatnik, strzelec z wyrzutnią i dron. Rozmiary bez zmian. Zamówienie na grafikę jest w całości zrealizowane.
- Wartości startowe fal z jednej tablicy, wspólne rysowanie wraków, ciał i obrazków z maską. Wolne 129 bajtów zamiast 25, zachowanie bez zmian.

Wolne przed $9800: 129 bajtów. Na dyskietce wolne 18 stron po 256 bajtów (4,5 KB).

Sprawdzone: 19 testów Atari800 i testy A8 Web. Stan po SpawnWave porównany z gr15.29 bajt po bajcie w 128 przypadkach (strefy, etapy, fale), bez różnic. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.29

- Czołg strzela z błyskiem: lufa się cofa, a u wylotu widać ogień, osobny rysunek w każdej strefie (Codex).
- Ostatni wrak płonie, a dym unosi się nad ogniem (Codex). Płomień ma kolor strefy i czarną krawędź, bez niej ginął na jasnym tle domów.
- Nowy test tests/a8web/tankfire.mjs. Wolne 25 bajtów przed $9800.

Na dyskietce wolne 18 stron po 256 bajtów (4,5 KB). Przed dodaniem czegokolwiek trzeba odzyskać pamięć, lista w docs/ANALIZA_ASM.md.

Sprawdzone: 19 testów Atari800 i testy A8 Web. FPS z ogniem: fala 4 20,4, zagęszczona 22,2, pociąg 22,2. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.28

- Nowy ekran wygranej od Codex: żołnierz z flagą nad miastem. Ekran tytułowy zostaje z robotem.
- Miny, czołgi, ciężarówkę, wieżę i lotnictwo rysuje jedna pętla w asm z tych samych tablic co trafienia. Obraz i prędkość bez zmian, wolne 296 bajtów zamiast 189.
- Nowy dokument docs/PLAN.md: co zostało do wersji 1.0.

Wolne przed $9800: 296 bajtów. Na dyskietce wolne 18 stron po 256 bajtów (4,5 KB).

Sprawdzone: 19 testów Atari800 i testy A8 Web. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.27

- Przed każdą strefą jest obrazek od Codex z nazwą miejsca: Berlin 1944, Los Angeles 2019, Middle East, War 2420. Strefa wczytuje się pod nim, potem gra czeka na ogień lub klawisz.
- Obrazek pojawia się w całości, a nie paskami. Do tego czasu ekran jest czarny z napisem LOADING.
- Śmigłowiec w War 2420 ma wyraźniejsze wirniki i ogon.
- Napisy i kolory ekranów leżą na dyskietce razem z obrazkami, więc cztery nowe ekrany kosztują razem 18 bajtów pamięci.

Wolne przed $9800: 189 bajtów. Na dyskietce wolne 18 stron po 256 bajtów (4,5 KB).

Na gałęzi codex-grafika są nowsze ekrany: tytuł z hełmem pilota i wygrana z flagą (art/codex/screens). Wygrana z flagą jest w grze od gr15.28, tytuł z hełmem nie.

Sprawdzone: 19 testów Atari800 i testy A8 Web; pictures.mjs przechodzi tytuł, wszystkie strefy i wygraną. Zmierzone w emulatorze bez skrótów SIO: obrazek po 3,6 s, obrazek i strefa razem 11,5 s. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.26

- Każda strefa ma już własne pojazdy i lotnictwo, 19 rysunków od Codex. Los Angeles: śmigłowiec, bombowiec i myśliwiec. Bliski Wschód: pick-up z karabinem, stary czołg, śmigłowiec, bombowiec i odrzutowiec. War 2420: poduszkowiec, niski czołg, śmigłowiec z dwoma wirnikami i bombowiec.
- Niebieskie kadłuby samolotów mają w każdej strefie własny kształt i wczytują się razem z pojazdami.

Wolne przed $9800: 207 bajtów. Na dyskietce wolne 110 stron po 256 bajtów (27 KB).

Sprawdzone: 19 testów Atari800 i testy A8 Web; test_emu_zones.py porównuje też niebieskie kadłuby z dyskietką. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.25

- Los Angeles ma własne pojazdy od Codex: opancerzoną furgonetkę i wóz szturmowy, z ruchem kół i gąsienic.
- Pojazdy i samoloty wczytują się teraz z dyskietki razem ze strefą, więc każda strefa może mieć własne. Bliski Wschód i War 2420 mają na razie te z Berlina. Kosztuje to 23 bajty pamięci.

Wolne przed $9800: 218 bajtów. Na dyskietce wolne 110 stron po 256 bajtów (27 KB).

Sprawdzone: 19 testów Atari800 i testy A8 Web; test_emu_zones.py porównuje też wczytane pojazdy z dyskietką. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.24

- Nowe dźwięki broni i wybuchów. Karabin ma krótki trzask i uderzenie zamiast zjeżdżającego tonu, wybuch ma huk i dudnienie przez 0,75 s zamiast 0,4 s, przegrzanie syczy jak para. Wysokość szumu jest lekko losowa, więc strzały nie brzmią identycznie.
- Karabin robota gra na innym kanale niż wybuchy, więc słychać go także w trakcie wybuchu.
- Obraz dyskietki ma 130 KB (Enhanced Density, 1040 sektorów po 128 bajtów) zamiast 180 KB. To format stacji Atari 1050.
- Trafienia w maszyny idą z jednej tablicy w asm, co zwolniło 254 bajty.
- Nowy dokument docs/ANALIZA_ASM.md: pomiar, gdzie idzie czas, i lista rzeczy do przepisania.

Wolne przed $9800: 241 bajtów. Na dyskietce wolne 122 strony po 256 bajtów (31 KB).

Sprawdzone: 19 testów Atari800 i testy A8 Web. Dźwięk zmierzony (głośność, barwa, długość), ale nikt go jeszcze nie ocenił ze słuchu. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.23

- Naprawione zamarzanie gry, które mogło się rzadko zdarzyć przy przejściu do następnej fali: adres przerwania obrazu był zmieniany w dwóch krokach i przerwanie mogło trafić między nie. Błąd był też w starszych wersjach.
- Żołnierz, który doszedł na pozycję, staje w rozkroku i celuje, a przy strzale widać błysk z karabinu. Wcześniej stał w pozie biegu.
- Granatnik i strzelec z wyrzutnią też celują w rozkroku.
- Obraz dyskietki ma 180 KB zamiast 360 KB.
- Skrypt budowania usuwa dziurę 279 bajtów, którą asembler zostawiał między kodem a danymi.

Wolne przed $9800: 116 bajtów.

Sprawdzone: 19 testów Atari800 i testy A8 Web; test_overlap.py pilnuje, żeby adres przerwania zmieniał się tylko przy wyłączonym przerwaniu. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.22

- Trzej bossowie są narysowani ręcznie przez Codex zamiast pomniejszani z wersji HTML: wieża i gąsienice spychacza, wyrzutnia i kabina ciężarówki, dysze statku. Dwaj naziemni są o jeden odcień jaśniejsi niż w paczce, bo ich ciemny kolor był taki sam jak tło.
- Wybuch to 6 rysowanych klatek od Codex: błysk, kula ognia, pierścień, rozpad, odłamki, dym. Odłamki i dym nie mają już czarnych plam wokół.
- Koła ciężarówki i gąsienice czołgu ruszają się podczas jazdy i stoją, gdy pojazd stoi.
- Nowe sylwetki samolotu i bombowca; żołnierze w biegu mają drugą nogę w innym kolorze.

Wolne przed $9800: 48 bajtów.

Sprawdzone: 19 testów Atari800 i testy A8 Web; steps.mjs sprawdza też, że koła zmieniają się razem z drogą. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.21

- Trafiony żołnierz nie zamienia się od razu w ciało: odrzuca go, uginają mu się nogi, osuwa się i pada (4 obrazki, 0,32 s). Pomysł, tempo i trzy nowe ciała pochodzą z paczki Walker GR15 Motion od Codex, cztery pozy są narysowane w stylu obecnych żołnierzy.
- Strącony snajper, spadochroniarz i wspinacz najpierw odchyla się do tyłu, a potem spada bezwładnie. Zachowuje kolor wojska.
- Nowe ekrany: tytułowy (robot, trzech żołnierzy, czerwony księżyc) i końcowy MISSION COMPLETE, oba od Codex.
- Usunięta druga klatka samolotu (była identyczna) i bombowca (różniła się jednym pikselem), co zwolniło 248 bajtów.

Nowe: FALLS, SP_FALL, test_emu_falls.py, test_emu_posters.py. Zamówienie na grafikę: docs/GRAFIKA_DLA_CODEX.md.

Sprawdzone: 19 testów Atari800, w tym dwa nowe od Codex (falls: śmierć krok po kroku we wszystkich trzech buforach, posters: oba ekrany), i testy A8 Web. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.20

- Żołnierze biegną w czterech fazach zamiast dwóch, faza zmienia się co 2 piksele drogi.
- Wspinacz na zmianę sięga lewą i prawą ręką.
- Pomysł na oba ruchy pochodzi z paczki Walker Motion od Codex, rysunki są w stylu obecnych żołnierzy.

Przed kolejnymi zmianami w kodzie trzeba zwolnić pamięć. Zamówienie na grafikę: docs/GRAFIKA_DLA_CODEX.md.

Sprawdzone: 17 testów Atari800 i testy A8 Web; steps.mjs porównuje teraz wszystkie cztery fazy. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.19

- Wieża strażnicza to teraz kratownica z platformą, a skrzynka ma biały krzyż. Oba rysunki pochodzą z paczki Walker Plus od Codex.
- Reszta tej paczki została sprawdzona w grze i odłożona: powstała na wersji 0.2.5, a żołnierze, czołg i ciężarówka są w obecnych kolorach mniej czytelne.

Wolne ok. 60 B przed $9800.

Sprawdzone: 17 testów Atari800 i testy A8 Web. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.18

- Ludzie narysowani od nowa: hełm, twarz, karabin i wyraźny krok. Dotyczy piechoty, snajperów, spadochroniarzy, wspinacza, granatnika, strzelca z wyrzutnią i leżących.
- Skrzynka z jasną ramką i krzyżem lepiej odcina się od tła.
- Czołg ma własny wrak (wieża i opadnięta lufa), wrak ciężarówki jest czytelniejszy: żebra plandeki i pusta kabina.
- Pomysły na ramkę skrzynki i osobne wraki pochodzą z paczki grafik Antigravity; same rysunki są nowe, bo paczka powstała pod starsze znaczenie kolorów.

Nowe: MEN, TANK_WRECK, TankWreck. Wolne ok. 60 B: przed większymi zmianami trzeba zwolnić pamięć.

Sprawdzone: 17 testów Atari800 i testy A8 Web, w tym aim i player. Test snajpera dostał nowy karabin i błysk. Test playthrough celował najwyżej w linię 30, a snajper w najwyższym oknie stoi w linii 24, więc część przebiegów stała na ostatniej fali (tak samo w gr15.17); teraz celuje od linii 20. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.17

- Strzał leci dokładnie do celownika i tam się kończy: ostatni krok trafia co do piksela w jego środek, z małym błyskiem. Wcześniej pocisk leciał tylko w jego kierunku, z zaokrągleniem, i przelatywał dalej.
- Pocisk leci krócej (5 kroków zamiast do 26). Wróg stojący na jego drodze nadal może oberwać, tak jak w wersji HTML.

Nowe: pshTx, pshTy, aim.mjs, player.mjs. Prototyp ulicy w trybie 320 punktów jest na gałęzi gr15-hires.

Sprawdzone: 17 testów Atari800 i wszystkie testy A8 Web, w tym dwa nowe: tests/a8web/aim.mjs (90 strzałów z trzech pozycji robota, każdy trafia w środek celownika) i tests/a8web/player.mjs (automatyczny gracz z joystickiem celuje we wrogów i przechodzi cały Berlin samymi strzałami). Test playthrough strzelał na oślep, więc teraz przesuwa celownik po ulicy. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.16

- Żołnierze, spadochroniarze i ludzik na robocie nie mają już czarnej otoczki.
- Krwi jest dużo mniej: małe plamy pod ciałami zamiast szerokich kałuż. Ciała leżą w kolorze munduru.
- Spokojniejsze tła: drobne plamki, które na dużym ekranie wyglądały jak szum, zlały się z otoczeniem (Berlin poniżej 7 pikseli, Bliski Wschód poniżej 5, Los Angeles i War 2420 poniżej 3).

Zmieniony tylko tools/gr15.py: calm(), BODIES, maski ludzi.

Sprawdzone: 17 testów Atari800 i wszystkie testy A8 Web. Kod gry się nie zmienił, tylko grafiki. Użytkownik potwierdził, że dźwięk działa. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.15

- Żołnierze kładą się pod ostrzałem. Gdy pocisk robota uderzy w ulicę albo trafi kogoś obok, mniej więcej połowa żołnierzy w promieniu kilku kroków pada na ziemię na ok. 2 s. Leżący nie idzie i nie strzela, ale trudniej go trafić: strzał nad nim chybia. Potem wstaje i walczy dalej.
- Grenadier i żołnierz z wyrzutnią nie kładą się.
- Odchudzony kod: krótsze wywołania dźwięków i ruch piechoty w asemblerze. Mimo nowej funkcji wolnego miejsca jest więcej: 206 B zamiast 132 B.

Nowe: Duck, NewSoldier, SPR_PRONE, tests/a8web/duck.mjs. PokeyPlay ma jeden parametr: dźwięk + 16 * priorytet.

Sprawdzone: 17 testów Atari800, wszystkie testy A8 Web i nowy test tests/a8web/duck.mjs (kto pada, kto nie, czy leżący stoi w miejscu i nie strzela, jaki strzał go trafia, czy wstaje). Porównanie obrazu klatka po klatce: 5654 klatki TV, 0 błędnych. FPS z chodem i ogniem: fala 4 19,23 (gr15.14: 19,35), zagęszczona 21,90 (21,74), pociąg 22,39 (22,39). Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u; trudności nie ocenił jeszcze człowiek.

## Wersja 0.3.0-gr15.14

- Żołnierze idą płynnie: co krok o 1 piksel. Wcześniej stali przez 4 kroki i przeskakiwali o 4 piksele. Nogi poruszają się zgodnie z przebytą drogą, a kto stoi, ten nie przebiera nogami.
- Czołg, śmigłowiec i dron też przesuwają się co piksel, ciężarówka co 2. Samolot i bombowiec zostały przy 4 pikselach, bo ich przesuwanie za bardzo spowalnia grę.

Nowe: far_men, ManShape, SPR_SNIPER, tests/a8web/steps.mjs. Sprite ma inne parametry.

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

Nowe: SpecialSoldier, NextDrone, UpdateDrone, Burst, tests/a8web/special.mjs. AimGun przepisany w asm.

Sprawdzone: 17 testów Atari800, wszystkie testy A8 Web i nowy test tests/a8web/special.mjs (każdy nowy wróg osobno: trafia biernego robota za podaną liczbę punktów i każdego da się zestrzelić lub ominąć). Porównanie obrazu klatka po klatce: 13 111 klatek TV, 0 błędnych. FPS z chodem i ogniem: fala 4 20,41, pociąg 22,39, zagęszczona 24,00. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u; trudności i dźwięku nie ocenił jeszcze człowiek.

Ograniczenia: wolne ok. 190 B przed $9800, więc żołnierze nie kładą się jeszcze pod ostrzałem.

## Wersja 0.3.0-gr15.12

- Najlepszy wynik zapisuje się na dyskietce (ostatni sektor obrazu) po GAME OVER i po wygranej, a ekran tytułowy go pokazuje. Zapis jest próbowany raz: dyskietka chroniona lub wyjęta nie zatrzymuje gry.
- Panel: SCORE zamiast PTS. Znaki leżą teraz w równych polach po 4 piksele.
- Naprawione: po ekranie tytułowym i po zmianie strefy pierwszy snajper był biały albo w kolorze poprzedniej strefy; pod panelem ekranu tytułowego były przypadkowe kreski.
- Panel i odczyt dyskietki napisane krócej: wolne ok. 1000 B (wcześniej 150), gra jest też trochę szybsza.

Nowe: DiskSector, BeforeDisk, AfterDisk, RecordBest, SaveBest, HudDigit, HudClear, tests/a8web/best.mjs. Usunięte: ClearHudField.

Sprawdzone: 17 testów Atari800, wszystkie testy A8 Web i nowy test zapisu (nowa dyskietka, zapis, ponowne uruchomienie, gorszy wynik, dyskietka chroniona, brak dyskietki; żaden inny sektor się nie zmienia). FPS z chodem i ogniem: fala 4 20,41 (gr15.11: 20,00), zagęszczona 23,81 (23,44), pociąg 22,39 (22,22). Zapis sprawdzono tylko w emulatorze A8 Web, nie na prawdziwej stacji. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

Ograniczenia: przy zapisie obraz staje na chwilę (z chronioną lub wyjętą dyskietką do ok. 2 s). XEX niczego nie zapisuje.

## Wersja 0.3.0-gr15.11

- Dym nie przeskakuje: to teraz okno na wzór 16 linii, który przesuwa się w górę i nie ma szwu. Wcześniej trzy osobne kłęby co 8 kroków zmieniały kształt.
- Mniej kodu: wspólny SetRow liczy adresy wierszy. Wolne ok. 150 B (wcześniej 25).

Sprawdzone: 17 testów Atari800, wszystkie testy A8 Web (także płynne przejścia w czterech strefach). FPS z chodem i ogniem: fala 4 20,00, zagęszczona 23,44, pociąg 22,22. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

## Wersja 0.3.0-gr15.10

- Płynne przewijanie między falami: 25 kroków na sekundę po 2 piksele, sprzętowo (LMS w każdej linii i HSCROL). Robot idzie w miejscu, a kroki nóg zgadzają się z przesuwem ulicy. Razem z ulicą jadą ciała i wraki.
- Przejście między falami trwa ok. 1,3 s ruchu (wcześniej 2 s), do drugiej części etapu ok. 4 s.
- Podczas przejścia broń stygnie. Stare miny, skrzynie i dym znikają.
- Naprawione: najlepszy wynik dzielił bajt pamięci z rozbryzgiem krwi i mógł pokazać złą liczbę (błąd od gr15.8). Przerwanie obrazu mogło też zepsuć jeden wiersz robota.
- Kod uruchamiany tylko raz przy starcie leży teraz tam, gdzie potem są duszki, więc nie zajmuje pamięci gry.

Nowe: WalkOn, tests/a8web/smooth.mjs, tests/test_overlap.py. Usunięte: RollStreet, RollRow, RollBody.

Sprawdzone: nowy test liczy oczekiwany obraz niezależnie od gry i porównuje każdą klatkę TV przejść we wszystkich czterech strefach: 3048 klatek, 0 błędnych, 0 rozerwanych; po przejściu panorama jest nienaruszona, a ulica przesunięta dokładnie o długość drogi. Do tego 17 testów Atari800 i pozostałe testy A8 Web. FPS w walce bez zmian: fala 4 20,00, zagęszczona 23,44, pociąg 22,06. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

Ograniczenia: na początku i na końcu przejścia robot staje na ok. 0,2 s (przygotowanie i powrót do buforów). W czasie przejścia nie działa sterowanie. Robot chodzi w prawo o 2 piksele krócej (do 134). Wolne ok. 25 B przed $9800.

## Wersja 0.3.0-gr15.9

- Przewijanie tła między falami: robot sam idzie do następnego widoku, a miasto przesuwa się po 4 piksele razem z ciałami, wrakami, minami i dymem. Panorama jest zapętlona, więc przejście do drugiej części etapu też jest ciągłe. Podczas walki tło stoi.
- Czołg, ciężarówka, mina i skrzynia narysowane od nowa: plandeka i pancerz mają kolor armii danej strefy, widać lufę, koła i szoferkę.
- Z ostatniego wraku unosi się dym. Gdy tarcza spadnie poniżej 30, dymi robot.
- Paski HEAT i SHD oraz kolejka wrogów w krótszym kodzie (ok. 700 B mniej).

Nowe: RollStreet, RollRow, RollBody, CleanStreet, panDue, SwapFlag, HAND i SMOKE w tools/gr15.py.

Sprawdzone: 17 testów Atari800, A8 Web bez błędnych klatek, sceny porównane z pełnym odrysowaniem, strzały bossów, tytuł i wygrana. Przewijanie: jeden krok (4 piksele) trwa ok. 6 ramek TV, czyli ok. 8 kroków na sekundę; przejście między falami trwa ok. 2 s, między częściami etapu ok. 4 s (po 8 pikseli). FPS z chodem i ogniem: fala 4 20,00 (gr15.8: 20,98), zagęszczona 23,44 (23,62), pociąg 22,06 (bez zmian). Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

Ograniczenia: przewijanie jest skokowe, nie płynne. Wolne ok. 80 B przed $9800.

## Wersja 0.3.0-gr15.8

- Pociąg pancerny wjeżdża z lewej strony zamiast pojawiać się na miejscu. Do zatrzymania nie strzela i nie da się go trafić.
- Lufa snajpera miga przez ok. pół sekundy przed strzałem.
- Najlepszy wynik od włączenia komputera: widać go obok GAME OVER.
- 700 B odzyskanej pamięci: najczęściej używane zmienne są na stronie zerowej, w miejscach, których system nie rusza przy odczycie dyskietki. Kod jest krótszy i odrobinę szybszy.

Nowe: trainIn, best, blok reset_page0. Monitor Atari800 po „m adres l1” wypisuje 16 wierszy, więc testy muszą czytać tylko wiersz zaraz po poleceniu.

Sprawdzone: 17 testów Atari800, A8 Web bez błędnych klatek, strzały i klawisze bossów, sceny porównane z pełnym odrysowaniem, tytuł i wygrana. FPS z chodem i ogniem: fala 4 20,98, zagęszczona 23,62, pociąg po zatrzymaniu 22,06. Podczas wjazdu pociągu (25 kroków) prędkość nie była mierzona osobno. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

Ograniczenia: najlepszy wynik znika po wyłączeniu. Wolne ok. 450 B przed $9800.

## Wersja 0.3.0-gr15.7

- Snajperzy i spadochroniarze mają kolor żołnierzy danej strefy, śmigłowiec, samolot i bombowiec są niebieskie z jasną krawędzią, jak w wersji HTML. Kolor dają gracze PMG P1–P3, wolni nad robotem: przerwanie DLI w linii 79 oddaje ich potem robotowi.
- Maszyny latające nie mają już czarnej ramki: obrys jest cienki, a przy wirniku go nie ma.
- Trafiony snajper, spadochroniarz i ludzik na robocie spada na ulicę i dopiero tam zostaje ciało. Żołnierz trafiony na ulicy wylatuje w górę i pada. Strącone maszyny spadają w ogniu i zostawiają wrak.
- Szybciej: nogi robota i wagony pociągu nie są rysowane od nowa, gdy nic ich nie dotknęło; krótsza pętla odtwarzania tła.

Nowe: Tint, Drop, Landed, TickFalls, ForgetCars, dli_front w InstallDLI, tests/a8web/untouched.mjs.

Sprawdzone: 17 testów Atari800, A8 Web 7937 klatek bez błędnych (test zna teraz graczy nad robotem), nowy test porównuje 60 scen, w tym 44 z pociągiem, z pełnym odrysowaniem. FPS z chodem i ogniem: fala 4 20,83 (gr15.6: 21,58), zagęszczona 23,26 (23,62), pociąg 22,06 (20,69). Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

Ograniczenia: od linii 79 do 114 gracze należą do robota, więc spadochroniarz jest tam przez ok. 1,3 s szary, a spadający żołnierz przez chwilę biały. Kolor dostają naraz trzy cele nad robotem; samolot lub bombowiec, dla którego zabraknie gracza, jest szary. Przed $9800 zostało ok. 20 B.

## Wersja 0.3.0-gr15.6

- Krew: czerwony rozbryzg przy trafieniu (pociski PMG M2 i M3) i kałuże pod ciałami. Osobne przerwanie DLI zmienia kolor 3 na czerwony od linii 129.
- Ciała żołnierzy, plamy po rozdeptaniu i wraki czołgów, ciężarówek, wież, wagonów i bossów naziemnych zostają na ulicy do zmiany widoku. Są wmalowane w tło, więc dalej nic nie kosztują.
- Ekran tytułowy i ekran wygranej z wynikiem po War 2420, wczytywane z dyskietki. Czekają na przycisk ognia lub klawisz. Przegrana to nadal GAME OVER.
- Nadal 64 KB. Rysunek i maska robota zapisane jako numery 50 par bajtów zamiast dwóch tablic: 1,7 KB mniej. Wspólny test trafień w asemblerze. Wolne ok. 600 B.

Nowe: tools/pictures.py, tests/a8web/pictures.mjs, build/walker-test.atr (testy), Decal, Wreck, SoldierDown(x, y), Hit, HitMachine, ShowPicture w src/walker.pas. Lokalnie da się budować: apt install fpc, potem scripts/build_local.sh.

Sprawdzone: 17 testów Atari800, A8 Web bez błędnych klatek (także pas krwi), nowy test ekranów tytułu i wygranej (wczytanie, czekanie na puszczenie i wciśnięcie ognia, wynik, powrót do Berlina z zerem). FPS z chodem i ogniem: fala 4 21,58 (gr15.5: 22,56), zagęszczona 23,62 (24,00), pociąg 20,69 (bez zmian). Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

Ograniczenia: żołnierz trafiony wysoko w powietrzu i strącony śmigłowiec lub samolot nie zostawiają ciała ani wraku. XEX nie ma dyskietki, więc nie pokazuje ekranu tytułowego ani wygranej.

## Wersja 0.3.0-gr15.5

- Pociąg pancerny narysowany od nowa: wagony z działami, kryte wagony i lokomotywa, 24 linie zamiast 14, z nitami, szczelinami, kołami i sprzęgami.
- Bossowie strzelają z luf. Wcześniej druga rakieta wyrzutni startowała ze środka ciężarówki, pocisk był widoczny dopiero po pierwszym kroku, a statek w ruchu strzelał 4 piksele obok działa.
- Rakiety wyrzutni wylatują kolejno z górnego i dolnego rzędu rur, wznoszą się i opadają łukiem. Są białe i cztery razy szersze od zwykłych pocisków. Statek strzela seriami po dwa z działa na dziobie.
- Błysk u wylotu lufy każdego bossa. Lufa spychacza jest ciągła i odcina się od tła.
- W pociągu strzelają dwa wagony z widocznymi działami, co 40 kroków (wcześniej trzy co 60).

Nowe pliki i miejsca: TRAIN i train_cars w tools/gr15.py, BossShot i MuzzleFlash w src/walker.pas, kontrola punktu strzału w tests/a8web/boss.mjs.

Sprawdzone: 17 testów Atari800 i A8 Web bez błędnych klatek. Nowy test sprawdza, że każdy strzał każdego z czterech bossów zaczyna się dokładnie u wylotu narysowanej lufy. FPS z chodem i ogniem: pociąg 20,69 (gr15.4: 22,39), fala 4 22,56 (22,39), zagęszczona 24,00 (bez zmian). Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u; trudności nie ocenił człowiek.

## Wersja 0.3.0-gr15.4

Bossowie: tabela BOSSES i boss_sprite w tools/gr15.py. Dane 768 bajtów leżą w $9800–$9AFF (część obszaru PMG, której ANTIC nie używa), w Berlinie jest tam wagon. Strefa na dysku ma teraz 48 sektorów, ZONE_INFO 71 bajtów. Uwaga: Mad-Pascal zwija ZONE_INFO[stała] do wartości z kompilacji, więc parametry bossa kopiuje pętla do bossPar.

Stan gry leży w $0400–$065C. Dźwięk: src/wsound.pas, PokeyTick wołany tylko z VBI. Testy: tests/a8web/boss.mjs (klawisze E, 1–4), tests/a8web/sound.mjs (nagranie efektów).

Ręcznie na Macu z gałęzi gr15: Makefile oraz .github/workflows.

---

# Przekazanie 0.3.0-gr15.3

Gałąź gr15. Strefy: tabela ZONES i zone_panorama w tools/gr15.py, wynik assets_bin/campaign.bin (4 × 45 sektorów), na ATR drugi wpis katalogu. Wczytuje LoadZone/LoadBlock w walker.pas: ROM włączany tylko na czas SIOV, bufor sektora $0700. ZONE_INFO (51 bajtów) zawiera widoki, okna snajperów, kolory i nazwę.

Tablice wrogów są teraz w $0480–$052F, więc testy zrzucają pamięć od $0000. Nowe testy: tests/test_emu_zones.py, tests/a8web/eject.mjs, w check.mjs opcje --hop i --hold.

Ręcznie na Macu z gałęzi gr15: Makefile oraz .github/workflows.

---

# Przekazanie 0.3.0-gr15.2

Gałąź gr15. Kontrola A8 Web: katalog roboczy z `npm i @sfotty-pie/a8`, os.rom i basic.rom z repozytorium cyco130/sfotty-pie, potem `node tests/a8web/check.mjs build/walker.atr build/walker.lst 8000`. Reszta jak w 0.3.0-gr15.1.

---

# Przekazanie 0.3.0-gr15.1

Gałąź gr15 repozytorium hubertst77/walker-atari-8bit. Gałąź gr8-claude kończy się na stabilnym 0.2.5-gr8.6, main nietknięty. Architektura w docs/GR15.md, jądro bez ROM-u i trzy bufory w docs/GR8.md (sekcja gr8.6).

Grafikę generuje tools/gr15.py (numpy, Pillow) z art/html i art/berlin-route-mono.png; nie edytować stage1_assets.inc ani high_ram.bin ręcznie. tools/gr8.py zostaje tylko dla starej linii.

Podgląd: tools/real_shots.py (zrzuty Atari800 z ośmiu fal), tools/scene_shots.py (arkusze z pamięci).

Ręcznie na Macu z gałęzi gr15: Makefile oraz .github/workflows (pliki chronione przed zdalnym zapisem).

---

# Przekazanie GR.8.6

Wydanie w releases/0.2.5-gr8.6. Opis architektury, mapa pamięci i pomiary na początku GR8.md. Uwaga: opis pamięci w CLAUDE_CODE.md (dirty $1E88, ROW_ADDR $BD6A, dwa bufory, ładowanie BERLINB przez SIO) dotyczy gr8.3 i jest nieaktualny.

Pułapki: ROM jest wyłączony, więc nie wolno wołać procedur OS (SIOV, CIOV). Nazwy parametrów procedur nie mogą dublować LEG i NUM, bo testy szukają pierwszego symbolu. Bufor 2 przeskakuje nad I/O.

Nie uruchomiono: VM (wymaga macOS), A8 Web, prawdziwego Atari, oryginalnego ROM-u.

Ręcznie na Macu z gałęzi gr8-claude: Makefile, .github/workflows/regression.yml i .github/workflows/build.yml (pliki chronione przed zdalnym zapisem).

Najbliższy krok: czytelność walki (zadanie 3).

---

# Przekazanie GR.8.5

Wydanie w releases/0.2.5-gr8.5 (XEX, ATR, ZIP źródeł, zrzuty, logi, SHA256SUMS). Zmiany i pomiary na początku GR8.md. Źródła: gałąź gr8-claude repozytorium hubertst77/walker-atari-8bit, main nietknięty.

Zgłoszenie użytkownika „gra zatrzymuje się przy wybuchu bomby wspinacza” odtworzono w emulatorze. To była śmierć na ostatnim życiu, bez zawieszenia programu; RETURN działał z obu stref.

Sprawdzono: smoke, 14 z 14 testów regresji, PMG, start ATR i XEX, zrzuty końca gry dla obu nośników. Nie uruchomiono: VM (tests/vm wymaga macOS), A8 Web, ręcznej rozgrywki, pełnej kampanii bez usuwania wrogów.

Ręcznie na Macu (pliki chronione przed zdalnym zapisem): Makefile i .github/workflows/regression.yml skopiować z gałęzi gr8-claude. Bez tego lokalne make emu-regression pominie cztery nowe testy (walk_limit, gun_walk, multihit, game_over).

Najbliższy krok: odzyskać pamięć, potem zadanie 3.

---

# Przekazanie GR.8.4

Wersja 0.2.5-gr8.4, wydanie w releases/0.2.5-gr8.4 (XEX, ATR, ZIP źródeł, SHA256SUMS, logi testów). Zmiana: robot przyparty do granicy chodu przy trzymanym Z/X rysuje pozę spoczynku zamiast zamrożonego kroku (zmienna walkMoved w walker.pas, test tests/test_emu_walk_limit.py).

Jak to sprawdzono: wszystko w GitHub Actions, nie na tym Macu. Repo hubertst77/walker-atari-8bit, gałąź gr8-claude. Build (fpc, MADS, Mad-Pascal z git), smoke, 11 z 11 testów regresji i pomiar FPS dla ATR i XEX w Atari800 zbudowanym ze źródeł. Nowy test oblewa na kodzie gr8.3 i przechodzi po poprawce (sprawdzone w CI). Nie uruchomiono: VM (tests/vm), A8 Web w Chrome, ręcznej rozgrywki ani pełnej kampanii. Zadanie 1 (osiem faz na zrzutach) wykonano tylko w części dotyczącej granicy. Zadanie 2: symulacja pokazała 100% trafień w cel i około 2% przeskoków przy celowniku obok celu, bez zmiany kodu.

Do zrobienia ręcznie na Macu (zdalne narzędzia nie mogą zapisać chronionych plików): dopisać w Makefile pod emu-regression linię `$(PYTHON) tests/test_emu_walk_limit.py` po test_emu_wave_limit.py oraz skopiować .github/workflows/regression.yml z repo (gałąź gr8-claude). Jeśli ma być użyty lokalnie make emu-regression, najpierw ta linia.

Benchmark: wyniki z chodem wzrosły (fala 4 z chodem i ogniem 19,87, pociąg 21,28), bo test trzyma Z aż do granicy, gdzie robot stoi w taniej pozie. Swobodny chód nie przyspieszył. Pliki z CI różnią się od lokalnych kompilacji gr8.3 o kilka bajtów (inna wersja Mad-Pascala).

Najbliższy krok: ocena ośmiu faz chodu i serii ognia na zrzutach, potem zadania 3 i 4.

---

# Przekazanie GR.8.3

Stan stabilny w releases/0.2.5-gr8.3. Instrukcja kontynuacji w CLAUDE_CODE.md, wyniki w GR8.md. Po make assets, make build i make smoke wykonano make emu-pmg i make emu-controls. Wszystkie skrypty celu emu-regression uruchomiono równolegle, dzieląc 12 przypadków walki na cztery grupy. Do tego testy VM i A8 Web dla obu nośników. Ostatnie poprawki dotyczyły połączenia tylnej nogi i kompensacji kroku. Pozostaje ocena ośmiu kolejnych faz, zatrzymania na granicy i dynamicznych trafień. Nie przetestowano ręcznie całej kampanii.

## Sesja Claude, 2026-12-25 (bez zmian w kodzie gry)

Wersja bez zmian: 0.2.5-gr8.3. Kodu gry nie zmieniałem.

Środowisko: sandbox Claude nie ma fpc ani atari800, a Terminal w computer use pozwala tylko klikać. Dlatego kompilację i testy uruchamiam w GitHub Actions.

- Repo: https://github.com/hubertst77/walker-atari-8bit, gałąź `gr8-claude` (main nietknięty, był na 0.2.0-stage1). Gałąź zawiera źródła gr8.3 z tego katalogu bez tests/vm.
- Workflow `Build Atari 8-bit ATR` (build.yml, ręcznie): zbudował XEX i ATR, smoke i test zrzutów atari800 przeszły. Pliki różnią się od releases/0.2.5-gr8.3 o 12 bajtów (zamiana par adresów $84/$85 z $8C/$8D), co wygląda na inną wersję Mad-Pascala. Nie zweryfikowałem tego.
- Workflow `Regression and FPS` (regression.yml, push na gr8-claude): atari800 budowany ze źródeł z -rdynamic (pakiet Ubuntu nie eksportuje MEMORY_mem). Przeszło 10/10: emu-controls, renderer, restore, blit, gun, sniper, shots, wave_limit, combat, campaign. FPS zgodny z dokumentacją gr8.3: 24,39 start, 23,62 dense zfire, 17,96/18,07 wave4 zfire, 19,48 pociąg zfire, 18,63 wave4 fire. Wyniki i logi: gałąź `ci-regression`.
- Nie uruchomiono: testy VM (tests/vm), A8 Web w Chrome, ręcznej rozgrywki, oceny ośmiu faz chodu na zrzutach.

Najbliższy krok: zadania 1 i 2 z CLAUDE_CODE.md (fazy chodu, celność) na zrzutach z emulatora w CI, potem wydanie 0.2.5-gr8.4.
