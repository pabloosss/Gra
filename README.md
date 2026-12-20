# Popielny Trakt

Pierwszoosobowa gra akcji 2.5D w Godot. Spalony młyn znów pracuje, choć ostatni młynarz od dawna nie żyje. Wyrusz z osady i sprawdź, dokąd trafiła mąka. Mapa jest wspólna dla graczy. Każdy bohater ma własne śledztwo.

**English** · Select **EN** at the top right of the [main menu](reference/screenshots/menu_en.webp) or open **Esc → Ustawienia → EN** during play. The game remembers your choice. Select **How to play** for a quick introduction.

W [ustawieniach](prototype/README.md#ustawienia) możesz zmienić [klawisze](reference/screenshots/sterowanie.webp), dopasować [celownik](reference/screenshots/settings_en.webp) i odsłuchać efekty walki oraz otoczenia.

W **Ustawienia → Obraz → Ekrany ładowania** obejrzysz [cztery ilustracje Traktu](reference/screenshots/ekrany-ladowania.webp). Zobacz też [zmierzch w osadzie](reference/screenshots/zmierzch.webp) i [podziemny wyciąg](reference/screenshots/wyciag.webp).

[Wybierz klasę przy ognisku](reference/screenshots/kreator.webp). W [drugim kroku](reference/screenshots/zepsucie-kreator.webp) bohater ma już tylko strój bazowy. Nadaj mu imię i rozdaj **4 punkty**. Broń klasową lub puklerz znajdziesz w plecaku pod **I**.

U Dobromira wybierz **Styl walki**, żeby znaleźć sprzęt pasujący do twojej broni. [Zobacz trzy zestawy](reference/screenshots/zbroje.webp) i [premie za ich skompletowanie](prototype/README.md#ekwipunek).

[**Sześć legendarnych broni**](prototype/README.md#legendarne-bronie) można zdobyć w wyrobisku i w starciach z orkami. Za ukończenie głębi 2 Warta da ci broń dla twojej klasy lub inną brakującą legendę. [Porównaj karty broni](reference/screenshots/legendarne.webp).

**Dolina Traktu** ma teraz 268 × 640 m. Z osady do wrót krypty prowadzi około 620 m bruku. Na pierwszych rozstajach droga w lewo prowadzi do rozbitego wozu, [most nad strumieniem](reference/screenshots/zepsucie-most.webp) do młyna, a wschodni trakt do Starego Sadu. Po drodze możesz przebudzić kamienie podróży.

**[Mapa kamieni podróży](reference/screenshots/kamienie-podrozy.webp)** otwiera się po naciśnięciu **E** przy aktywnym kamieniu. Kliknij turkusowy symbol lub nazwę miejsca, żeby się tam przenieść. **Esc** zamyka mapę. Kamień z kłódką trzeba najpierw odwiedzić i przebudzić.

**Zapiski przy latarniach** znajdziesz przy dziewięciu budynkach. Za bramą osady poszukaj strażnicy po prawej stronie drogi. Podejdź do pulpitu, naciśnij **E** i przeczytaj wpis Warty. Po kolejnych odkryciach wróć w to samo miejsce.

![Plan doliny, boczne drogi i zapiski przy latarniach](reference/maps/dolina-traktu.svg)

**[Akt I · Zepsucie](prototype/README.md#zlecenia-mieszkańców)** obejmuje osiem zadań i epilog. Zacznij u Dobromira w osadzie. **J** otwiera dziennik i odkryte rozmowy, **M** pokazuje cel, a **K** [rozświetla szlak pod stopami](reference/screenshots/szlak.webp) na sześć sekund.

Przy wozie obejrzyj dno, koleiny i postronki. Później porównasz zapasy z kwitem i [odtworzysz uszkodzoną pieczęć](reference/screenshots/zepsucie-pieczec.webp). W tych scenach klikaj przedmioty lub używaj klawiszy **1–3**.

W **[plecaku](prototype/README.md#zwój-teleportacji-i-statystyki)** pod **I** sprawdzisz obrażenia, kondycję i premie ze sprzętu. Poza osadą możesz użyć zwoju teleportacji. Na powrót przez portal masz 90 sekund.

**[Kostek, gadająca czaszka](prototype/README.md#kostek-gadająca-czaszka)** · Usłyszysz go w drugim zadaniu. W trzecim zerwij pieczęcie i wybierz **Zabierz Kostka**. Potem **5** wyjmuje czaszkę, a **E** lub **LPM** otwiera rozmowę. Zapytaj, co myśli o twoim zadaniu, co można kupić u Dobromira albo gdzie szukać Ruty. Powiedz mu „Mów mi Wilk” i „Lubię łuki”. Gdy wrócisz tą postacią, zapytaj „Co warto kupić?”. [Pamięć na tym komputerze](prototype/README.md#pamięć-na-tym-komputerze) i wskazówki z gry działają również bez pobierania modelu.

Do [swobodnej rozmowy](prototype/README.md#swobodna-rozmowa-i-wersja-do-dystrybucji) możesz pobrać **Qwen 3.5 9B** (ok. 5,7 GB). W Windows x64 zrobisz to w oknie rozmowy z Kostkiem. Model działa na twoim komputerze.

![Kostek w obręczy i po uwolnieniu, render z Godota](reference/screenshots/kostek-zepsucie.webp)

Na [mapie w grze](reference/screenshots/zepsucie-dolina.webp) sprawdzisz trasę i dystans do celu. Za bramą użyj **3**, żeby wypróbować zdolność swojej klasy.

**[Skrzynie ze skarbami](prototype/README.md#skrzynie-ze-skarbami)** · Przy Spalonym Młynie wypatruj złotego zamka. Podejdź i naciśnij **E**. Na powierzchni znajdziesz sześć skrzyń, a pod ziemią dwie kolejne. [Zobacz otwarcie skrzyni przy kostnicy](reference/screenshots/skrzynie.webp).

**Patrole na Trakcie** · Na powierzchni wędruje 59 przeciwników. 33 z nich chodzą samotnie. Pierwszego popielnika możesz spotkać już za rozbitym wozem. Na zachodzie szkielety obchodzą kostnicę, a na wschodzie [orki](prototype/README.md#modele-orków) pilnują totemu i obozu. Otwórz mapę pod **M** i powiększ ją do 150%, żeby zobaczyć [ślady patroli i latarnie](reference/screenshots/latarnie-traktu.webp).

**Walka** · Kliknij **LPM** lub przytrzymaj go do wypełnienia łuku i puść. Naciśnij **PPM** tuż przed trafieniem, żeby zyskać 1,8 s na kontrę. Każda klasa ma własny [mocny atak i obronę](prototype/README.md#walka-i-kontrataki). W grze otwórz **Jak grać → Walka**.

**[Broń w dłoniach](reference/screenshots/zbrojownia.webp)** · Dwanaście broni zajmuje obie ręce. Topór łupieżcy wymaga odłożenia tarczy. Na karcie **C** możesz wytrenować kondycję. Pierwsze 2 punkty kosztują 10 złota. Przy młynie wypatruj [szczurów](reference/screenshots/szczur.webp), które przywierają do ziemi tuż przed skokiem.

Pod **T** znajdziesz trzy gałęzie talentów i 60 punktów do zdobycia. [Nekromanta](reference/screenshots/talenty.webp) może poprowadzić pięciu kościanych strażników. [Zobacz drzewka wszystkich klas](prototype/README.md#klasa-i-wygląd-bohatera).

**Nowe assety wrzucaj do [moje assety/](moje%20assety/).** Możesz przesyłać całe paczki ZIP.

| Katalog | Co tam znajdziesz |
| --- | --- |
| [prototype](prototype/) | Projekt gry. Otwórz `prototype/project.godot` w Godot i naciśnij **F5**. [Uruchamianie, sterowanie i rozgrywka](prototype/README.md). |
| [prototype/art](prototype/art/) | Modele, animacje, tekstury, ikony i dźwięki używane przez grę. |
| [assets/source](assets/source/) | Oryginały wykorzystanych i zapasowych paczek, z podziałem na kategorie. [Katalog materiałów](assets/source/README.md). |
| [reference](reference/) | Zrzuty z gry i referencyjny Starter Kit FPS. |
| [tools](tools/) | Skrypty do przygotowania zasobów. |

## Jak rozwijać grę

### Fabuła i zadania

**[Akt I — Zepsucie](docs/fabula/README.md)** jest obecnie kampanią Traktu. Dokumentacja dla twórców zawiera spoilery. Starsi bohaterowie zachowują zasoby i dostęp do zdobytych wypraw, a śledztwo zaczynają u Dobromira.

[Osiem zadań i dialogi](docs/fabula/akt-1.md) · [Kostek i jego wiedza](docs/fabula/kostek.md) · [Plan wdrożenia i testy](docs/fabula/wdrozenie.md)

### Kod gry

Projekt działa w **Godot 4.7.2**. Serwer wylicza stan świata, a klient pokazuje go graczowi. [`crypt.gd`](prototype/crypt.gd) uruchamia obie części, obsługuje komunikację sieciową i koordynuje przebieg gry. Przed dodaniem kolejnej funkcji sprawdź, który moduł odpowiada za daną zmianę.

| Chcę zmienić… | Od czego zacząć | Test w [prototype/tests](prototype/tests/) |
| --- | --- | --- |
| Zdrowie, zasięg lub nagrodę za potwora | [trakt_enemy.gd](prototype/trakt_enemy.gd) zawiera statystyki i tworzy dane dla klienta w `snapshot()`. | `skeleton_encounter.gd` |
| Przebieg szlaków i patroli | [backroads.gd](prototype/backroads.gd) wyznacza ścieżki oraz miejsca na poboczach. W grupie `Potwory` ustaw `pack` i `patrol` na markerze. [enemy_patrol.gd](prototype/enemy_patrol.gd) steruje marszem i powrotem. | `patrols.gd`, `field_atlas.gd`, `patrol_view.gd` |
| Skrzynie i łup | [treasure.gd](prototype/treasure.gd) określa położenie, pieczęcie i nagrody. [treasure_chest.gd](prototype/treasure_chest.gd) synchronizuje wieko i efekty. | `treasure.gd`, `treasure_model.gd`, `treasure_fx.gd`, `treasure_audio.gd`, `treasure_toast.gd` |
| Ilustracje i pasek ładowania | [loading_screen.gd](prototype/loading_screen.gd) dobiera ilustracje oraz podpowiedzi. [startup.gd](prototype/startup.gd) przekazuje postęp do [loading_bar.gd](prototype/loading_bar.gd). | `loading_screen.gd`, `client_warmup.gd` |
| Widoczność, animację lub kręgi przeciwnika | [enemy_view.gd](prototype/enemy_view.gd) tworzy modele, aktualizuje ich wygląd i usuwa je po wyjściu ze świata. [field_hud.gd](prototype/field_hud.gd) dodaje paski zdrowia. | `enemy_presentation.gd` |
| Domyślne ustawienia i profile grafiki | [game_settings.gd](prototype/game_settings.gd) przechowuje wartości domyślne i profile. [crypt_menu.gd](prototype/crypt_menu.gd) buduje kontrolki. | `settings_sliders.gd` |
| Język i klawisze | [language.gd](prototype/language.gd) korzysta ze słowników `en_*.gd`. [bindings.gd](prototype/bindings.gd) łączy klawisze z podpowiedziami. | `language.gd`, `language_notices.gd`, `controls.gd` |
| Ceny i zakupy | [economy.gd](prototype/economy.gd) zawiera reguły handlu. | `economy_balance.gd` |
| Mocne ataki, garda, uniki i kontry | [duel.gd](prototype/duel.gd) rozstrzyga walkę na serwerze. [combat_style.gd](prototype/combat_style.gd) zawiera czasy, koszty, kolory oraz opisy klas. | `duel.gd`, `combat_input.gd`, `sparring.gd` |
| Zdolności klas na klawiszu 3 | [class_skills.gd](prototype/class_skills.gd) obsługuje celowanie, koszty i obrażenia, [necromancy.gd](prototype/necromancy.gd) przywołania, a [skill_visual.gd](prototype/skill_visual.gd) efekty walki. | `class_skills.gd`, `necromancy.gd`, `skill_visual.gd` |
| Szlaki i plan świata | [pilgrim_trail.gd](prototype/pilgrim_trail.gd) tworzy dekoracje, a [trakt_chart.gd](prototype/trakt_chart.gd) wytycza i rysuje trasę. | `atlas.gd`, `trail_scenery.gd`, `prop_routes.gd` |
| Akt I | [Serwer i zapis](prototype/corruption.gd), [sceny PL/EN](prototype/corruption_script.gd), [dziennik](prototype/corruption_journal.gd) | `corruption_campaign.gd`, `corruption_client.gd`, `corruption_journal.gd` |
| Kostek | [Wiedza](prototype/skull_lore.gd), [rozmowa](prototype/skull_dialogue.gd), [pamięć](prototype/skull_memory.gd), [model i ruch](prototype/skull_view.gd) | `skull_dialogue.gd`, `skull_memory.gd`, `skull_view.gd`, `skull_companion.gd` |

### Dwa przykłady zmian

- **Nowa opcja w menu.** Dodaj klucz i jego wartość domyślną do `GameSettings.DEFAULTS`, kontrolkę w `crypt_menu.gd → settings()` i odczyt przez `prefs.option()` w `crypt.gd → apply_settings()`. Przycisk **Domyślne** resetuje wszystkie klucze z tej tabeli. Język, adres serwera, ostatnia postać i śledzone zadania pozostają poza nią.
- **Nowa informacja nad przeciwnikiem.** Sprawdź najpierw, co zwraca `snapshot()`. Jeśli potrzebujesz dodatkowego pola, dodaj je tam i odczytaj w `enemy_view.gd`. Przy zmianie podpisu uwzględnij nowe pole w warunku odświeżania `update_identity()`. Ten sam model może pozostać na ekranie po zmianie głębi.

### Jak sprawdzić zmiany

Z katalogu głównego repozytorium uruchom import zasobów i testy dotyczące zmienianych modułów.

```sh
cd prototype
godot --headless --import
godot --headless --script res://tests/enemy_presentation.gd
godot --headless --script res://tests/settings_sliders.gd
```

Cały zestaw w Bash uruchomisz z katalogu `prototype`. Pętla zatrzyma się przy pierwszym błędzie.

```bash
for test in tests/*.gd; do
  godot --headless --script "res://$test" || break
done
```

[Instrukcja gry, konfiguracja serwera i pozostałe testy](prototype/README.md)
