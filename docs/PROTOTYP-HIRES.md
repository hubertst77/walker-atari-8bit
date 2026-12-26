# Prototyp: ulica w wysokiej rozdzielczości (320 punktów, jeden odcień)

Gałąź `gr15-hires`, na bazie 0.3.0-gr15.17. To próba, nie wydanie.

- Linie 0–114 (tło, snajperzy, samoloty): bez zmian, ANTIC E, 160 punktów, 4 kolory.
- Linie 115–143 (ulica): ANTIC F, 320 punktów, jeden odcień w dwóch jasnościach.
- Narysowane od nowa: żołnierze, grenadier, wyrzutnia, leżący, ciała, ciężarówka, czołg, mina, wrak. Rysunki H_ART, H_MEN, H_BODIES, H_WRECK w tools/gr15.py, znak = jeden punkt.
- Ulica to te same dane co w grze, zamienione na wzór punktów (funkcja road).
- Kolory ulicy: PF2 = odcień strefy z jasnością 0, PF1 = jasność 14. Krew nie może mieć osobnego koloru.
- Nieprzerysowane, więc w prążki: pociąg, naziemni bossowie, dół wieży i skrzynki. Spadający żołnierz nad ulicą ma dane z ulicy.
- Testy porównujące obraz z grafiką z gr15 na tej gałęzi nie przejdą, nie zostały dostosowane.
