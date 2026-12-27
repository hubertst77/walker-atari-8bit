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

---

# Walker 0.3.0-gr15.37

- Nowe tła wszystkich czterech stref, narysowane przez Codexa od razu w rozdzielczości gry: zrujnowane kamienice i brama w Berlinie, palmy i wieżowce w Los Angeles, kopuły i minaret na Bliskim Wschodzie, rury i wieże w War 2420. Czyste kontury zamiast szumu z pomniejszonych grafik HTML.
- Berlin ma kolory: granatowe ruiny i ochrowe niebo zamiast szarości.
- Snajperzy stoją w narysowanych dla nich oknach, po dwa w każdym widoku.
- Najjaśniejszego koloru tło nie używa wcale, mają go tylko przeciwnicy, robot i wybuchy.

Sprawdzone: 19 testów Atari800 i testy A8 Web, w tym porównanie obrazu klatka po klatce. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.36

- Rozstawianie przeciwników na NORMAL i EASY, wzorem wersji na Amigę: pierwszy strzał w fali pada po ok. 4 s (EASY 4-6 s) zamiast po 1-1,6 s. Żołnierze z ciężarówki i spadochronów też najpierw się rozglądają. Przerwa między falami jest dłuższa.
- Tła stref 2-4 są ciemniejsze i spokojniejsze. Najjaśniejszy kolor mają tylko przeciwnicy, robot i wybuchy. Pas za głowami żołnierzy jest ciemny.
- Bliski Wschód bez dwóch słońc, które przewijały się razem z ulicą.
- Krew jaśniejsza i trochę większa. Żołnierze War 2420 są żółtawi zamiast czerwonawych, więc krew się od nich odcina. Na Bliskim Wschodzie są jaśniejsi.
- Zamówienie dla Codexa na nowe tła, czyste jak plansze między etapami: docs/GRAFIKA_DLA_CODEX.md.

Obrażenia automatu w kolejnych strefach (nie unika strzałów): HARD 540, 598, 756, 841; NORMAL 126, 127, 122, 215; EASY 42, 45, 27, 48.

Sprawdzone: 19 testów Atari800 i testy A8 Web. Porównanie obrazu klatka po klatce: 5724 klatki TV, 0 błędnych. Automat przeszedł kampanię na każdym poziomie. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.35

- Trzy poziomy trudności: HARD to dotychczasowa gra, NORMAL i EASY są nowe. Wybór na ekranie tytułowym drążkiem w lewo i w prawo albo klawiszem D (na początku NORMAL). D działa też w trakcie gry, poziom widać w panelu obok tarczy. Po zmianie w grze skład fali zmienia się od następnej fali.
- NORMAL i EASY: najwyżej 4 i 3 przeciwników naraz zamiast 6, lżejsze fale, 3 i 2 pociski naraz zamiast 4, obrażenia mniejsze o 25% i 50%, 4 i 5 żyć.
- NORMAL i EASY: pociski lecą wolniej, więc można z nich zejść, i można je zestrzelić karabinem.
- Wspinacz nadbiegający od prawej ma klatki biegu, wspina się dopiero na linie.
- Samolot, bombowiec, bomby, początek fali i ruch celownika w asm. Wolne 43 bajty.

Obrażenia automatu w kolejnych strefach (nie unika strzałów): HARD 480, 616, 722, 783; NORMAL 216, 256, 250, 404; EASY 44, 55, 82, 118.

Sprawdzone: 19 testów Atari800, testy A8 Web i nowy tests/a8web/levels.mjs. Porównanie obrazu klatka po klatce: 5724 klatki TV, 0 błędnych. Automat przeszedł kampanię na każdym poziomie. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.34

- Płonący żołnierz: z wybuchającego czołgu, ciężarówki lub wieży czasem wybiega człowiek w płomieniach, ucieka z rękami w górze, osuwa się i zostaje na ulicy. Nie strzela i nie liczy się do fali ani do wyniku.
- Bossowie stref 2-4 niszczeją: przy 26 i 13 punktach wybuch wyrywa po dwie dziury w pancerzu, od pierwszej unosi się nad nimi dym. Przy powtórzeniu strefy boss jest znów cały. Pociąg w Berlinie jak dotąd traci wagony.
- Jedna funkcja Part zamiast trzech procedur dzielenia z biblioteki Pascala, prostsze rysowanie strzałów. Wolne 25 bajtów.

Sprawdzone: 19 testów Atari800, testy A8 Web i nowy tests/a8web/damage.mjs (dziury, naprawa po GAME OVER, płonący). Porównanie obrazu klatka po klatce: 5724 klatki TV, 0 błędnych. Automat przeszedł dwie kampanie z rzędu. FPS z chodem i ogniem: fala 4 18,6 z płonącym na ekranie, 19,7 bez niego (gr15.33: 19,6), zagęszczona 22,2, pociąg 21,9. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.33

- Wybuch czołgu, ciężarówki, miny lub wieży rozrzuca stojących obok żołnierzy na obie strony. Każdy z nich daje 100 punktów.
- Gdy robot rusza na żołnierzy, najbliżsi zawracają i uciekają z rękami w górze. Nie strzelają wtedy, a stojących tuż przy robocie szarża nadal dogania.
- Duży wybuch wstrząsa obrazem: krótko przy czołgu i wagonie, dłużej przy śmierci bossa i robota.
- Naprawione: obok leżącego żołnierza bywała zielona kreska (błąd gr15.31 i gr15.32).
- Pociski wrogów i podział drogi strzału robota w asm, cztery zmienne zmniejszone do bajtu. Wolne 137 bajtów zamiast 57.

Sprawdzone: 19 testów Atari800, testy A8 Web i nowy tests/a8web/blast.mjs (rozrzut, wstrząs, panika). Porównanie obrazu klatka po klatce, teraz także w trakcie wstrząsu: 5724 klatki TV, 0 błędnych. Automat przeszedł całą kampanię. FPS z chodem i ogniem: fala 4 19,6 (gr15.31: 20,0), zagęszczona 22,1 (21,3), pociąg 22,2. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.32

- Trzech na czterech trafionych na ulicy żołnierzy wylatuje w powietrze (wcześniej co drugi). Czwarty osuwa się jak dotąd.

Sprawdzone: 19 testów Atari800 i testy A8 Web; tests/a8web/hurt.mjs liczy, że wylatuje 6 z 8. Reszta bez zmian od gr15.31. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.31

- Klawisz P zatrzymuje grę (napis PAUSE), dowolny klawisz ją wznawia. Dźwięk w tym czasie milczy.
- Robot z tarczą poniżej 60 ma dziury w pancerzu i sypie iskrami, poniżej 30 dodatkowo dymi jak dotąd. Skrzynka z zapasami naprawia go także na obrazku.
- Żołnierze biegną w ośmiu klatkach zamiast czterech: pełne dwa kroki, ugięcie nogi, lot nad ziemią i ruch karabinu. Co drugi strzela z klęku, padając widać rzut na ziemię, wstając klęk. Co drugi trafiony na ulicy wylatuje w powietrze i koziołkuje.
- Rysunki ludzi nie mają już masek, gra liczy je w locie (procedura Pose). Klatka zajmuje 20 bajtów zamiast 40. Trafienia w ludzi są we wspólnej tablicy z maszynami, sterowanie w jednej tablicy kierunków.

Sprawdzone: 19 testów Atari800, testy A8 Web i nowy tests/a8web/hurt.mjs (pauza, dziury, iskry, dwa rodzaje śmierci), automat przeszedł całą kampanię. FPS z chodem i ogniem: fala 4 20,0 (gr15.30: 20,4), zagęszczona 21,3 (22,2), pociąg 22,2 (bez zmian). Liczenie masek kosztuje do 4% szybkości. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.30

- Nowe rysunki od Codex: pociąg pancerny w Berlinie (działo, wagon, lokomotywa), granatnik, strzelec z wyrzutnią i dron. Rozmiary bez zmian. Zamówienie na grafikę jest w całości zrealizowane.
- Wartości startowe fal z jednej tablicy, wspólne rysowanie wraków, ciał i obrazków z maską. Wolne 129 bajtów zamiast 25, zachowanie bez zmian.

Sprawdzone: 19 testów Atari800 i testy A8 Web. Stan po SpawnWave porównany z gr15.29 bajt po bajcie w 128 przypadkach (strefy, etapy, fale), bez różnic. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.29

- Czołg strzela z błyskiem: lufa się cofa, a u wylotu widać ogień, osobny rysunek w każdej strefie (Codex).
- Ostatni wrak płonie, a dym unosi się nad ogniem (Codex). Płomień ma kolor strefy i czarną krawędź, bez niej ginął na jasnym tle domów.
- Nowy test tests/a8web/tankfire.mjs. Wolne 25 bajtów przed $9800.

Sprawdzone: 19 testów Atari800 i testy A8 Web. FPS z ogniem: fala 4 20,4, zagęszczona 22,2, pociąg 22,2. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.28

- Nowy ekran wygranej od Codex: żołnierz z flagą nad miastem. Ekran tytułowy zostaje z robotem.
- Miny, czołgi, ciężarówkę, wieżę i lotnictwo rysuje jedna pętla w asm z tych samych tablic co trafienia. Obraz i prędkość bez zmian, wolne 296 bajtów zamiast 189.
- Nowy dokument docs/PLAN.md: co zostało do wersji 1.0.

Sprawdzone: 19 testów Atari800 i testy A8 Web. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.27

- Przed każdą strefą jest obrazek od Codex z nazwą miejsca: Berlin 1944, Los Angeles 2019, Middle East, War 2420. Strefa wczytuje się pod nim, potem gra czeka na ogień lub klawisz.
- Obrazek pojawia się w całości, a nie paskami. Do tego czasu ekran jest czarny z napisem LOADING.
- Śmigłowiec w War 2420 ma wyraźniejsze wirniki i ogon.
- Napisy i kolory ekranów leżą na dyskietce razem z obrazkami, więc cztery nowe ekrany kosztują razem 18 bajtów pamięci.

Sprawdzone: 19 testów Atari800 i testy A8 Web; pictures.mjs przechodzi tytuł, wszystkie strefy i wygraną. Zmierzone w emulatorze bez skrótów SIO: obrazek po 3,6 s, obrazek i strefa razem 11,5 s. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.26

- Każda strefa ma już własne pojazdy i lotnictwo, 19 rysunków od Codex. Los Angeles: śmigłowiec, bombowiec i myśliwiec. Bliski Wschód: pick-up z karabinem, stary czołg, śmigłowiec, bombowiec i odrzutowiec. War 2420: poduszkowiec, niski czołg, śmigłowiec z dwoma wirnikami i bombowiec.
- Niebieskie kadłuby samolotów mają w każdej strefie własny kształt i wczytują się razem z pojazdami.

Sprawdzone: 19 testów Atari800 i testy A8 Web; test_emu_zones.py porównuje też niebieskie kadłuby z dyskietką. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.25

- Los Angeles ma własne pojazdy od Codex: opancerzoną furgonetkę i wóz szturmowy, z ruchem kół i gąsienic.
- Pojazdy i samoloty wczytują się teraz z dyskietki razem ze strefą, więc każda strefa może mieć własne. Bliski Wschód i War 2420 mają na razie te z Berlina. Kosztuje to 23 bajty pamięci.

Sprawdzone: 19 testów Atari800 i testy A8 Web; test_emu_zones.py porównuje też wczytane pojazdy z dyskietką. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.24

- Nowe dźwięki broni i wybuchów. Karabin ma krótki trzask i uderzenie zamiast zjeżdżającego tonu, wybuch ma huk i dudnienie przez 0,75 s zamiast 0,4 s, przegrzanie syczy jak para. Wysokość szumu jest lekko losowa, więc strzały nie brzmią identycznie.
- Karabin robota gra na innym kanale niż wybuchy, więc słychać go także w trakcie wybuchu.
- Obraz dyskietki ma 130 KB (Enhanced Density, 1040 sektorów po 128 bajtów) zamiast 180 KB. To format stacji Atari 1050.
- Trafienia w maszyny idą z jednej tablicy w asm, co zwolniło 254 bajty.
- Nowy dokument docs/ANALIZA_ASM.md: pomiar, gdzie idzie czas, i lista rzeczy do przepisania.

Sprawdzone: 19 testów Atari800 i testy A8 Web. Dźwięk zmierzony (głośność, barwa, długość), ale nikt go jeszcze nie ocenił ze słuchu. Nie uruchomiono prawdziwego Atari, prawdziwej stacji 1050 ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.23

- Naprawione zamarzanie gry, które mogło się rzadko zdarzyć przy przejściu do następnej fali: adres przerwania obrazu był zmieniany w dwóch krokach i przerwanie mogło trafić między nie. Błąd był też w starszych wersjach.
- Żołnierz, który doszedł na pozycję, staje w rozkroku i celuje, a przy strzale widać błysk z karabinu. Wcześniej stał w pozie biegu.
- Granatnik i strzelec z wyrzutnią też celują w rozkroku.
- Obraz dyskietki ma 180 KB zamiast 360 KB.
- Skrypt budowania usuwa dziurę 279 bajtów, którą asembler zostawiał między kodem a danymi.

Sprawdzone: 19 testów Atari800 i testy A8 Web; test_overlap.py pilnuje, żeby adres przerwania zmieniał się tylko przy wyłączonym przerwaniu. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.22

- Trzej bossowie są narysowani ręcznie przez Codex zamiast pomniejszani z wersji HTML: wieża i gąsienice spychacza, wyrzutnia i kabina ciężarówki, dysze statku. Dwaj naziemni są o jeden odcień jaśniejsi niż w paczce, bo ich ciemny kolor był taki sam jak tło.
- Wybuch to 6 rysowanych klatek od Codex: błysk, kula ognia, pierścień, rozpad, odłamki, dym. Odłamki i dym nie mają już czarnych plam wokół.
- Koła ciężarówki i gąsienice czołgu ruszają się podczas jazdy i stoją, gdy pojazd stoi.
- Nowe sylwetki samolotu i bombowca; żołnierze w biegu mają drugą nogę w innym kolorze.

Sprawdzone: 19 testów Atari800 i testy A8 Web; steps.mjs sprawdza też, że koła zmieniają się razem z drogą. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.21

- Trafiony żołnierz nie zamienia się od razu w ciało: odrzuca go, uginają mu się nogi, osuwa się i pada (4 obrazki, 0,32 s). Pomysł, tempo i trzy nowe ciała pochodzą z paczki Walker GR15 Motion od Codex, cztery pozy są narysowane w stylu obecnych żołnierzy.
- Strącony snajper, spadochroniarz i wspinacz najpierw odchyla się do tyłu, a potem spada bezwładnie. Zachowuje kolor wojska.
- Nowe ekrany: tytułowy (robot, trzech żołnierzy, czerwony księżyc) i końcowy MISSION COMPLETE, oba od Codex.
- Usunięta druga klatka samolotu (była identyczna) i bombowca (różniła się jednym pikselem), co zwolniło 248 bajtów.

Sprawdzone: 19 testów Atari800, w tym dwa nowe od Codex (falls: śmierć krok po kroku we wszystkich trzech buforach, posters: oba ekrany), i testy A8 Web. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.20

- Żołnierze biegną w czterech fazach zamiast dwóch, faza zmienia się co 2 piksele drogi.
- Wspinacz na zmianę sięga lewą i prawą ręką.
- Pomysł na oba ruchy pochodzi z paczki Walker Motion od Codex, rysunki są w stylu obecnych żołnierzy.

Sprawdzone: 17 testów Atari800 i testy A8 Web; steps.mjs porównuje teraz wszystkie cztery fazy. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.19

- Wieża strażnicza to teraz kratownica z platformą, a skrzynka ma biały krzyż. Oba rysunki pochodzą z paczki Walker Plus od Codex.
- Reszta tej paczki została sprawdzona w grze i odłożona: powstała na wersji 0.2.5, a żołnierze, czołg i ciężarówka są w obecnych kolorach mniej czytelne.

Sprawdzone: 17 testów Atari800 i testy A8 Web. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.18

- Ludzie narysowani od nowa: hełm, twarz, karabin i wyraźny krok. Dotyczy piechoty, snajperów, spadochroniarzy, wspinacza, granatnika, strzelca z wyrzutnią i leżących.
- Skrzynka z jasną ramką i krzyżem lepiej odcina się od tła.
- Czołg ma własny wrak (wieża i opadnięta lufa), wrak ciężarówki jest czytelniejszy: żebra plandeki i pusta kabina.
- Pomysły na ramkę skrzynki i osobne wraki pochodzą z paczki grafik Antigravity; same rysunki są nowe, bo paczka powstała pod starsze znaczenie kolorów.

Sprawdzone: 17 testów Atari800 i testy A8 Web, w tym aim i player. Test snajpera dostał nowy karabin i błysk. Test playthrough celował najwyżej w linię 30, a snajper w najwyższym oknie stoi w linii 24, więc część przebiegów stała na ostatniej fali (tak samo w gr15.17); teraz celuje od linii 20. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.17

- Strzał leci dokładnie do celownika i tam się kończy: ostatni krok trafia co do piksela w jego środek, z małym błyskiem. Wcześniej pocisk leciał tylko w jego kierunku, z zaokrągleniem, i przelatywał dalej.
- Pocisk leci krócej (5 kroków zamiast do 26). Wróg stojący na jego drodze nadal może oberwać, tak jak w wersji HTML.

Sprawdzone: 17 testów Atari800 i wszystkie testy A8 Web, w tym dwa nowe: tests/a8web/aim.mjs (90 strzałów z trzech pozycji robota, każdy trafia w środek celownika) i tests/a8web/player.mjs (automatyczny gracz z joystickiem celuje we wrogów i przechodzi cały Berlin samymi strzałami). Test playthrough strzelał na oślep, więc teraz przesuwa celownik po ulicy. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.16

- Żołnierze, spadochroniarze i ludzik na robocie nie mają już czarnej otoczki.
- Krwi jest dużo mniej: małe plamy pod ciałami zamiast szerokich kałuż. Ciała leżą w kolorze munduru.
- Spokojniejsze tła: drobne plamki, które na dużym ekranie wyglądały jak szum, zlały się z otoczeniem (Berlin poniżej 7 pikseli, Bliski Wschód poniżej 5, Los Angeles i War 2420 poniżej 3).

Sprawdzone: 17 testów Atari800 i wszystkie testy A8 Web. Kod gry się nie zmienił, tylko grafiki. Użytkownik potwierdził, że dźwięk działa. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.15

- Żołnierze kładą się pod ostrzałem. Gdy pocisk robota uderzy w ulicę albo trafi kogoś obok, mniej więcej połowa żołnierzy w promieniu kilku kroków pada na ziemię na ok. 2 s. Leżący nie idzie i nie strzela, ale trudniej go trafić: strzał nad nim chybia. Potem wstaje i walczy dalej.
- Grenadier i żołnierz z wyrzutnią nie kładą się.
- Odchudzony kod: krótsze wywołania dźwięków i ruch piechoty w asemblerze. Mimo nowej funkcji wolnego miejsca jest więcej: 206 B zamiast 132 B.

Sprawdzone: 17 testów Atari800, wszystkie testy A8 Web i nowy test tests/a8web/duck.mjs (kto pada, kto nie, czy leżący stoi w miejscu i nie strzela, jaki strzał go trafia, czy wstaje). Porównanie obrazu klatka po klatce: 5654 klatki TV, 0 błędnych. FPS z chodem i ogniem: fala 4 19,23 (gr15.14: 19,35), zagęszczona 21,90 (21,74), pociąg 22,39 (22,39). Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u; trudności nie ocenił jeszcze człowiek.

---

# Walker 0.3.0-gr15.14

- Żołnierze idą płynnie: co krok o 1 piksel. Wcześniej stali przez 4 kroki i przeskakiwali o 4 piksele. Nogi poruszają się zgodnie z przebytą drogą, a kto stoi, ten nie przebiera nogami.
- Czołg, śmigłowiec i dron też przesuwają się co piksel, ciężarówka co 2. Samolot i bombowiec zostały przy 4 pikselach, bo ich przesuwanie za bardzo spowalnia grę.

Sprawdzone: 17 testów Atari800, wszystkie testy A8 Web i nowy test tests/a8web/steps.mjs (obraz żołnierza, czołgu i ciężarówki liczony osobno dla każdej pozycji i porównany z buforem). FPS z chodem i ogniem: fala 4 19,35 (gr15.13: 20,41), zagęszczona 21,74 (24,00), pociąg 22,39 (22,39). Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.13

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

---

# Walker 0.3.0-gr15.12

- Najlepszy wynik zapisuje się na dyskietce (ostatni sektor obrazu) po GAME OVER i po wygranej, a ekran tytułowy go pokazuje. Zapis jest próbowany raz: dyskietka chroniona lub wyjęta nie zatrzymuje gry.
- Panel: SCORE zamiast PTS. Znaki leżą teraz w równych polach po 4 piksele.
- Naprawione: po ekranie tytułowym i po zmianie strefy pierwszy snajper był biały albo w kolorze poprzedniej strefy; pod panelem ekranu tytułowego były przypadkowe kreski.
- Panel i odczyt dyskietki napisane krócej: wolne ok. 1000 B (wcześniej 150), gra jest też trochę szybsza.

Sprawdzone: 17 testów Atari800, wszystkie testy A8 Web i nowy test zapisu (nowa dyskietka, zapis, ponowne uruchomienie, gorszy wynik, dyskietka chroniona, brak dyskietki; żaden inny sektor się nie zmienia). FPS z chodem i ogniem: fala 4 20,41 (gr15.11: 20,00), zagęszczona 23,81 (23,44), pociąg 22,39 (22,22). Zapis sprawdzono tylko w emulatorze A8 Web, nie na prawdziwej stacji. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

Ograniczenia: przy zapisie obraz staje na chwilę (z chronioną lub wyjętą dyskietką do ok. 2 s). XEX niczego nie zapisuje.

---

# Walker 0.3.0-gr15.11

- Dym nie przeskakuje: to teraz okno na wzór 16 linii, który przesuwa się w górę i nie ma szwu. Wcześniej trzy osobne kłęby co 8 kroków zmieniały kształt.
- Mniej kodu: wspólny SetRow liczy adresy wierszy. Wolne ok. 150 B (wcześniej 25).

Sprawdzone: 17 testów Atari800, wszystkie testy A8 Web (także płynne przejścia w czterech strefach). FPS z chodem i ogniem: fala 4 20,00, zagęszczona 23,44, pociąg 22,22. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.10

- Płynne przewijanie między falami: 25 kroków na sekundę po 2 piksele, sprzętowo (LMS w każdej linii i HSCROL). Robot idzie w miejscu, a kroki nóg zgadzają się z przesuwem ulicy. Razem z ulicą jadą ciała i wraki.
- Przejście między falami trwa ok. 1,3 s ruchu (wcześniej 2 s), do drugiej części etapu ok. 4 s.
- Podczas przejścia broń stygnie. Stare miny, skrzynie i dym znikają.
- Naprawione: najlepszy wynik dzielił bajt pamięci z rozbryzgiem krwi i mógł pokazać złą liczbę (błąd od gr15.8). Przerwanie obrazu mogło też zepsuć jeden wiersz robota.
- Kod uruchamiany tylko raz przy starcie leży teraz tam, gdzie potem są duszki, więc nie zajmuje pamięci gry.

Sprawdzone: nowy test liczy oczekiwany obraz niezależnie od gry i porównuje każdą klatkę TV przejść we wszystkich czterech strefach: 3048 klatek, 0 błędnych, 0 rozerwanych; po przejściu panorama jest nienaruszona, a ulica przesunięta dokładnie o długość drogi. Do tego 17 testów Atari800 i pozostałe testy A8 Web. FPS w walce bez zmian: fala 4 20,00, zagęszczona 23,44, pociąg 22,06. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

Ograniczenia: na początku i na końcu przejścia robot staje na ok. 0,2 s (przygotowanie i powrót do buforów). W czasie przejścia nie działa sterowanie. Robot chodzi w prawo o 2 piksele krócej (do 134). Wolne ok. 25 B przed $9800.

---

# Walker 0.3.0-gr15.9

- Przewijanie tła między falami: robot sam idzie do następnego widoku, a miasto przesuwa się po 4 piksele razem z ciałami, wrakami, minami i dymem. Panorama jest zapętlona, więc przejście do drugiej części etapu też jest ciągłe. Podczas walki tło stoi.
- Czołg, ciężarówka, mina i skrzynia narysowane od nowa: plandeka i pancerz mają kolor armii danej strefy, widać lufę, koła i szoferkę.
- Z ostatniego wraku unosi się dym. Gdy tarcza spadnie poniżej 30, dymi robot.
- Paski HEAT i SHD oraz kolejka wrogów w krótszym kodzie (ok. 700 B mniej).

Sprawdzone: 17 testów Atari800, A8 Web bez błędnych klatek, sceny porównane z pełnym odrysowaniem, strzały bossów, tytuł i wygrana. Przewijanie: jeden krok (4 piksele) trwa ok. 6 ramek TV, czyli ok. 8 kroków na sekundę; przejście między falami trwa ok. 2 s, między częściami etapu ok. 4 s (po 8 pikseli). FPS z chodem i ogniem: fala 4 20,00 (gr15.8: 20,98), zagęszczona 23,44 (23,62), pociąg 22,06 (bez zmian). Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

Ograniczenia: przewijanie jest skokowe, nie płynne. Wolne ok. 80 B przed $9800.

---

# Walker 0.3.0-gr15.8

- Pociąg pancerny wjeżdża z lewej strony zamiast pojawiać się na miejscu. Do zatrzymania nie strzela i nie da się go trafić.
- Lufa snajpera miga przez ok. pół sekundy przed strzałem.
- Najlepszy wynik od włączenia komputera: widać go obok GAME OVER.
- 700 B odzyskanej pamięci: najczęściej używane zmienne są na stronie zerowej, w miejscach, których system nie rusza przy odczycie dyskietki. Kod jest krótszy i odrobinę szybszy.

Sprawdzone: 17 testów Atari800, A8 Web bez błędnych klatek, strzały i klawisze bossów, sceny porównane z pełnym odrysowaniem, tytuł i wygrana. FPS z chodem i ogniem: fala 4 20,98, zagęszczona 23,62, pociąg po zatrzymaniu 22,06. Podczas wjazdu pociągu (25 kroków) prędkość nie była mierzona osobno. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

Ograniczenia: najlepszy wynik znika po wyłączeniu. Wolne ok. 450 B przed $9800.

---

# Walker 0.3.0-gr15.7

- Snajperzy i spadochroniarze mają kolor żołnierzy danej strefy, śmigłowiec, samolot i bombowiec są niebieskie z jasną krawędzią, jak w wersji HTML. Kolor dają gracze PMG P1–P3, wolni nad robotem: przerwanie DLI w linii 79 oddaje ich potem robotowi.
- Maszyny latające nie mają już czarnej ramki: obrys jest cienki, a przy wirniku go nie ma.
- Trafiony snajper, spadochroniarz i ludzik na robocie spada na ulicę i dopiero tam zostaje ciało. Żołnierz trafiony na ulicy wylatuje w górę i pada. Strącone maszyny spadają w ogniu i zostawiają wrak.
- Szybciej: nogi robota i wagony pociągu nie są rysowane od nowa, gdy nic ich nie dotknęło; krótsza pętla odtwarzania tła.

Sprawdzone: 17 testów Atari800, A8 Web 7937 klatek bez błędnych (test zna teraz graczy nad robotem), nowy test porównuje 60 scen, w tym 44 z pociągiem, z pełnym odrysowaniem. FPS z chodem i ogniem: fala 4 20,83 (gr15.6: 21,58), zagęszczona 23,26 (23,62), pociąg 22,06 (20,69). Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

Ograniczenia: od linii 79 do 114 gracze należą do robota, więc spadochroniarz jest tam przez ok. 1,3 s szary, a spadający żołnierz przez chwilę biały. Kolor dostają naraz trzy cele nad robotem; samolot lub bombowiec, dla którego zabraknie gracza, jest szary. Przed $9800 zostało ok. 20 B.

---

# Walker 0.3.0-gr15.6

- Krew: czerwony rozbryzg przy trafieniu (pociski PMG M2 i M3) i kałuże pod ciałami. Osobne przerwanie DLI zmienia kolor 3 na czerwony od linii 129.
- Ciała żołnierzy, plamy po rozdeptaniu i wraki czołgów, ciężarówek, wież, wagonów i bossów naziemnych zostają na ulicy do zmiany widoku. Są wmalowane w tło, więc dalej nic nie kosztują.
- Ekran tytułowy i ekran wygranej z wynikiem po War 2420, wczytywane z dyskietki. Czekają na przycisk ognia lub klawisz. Przegrana to nadal GAME OVER.
- Nadal 64 KB. Rysunek i maska robota zapisane jako numery 50 par bajtów zamiast dwóch tablic: 1,7 KB mniej. Wspólny test trafień w asemblerze. Wolne ok. 600 B.

Sprawdzone: 17 testów Atari800, A8 Web bez błędnych klatek (także pas krwi), nowy test ekranów tytułu i wygranej (wczytanie, czekanie na puszczenie i wciśnięcie ognia, wynik, powrót do Berlina z zerem). FPS z chodem i ogniem: fala 4 21,58 (gr15.5: 22,56), zagęszczona 23,62 (24,00), pociąg 20,69 (bez zmian). Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

Ograniczenia: żołnierz trafiony wysoko w powietrzu i strącony śmigłowiec lub samolot nie zostawiają ciała ani wraku. XEX nie ma dyskietki, więc nie pokazuje ekranu tytułowego ani wygranej.

---

# Walker 0.3.0-gr15.5

- Pociąg pancerny narysowany od nowa: wagony z działami, kryte wagony i lokomotywa, 24 linie zamiast 14, z nitami, szczelinami, kołami i sprzęgami.
- Bossowie strzelają z luf. Wcześniej druga rakieta wyrzutni startowała ze środka ciężarówki, pocisk był widoczny dopiero po pierwszym kroku, a statek w ruchu strzelał 4 piksele obok działa.
- Rakiety wyrzutni wylatują kolejno z górnego i dolnego rzędu rur, wznoszą się i opadają łukiem. Są białe i cztery razy szersze od zwykłych pocisków. Statek strzela seriami po dwa z działa na dziobie.
- Błysk u wylotu lufy każdego bossa. Lufa spychacza jest ciągła i odcina się od tła.
- W pociągu strzelają dwa wagony z widocznymi działami, co 40 kroków (wcześniej trzy co 60).

Sprawdzone: 17 testów Atari800 i A8 Web bez błędnych klatek. Nowy test sprawdza, że każdy strzał każdego z czterech bossów zaczyna się dokładnie u wylotu narysowanej lufy. FPS z chodem i ogniem: pociąg 20,69 (gr15.4: 22,39), fala 4 22,56 (22,39), zagęszczona 24,00 (bez zmian). Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u; trudności nie ocenił człowiek.

---

# Walker 0.3.0-gr15.4

- Osobni bossowie stref z grafik HTML: spychacz SIEGE DOZER (taranuje, trafienia go cofają), ROCKET CARRIER (pary rakiet) i latający ASSAULT SHIP. Pasek pokazuje nazwę i pozostałe punkty, także dla pociągu. Od 13 punktów w dół boss płonie, a na koniec wybucha seriami.
- Pomarańczowe wybuchy, także na ulicy. Barwne jądro tworzą dwa wolne pociski PMG. Gdy lecą trzy lub cztery wrogie pociski, wybuch zostaje bez barwy.
- Dźwięk odtwarzany w przerwaniu, 50 razy na sekundę. Wcześniej wszystkie efekty grały dwa razy za wolno. Długości i wysokości dopasowane do wersji HTML, doszły silniki śmigłowca, ciężarówki, czołgu, pociągu i bossów.
- Klawisze testowe: E włącza i wyłącza trainer (brak obrażeń, w miejscu żyć widać T), 1–4 przenoszą tuż przed bossa strefy. W XEX działa tylko 1. Wyłącza je usunięcie {$define TRAINER} w walker.pas.
- Poprawka: podczas czytania dyskietki obraz mógł przejąć czerwoną paletę paska. Kolory góry ekranu ustawia teraz osobne przerwanie DLI.

Sprawdzone: 17 testów Atari800, FPS z chodem i ogniem 22,4–24,0 (gr15.3: 22,6–24,8), silnik A8 Web 0 błędnych klatek, walki z czterema bossami klawiszami E i 1–4, pomiar 13 efektów z wyjścia POKEY. Dźwięku nikt nie odsłuchał, a trudności nie ocenił człowiek. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u.

---

# Walker 0.3.0-gr15.3

- Cztery strefy jak w wersji HTML: Berlin 1944, Los Angeles 2019, Bliski Wschód i War 2420. Każda ma własną panoramę, ulicę, paletę, kolor żołnierzy i okna snajperów. Grafika pochodzi z plików HTML.
- Po zniszczeniu pociągu RETURN wczytuje następną strefę z dyskietki (45 sektorów, 6,6 s przy prawdziwej szybkości stacji). Punkty przechodzą dalej. Po śmierci powtarza się bieżącą strefę. Po War 2420 wraca Berlin.
- Dalsze strefy są trudniejsze: więcej piechoty, czołg od pierwszej fali, dodatkowa wieża w strefach 3 i 4, mocniejsze trafienia, wytrzymalsze wagony.
- Nadal wystarcza 64 KB. Strefy 2..4 są tylko na ATR; XEX nie ma dyskietki i zostaje w Berlinie.
- Wyjęcie dyskietki podczas wczytywania nie psuje gry, czeka ona na jej powrót.

Sprawdzone: 17 testów Atari800, FPS bez zmian (22,6–24,8 z chodem i ogniem), silnik A8 Web bez błędnych klatek, w tym strefy 3 i 4 przejechane w całości razem z pociągiem. Boss jest jeszcze ten sam we wszystkich strefach. Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u, a wczytywanie korzysta teraz z procedury systemu, więc to pierwsza rzecz do sprawdzenia na sprzęcie. Nie uruchomiono A8 Web w oknie przeglądarki ani VM. Trudności stref nie ocenił człowiek.

---

# Walker 0.3.0-gr15.2

- Głowa robota pochyla się za celownikiem (cztery pozy z wersji HTML).
- Nowe czołg, ciężarówka, wagony, wieża i skrzynia z grafik HTML.
- Szybciej: zagęszczona scena 23,62 → 24,59 FPS, fala 4 22,22 → 22,73, pociąg 22,22 → 22,73 (chód i ogień).
- Druga, niezależna kontrola: rdzeń A8 Web (@sfotty-pie/a8). 112 633 klatki telewizyjne porównane piksel po pikselu, 0 błędnych, średnio 24,4 obrazu/s w całej kampanii.

Nie uruchomiono prawdziwego Atari ani oryginalnego ROM-u; oba emulatory używają AltirraOS. A8 Web sprawdzono przez jego silnik, nie w oknie przeglądarki. VM pominięto.

---

# Walker 0.3.0-gr15.1

Nowa linia graficzna, wzorowana na wersji HTML (walker_itch_v7).

- Pełnoekranowe, szczegółowe ruiny Berlina w 4 odcieniach szarości, z oryginalnej grafiki wersji HTML. Osiem fal pokazuje osiem różnych fragmentów ulicy.
- Niebieski robot z klatek HTML: osiem faz chodu, stopy stoją na ziemi. Zieloni żołnierze, samoloty, śmigłowce, czołg i wybuchy także z grafik HTML.
- Tryb ANTIC E (GR.15, 160 pikseli, 4 kolory) zamiast GR.8. Nadal wystarcza 64 KB, a ATR i XEX zawierają całą kampanię.
- Fala 4 z ogniem i chodem 22,2 FPS (gr8.5: 19,7, gr8.6: 23,8).

Sprawdzone w Atari800 na Linuksie: 16 testów regresji, test duszków, 800XL, 130XE i XEGS. Nie uruchomiono prawdziwego Atari, oryginalnego ROM-u, A8 Web ani VM. Stabilna wersja GR.8 to releases/0.2.5-gr8.6. Szczegóły w docs/GR15.md.

---

# Walker 0.2.5-gr8.6

- Płynniej na zwykłym Atari 64 KB: fala 4 z ogniem 18,52 → 22,90 FPS, z chodem i ogniem 19,74 → 23,81, pociąg 21,13 → 24,19. Gra nie czeka już bezczynnie na synchronizację obrazu (trzeci bufor).
- Po starcie wyłączany jest ROM systemu. Leżące pod nim 14 KB RAM mieści trzeci bufor i drugą panoramę, więc zmiana strefy nie czyta dyskietki, a XEX zawiera całą kampanię.
- Działa na 800XL/65XE 64 KB, 130XE 128 KB i XEGS, także z włączonym BASIC-iem. 128 KB nie jest wymagane i nie zmienia działania gry.

Sprawdzone w Atari800 na Linuksie: 16 testów regresji, w tym przejście całej kampanii bez usuwania wrogów (losowy bot z odnawianą tarczą). Nie uruchomiono VM, A8 Web, prawdziwego komputera ani oryginalnego ROM-u Atari (testy używają zamiennika Altirra OS). Szczegóły w docs/GR8.md.

---

# Walker 0.2.5-gr8.5

- Śmierć jest widoczna. Po stracie ostatniego życia robot rozpada się w serii wybuchów, zostają same nogi, celownik znika, a na planszy pojawia się duży napis GAME OVER / PRESS RETURN. Wcześniej wybuch zamarzał w połowie i wyglądało to na zawieszenie gry. Po pociągu jest analogiczny napis STAGE CLEAR.
- Jeden pocisk trafia jeden cel. Wcześniej zabijał wszystkie nachodzące na siebie cele tego samego typu.
- Lufa trzyma się kabiny podczas chodu. Wcześniej na przemian wystawała i chowała się o 4 piksele, nie śledziła też opadania kabiny.

Sprawdzone w Atari800 na Linuksie: build, smoke, 14 testów regresji, FPS dla ATR i XEX, zrzuty z emulatora. Nie uruchomiono VM, A8 Web ani ręcznej rozgrywki. Szczegóły w docs/GR8.md i docs/HANDOFF.md.

---

# Walker 0.2.5-gr8.4

Robot przyparty do granicy chodu (wx 88 lub 136) przy trzymanym Z/X nie zastyga już w połowie kroku z wiszącą stopą. Rysowana jest poza spoczynku, a faza chodu rusza dalej dopiero po realnym ruchu. Zrzucanie wspinacza przez Z/X działa jak wcześniej. Nowy test tests/test_emu_walk_limit.py.

Sprawdzone w Atari800 (źródła atari800/atari800 z -rdynamic) na Linuksie w GitHub Actions: build, smoke, 11 testów regresji i pomiar FPS dla ATR i XEX. Nie uruchomiono testów VM, A8 Web ani ręcznej rozgrywki. Szczegóły w docs/GR8.md i docs/HANDOFF.md.

---

# Walker 0.2.5-gr8.3

Osiem faz chodu, połączone przeguby tylnej nogi i kompensacja położenia stopy. P3 obsługuje błysk na lufie i iskry trafienia. Strzały startują na końcu lufy. Eksplozje mają sześć faz. Czarny wiersz 129 osłania zmianę palety DLI. Droga zaczyna się w 130. Wersja zachowuje limit sześciu jednostek i skok tła po fali.

Pomiary i szczegóły w docs/GR8.md. W czwartej fali z chodem i ogniem 18,07 FPS. ATR i XEX sprawdzone w Atari800 na Macu, w VM Linux i w A8 Web.

---

# Walker · 0.2.5-gr8.2

Nowy Walker ma pięć klatek. M0–M3 pokazują wrogi ostrzał w kolorze. Ciężarówka i czołgi zachowują odstępy. Przyspieszono sprawdzanie trafień i liczenie aktywnych jednostek. W pomiarze chodu z ogniem w czwartej fali na Atari800 XL PAL uzyskano 20,41 FPS. [Pomiary i ograniczenia](docs/GR8.md).

---

# Walker · 0.2.5-gr8.1

Osobny prototyp GR.8 z PMG i czterema DLI na ramkę. [Opis, testy i pomiary](docs/GR8.md). Plansza 320 × 144, dwie monochromatyczne panoramy, nowe sylwetki. HUD w ANTIC E i celownik P0 zachowują kolor. Pliki kompilacji są lokalne. Poniżej zachowano dokumentację bazowej wersji 0.2.5.

---

# Changelog — Walker Atari 8-bit

Format: [Keep a Changelog](https://keepachangelog.com/), wersjonowanie SemVer + sufiks etapu.

## [0.2.5-stage1] — 2026-12-25
- Przyspieszono odtwarzanie obszaru robota, maskowanie sprite’ów, zapisy prostokątów i obsługę celownika P0. Zachowano ANTIC E i układ fal.
- Ustalono minimalny odstęp dwóch VBL między klatkami, aby gra zachowywała tempo po zmniejszeniu liczby obiektów.
- Dodano pomiary pociągu i odstępów RTCLOK oraz testy maskowania, obu buforów i tempa symulacji. W czwartej fali drugiego odcinka chód ze strzałem wzrósł z 16,48 do 21,28 FPS.

## [0.2.4-stage1] — 2026-12-25
- Przyspieszono odtwarzanie prostokątów leżących w panoramie, rysowanie okien snajperów oraz pocisków gracza; zachowano obszary odtwarzania i obsługę granic buforów 4 KB.
- Pierwszych sześć miejsc w zatłoczonej fali zajmuje bardziej różnorodny zestaw wrogów, w tym piechota. Nadmiarowe czołgi, snajperzy i pozostałe jednostki nadal pojawiają się z kolejki.
- Rozszerzono testy Atari800 o 192 przypadki odtwarzania tła, okna i błyski snajperów, pociski oraz test emulowanego joysticka i równoczesnego chodu ze strzałem.
- `make emu` ma wariant SDL headless, gdy brakuje Xvfb/xdotool/scrot; uruchamia ATR i XEX oraz sprawdza zrzuty, chód i strzał.

## [0.2.3-stage1] — 2026-12-24
- Wprowadzono limit sześciu aktywnych przeciwników i pojazdów. Pozostali uczestnicy fali czekają w kolejce; osobne limity obowiązują dla pocisków, bomb lotniczych i min. Spadochroniarze również mogą czekać, a ciężarówka nie rozładowuje żołnierza, jeśli brak miejsca.
- Przyspieszono odtwarzanie statycznego tła i rysowanie lufy oraz snajperów; zredukowano zbędne prostokąty do odtworzenia i pomijano przezroczyste bajty sprite'ów.
- Przyspieszono testy trafień: porównania bajtowe zastąpiły wielobajtowe `Abs`, a nieaktywni przeciwnicy nie wymagają kosztownej kontroli trafień.
- Naprawiono nachodzenie list ANTIC i tablicy adresów wierszy: listy mają po 181 bajtów. Nowy układ: `$BC00..$BCB4`, `$BCB5..$BD69`, `$BD6A..$BFA9`.
- Naprawiono benchmark chodu, który wcześniej ustawiał tylko młodszy bajt 16-bitowego `walkDir`. Poprzedni wynik dla równoczesnego Z i strzału był błędny.
- Dodano testy emulatorowe buforów, zmiany fali i ładowania odcinka, lufy, granic trafień oraz sterowania klawiaturą. Pełne wyniki i ograniczenia pomiaru podaje `docs/STAN_PROJEKTU.md`.

## [0.2.2-stage1] — 2026-12-24
- Tło pozostaje nieruchome podczas chodu i walki. Po wyeliminowaniu fali widok panoramy przeskakuje o 8 bajtów (32 piksele trybu gry); po przejściu do drugiego odcinka wraca do początku nowej panoramy.
- Przyspieszono rysowanie okien snajperów pętlą 6502 oraz aktualizacją parapetu w dwóch bajtach. Pomiar obejmuje również jednoczesny chód i strzał przy zagęszczonej scenie.
- Historyczny wynik 12,35 FPS dla chodu ze strzałem był obarczony błędem ustawiania znaku w benchmarku; po korekcie i naprawie mapy pamięci wersja odniesienia osiąga 12,93 FPS w tej próbie.

## [0.2.1-stage1] — 2026-12-24
- Tło i sprite’y przechodzą przez pętle 6502 obejmujące cały prostokąt. Przy przewijaniu nie jest ponownie wypełniany cały obszar nad i pod panoramą.
- HUD zachowuje etykiety, aktualizuje tylko zmienione pola i rysuje glify oraz paski w bajtach 2bpp.
- Kopie parametrów tekstowych mają ograniczoną długość. Test pamięci sprawdza rzeczywisty zakres BSS z listingu MADS.
- Dodano pomiar pełnych iteracji gry na podstawie `RTCLOK` w Atari800 PAL.

## [0.2.0-stage1] — 2026-12-24
### Dodane
- Kompletny Etap 1 (**BERLIN 1944**, odcinki `1/2` i `2/2`):
  - **Snajperzy w oknach** ruin z błyskiem strzału i detekcją trafień (+150 PTS).
  - **Wspinacze z bombą** (`climber` + `attachedBomb`): wspinają się na plecy Walkera, zrzucanie naprzemiennym `Z`/`X` (2 potrząśnięcia) lub zestrzeleniem; alarm `SHAKE Z/X-BOMB!` na HUD.
  - **Ciężarówka** (dowóz piechoty), **samolot + spadochroniarze**, **bombowiec + bomby**, **wieża strzelnicza** (`tower`).
  - **Animowane eksplozje** (`SPR_EXP_0..2`), błysk lufy przy strzale oraz przywrócone celowanie klawiaturą (`IJKL` / strzałki).
  - **Ładowanie odcinka `BERLINB` (2/2)** z obrazu `.atr` przez `SIOV` (`$E459`) w trakcie przejścia do Leg 2 (z bezpiecznym fallbackiem dla samodzielnego `.xex`), oraz przywracanie `BERLINA` przy restarcie.
### Zmienione
- Mapa pamięci przesunięta na PMG `$9800`, Ekran `$A000/$B000`, HUD `$B800`, Display List `$BC00`, co daje `$2000–$97FF` (30 KB) na kod i dane.
- Rozszerzone testy (`tests/test_stage1_sim.py`, `tests/test_atr.py`, `tests/test_xex_memmap.py`).

## [0.1.1-stage1] — 2026-12-24
### Zmienione
- Moduł dźwięku `src/pokey.pas` → `src/wsound.pas` (`unit wsound`): nazwa kolidowała z wbudowanym `lib/pokey.pas` Mad-Pascala (błąd `Identifier not found 'POKEYPLAY'` przy buildzie lokalnym).
- `Makefile` przepisany pod rzeczywisty flow (cele `build`, `smoke`, `emu`, `test`, `run`, `clean`).
- Dokumentacja: faktyczna mapa pamięci w `docs/ARCHITEKTURA_ATARI8BIT.md`, nowe `docs/STAN_PROJEKTU.md`, `docs/CONTINUATION_PROMPT_CHATGPT.md`, zaktualizowane `README.md`, `tests/MANUAL_TESTS.md`.
### Dodane
- `scripts/build_local.sh` — lokalny build identyczny z CI (MADS + Mad-Pascal budowane do `~/toolchain`).
- `scripts/test_emu_local.sh` — atari800 (800XL PAL) pod Xvfb + xdotool + weryfikacja zrzutów, dodatkowy zrzut po 20 s (soak).
- `VERSION`, `CHANGELOG.md`.
### Infrastruktura
- VM ma pełny dostęp do sieci (apt, github.com, a8.aygun.me); `git push` działa bezpośrednio.
- Test webowy: XEX uruchomiony w a8.aygun.me (bez crasha); ATR tylko w atari800.

## [0.1.0-stage1] — 2026-12-24 (commit 41d2708)
### Dodane
- Grywalny Etap 1 BERLIN 1944: fale piechoty, czołg, helikopter, miny, skrzynki, Armored Train (5 wagonów) → `STAGE 1 CLEAR`, `RETURN` = restart.
- Sterowanie: Z/X chód, SPACE strzał, strzałki / IJKL celowanie, joystick port 1.
- HUD z DLI, podwójnie buforowany (`hudBuf` + `Move`), 6-cyfrowy wynik (`HudScore6`).
- Bootloader SIO (`src/boot/bootloader.asm`), obraz DS/DD 360 KB (`tools/make_atr.py`).
- CI GitHub Actions: build → smoke → atari800 + xdotool → zrzuty na gałąź `ci-artifacts`.
### Naprawione
- „CPU Crashed (CIM)”: kolizja PMG/ekranu z kodem, skok bootloadera w nagłówek XEX, aktywny ROM BASIC.
- Zawijanie ekranu na granicy 4 KB (drugi LMS na $A000).
