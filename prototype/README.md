# Popielny Trakt • Krypta
Prototyp multiplayer 2.5D. Otwórz project.godot w Godot 4.7.2, uruchom F6 z otwartą sceną crypt.tscn lub F5 z projektu i wybierz **Graj i hostuj**. Możesz eksplorować kryptę samodzielnie.

Aby zagrać we dwóch na różnych komputerach, druga osoba uruchamia ten sam projekt, wpisuje adres ws://ADRES_HOSTA:9080 i wybiera **Dołącz**. Do testu z dwóch klientów na jednym komputerze użyj oddzielnych katalogów danych użytkownika, aby każdy miał własną postać.

## Serwer na Linuxie
Z katalogu prototype przy zainstalowanym Godot 4.7.2:
```sh
godot --headless --editor --import
godot --headless -- --server
```
Serwer nasłuchuje na porcie TCP 9080. Ten prototyp jest przeznaczony do testów lokalnych lub przez VPN. Adres domyślny w menu prowadzi do lokalnego komputera.

## Sterowanie
WASD porusza postacią, mysz obraca kamerę, lewy przycisk myszy uderza mieczem (4 m), a prawy wystrzeliwuje kulę ognia w kierunku celownika, Esc uwalnia kursor. Po śmierci N rozpoczyna nowe życie. Zdrowie zapisuje serwer. Tożsamość testową przechowuje klient w lokalnym pliku player.key. Lista online pokazuje imiona uczestników. Wygląd towarzysza i miecza jest zastępczy.

Sprite grella pochodzi z arkusza Pawła „Nmn” Zarzyńskiego, Monster for 3d shooter – Sprite (CC0), OpenGameArt. Zastosowano wyciętą klatkę z przezroczystym tłem.
