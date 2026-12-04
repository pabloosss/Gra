# Popielny Trakt
Prototyp gry 2.5D w Godot 4.7.2. Oddzielny serwer prowadzi wspólny świat, synchronizuje graczy i przeciwników oraz zapisuje postacie w katalogu danych użytkownika serwera.

## Gra na jednym komputerze
Uruchom projekt przez F5, zostaw adres ws://localhost:9080 i kliknij **Zaloguj się**. Klient uruchomi lokalny serwer, jeśli żaden nie odpowiada. Automatyczny serwer przyjmuje tylko połączenia lokalne i kończy pracę po 20 sekundach bez klientów.

## Wspólny serwer dla kilku komputerów
1. W katalogu zawierającym project.godot uruchom:
   ```sh
   godot --headless --editor --import
   godot --headless -- --server
   ```
2. Otwórz projekt w Godot i uruchom grę przez F5. Na komputerze serwera użyj adresu ws://localhost:9080. Pozostali gracze wpisują ws://ADRES_SERWERA:9080. Do testów używaj sieci lokalnej lub VPN. Przy udostępnianiu przez internet skonfiguruj WSS na reverse proxy.
3. Kliknij **Zaloguj się**. Przy pierwszym uruchomieniu klient przygotowuje osobisty klucz konta. Aby otworzyć te same postacie na drugim urządzeniu, pokaż klucz i wpisz go w drugim kliencie, po wylogowaniu z pierwszego. Zachowaj klucz w prywatnym miejscu.
4. Wybierz **Stwórz postać**, podaj imię i wybierz sylwetkę, model oraz wariant. Zaznacz bohatera na liście i kliknij **Wejdź na Trakt**. Jedno konto ma cztery miejsca. W trakcie gry użyj **Esc → Zmień postać**, aby wrócić do listy na tym samym koncie.

## Pierwsza wyprawa
Z osady idź przez bramę do młyna. Przy młynie żyją dwa szczury. Dalej na rozstajach lewa droga prowadzi przez cmentarz ze szkieletem, a prawa przez ruinę z zombie. Obie dochodzą do kaplicy. Pokonany przeciwnik zostawia monetę i odradza się w swoim miejscu po 12 sekundach. Podejdź do monety, żeby zebrać złoto. W osadzie użyj E przy ladzie kupca lub skrzyni. Przyciski treningowe przywołują osobnego przeciwnika na polanie obok osady.

## Punkty odrodzenia w edytorze

W scenie `popielny_trakt.tscn` rozwiń `PunktyStartowe/Potwory`. Każdy znacznik wyznacza miejsce jednego przeciwnika na płaszczyźnie XZ. Aby dodać kolejnego, zduplikuj znacznik, przesuń go na otwarty teren i wybierz gatunek w polu **Species** w Inspektorze. Zapisz scenę i uruchom ponownie serwer. Znacznik **Gracz** wskazuje podłoże w osadzie, a **Trening** polanę dla przywołań.

## Sterowanie
WASD — ruch, mysz — obrót, 1 — miecz, 2 — kula ognia, LPM — atak, N — odrodzenie po śmierci. I otwiera plecak, C otwiera statystyki, a Esc otwiera menu. W statystykach możesz wydać 10 złota na +1 siły, +1 mocy zaklęć, +2 zdrowia lub +2 many. Kula ognia zadaje tyle obrażeń, ile masz mocy zaklęć, a założony amulet magii dodaje 1 do obrażeń. Rozgrywka na serwerze trwa przy otwartym menu. Głośność, czułość myszy, pole widzenia, pełny ekran i licznik FPS zapisują się lokalnie.

Sprite grella pochodzi z arkusza Pawła „Nmn” Zarzyńskiego, Monster for 3d shooter – Sprite (CC0), OpenGameArt. Zastosowano wyciętą klatkę z przezroczystym tłem.
