# Popielny Trakt — Krypta
Prototyp gry 2.5D w Godot 4.7.2. Oddzielny serwer prowadzi jedną kryptę, synchronizuje graczy i potwora oraz zapisuje postacie w katalogu danych użytkownika serwera.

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
4. Wybierz **Stwórz postać**, podaj imię i wybierz kolor płaszcza. Kliknij utworzoną postać na liście, aby wejść do krypty. Jedno konto ma cztery miejsca. Wylogowanie przez Esc pozwala ponownie wybrać postać.

## Sterowanie
WASD — ruch, mysz — obrót, 1 — miecz, 2 — kula ognia, LPM — atak, N — odrodzenie po śmierci. Esc otwiera menu. Rozgrywka na serwerze trwa przy otwartym menu. Głośność, czułość myszy, pole widzenia, pełny ekran i licznik FPS zapisują się lokalnie.

Sprite grella pochodzi z arkusza Pawła „Nmn” Zarzyńskiego, Monster for 3d shooter – Sprite (CC0), OpenGameArt. Zastosowano wyciętą klatkę z przezroczystym tłem.
