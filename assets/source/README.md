# Katalog materiałów źródłowych

Nowe paczki wrzucaj do [moje assety/](../../moje%20assety/). Poniżej są oryginały archiwalne. Godot ładuje wybrane pliki z [prototype/art/](../../prototype/art/).

| Materiały | Zawartość i zastosowanie |
| --- | --- |
| [Low Poly People](characters/low-poly-people.zip) | 18 wariantów postaci w GLB i FBX. Każdy GLB zawiera szkielet bez klipów animacji. Modele mieszkańców i pierwotne wyglądy starszych postaci. |
| [KayKit Adventurers](characters/adventurers/) | Animowani bohaterowie graczy. |
| [Universal Animation Library](animations/universal-1/) i [Universal Animation Library 2](animations/universal-2/) | Animacje Quaternius dostosowane do szkieletów bohaterów i mieszkańców. Gotowe klipy używane przez Godot znajdują się w [art/animations/ual](../../prototype/art/animations/ual/). |
| [Medieval Village MegaKit](environment/medieval-village/) | Model wozu kupca na rynku i tekstura drewna pochodzą z wydania Standard autorstwa Quaternius. |
| [Fantasy Props MegaKit](props/quaternius/) | Oryginały Quaternius, m.in. zabudowa stanowisk handlowych, ozdoby i wyposażenie osady. |
| [Fantasy Weapons Bits 1.0](weapons/KayKit_FantasyWeaponsBits_1.0_FREE.zip) | 22 projekty broni, 3 tarcze i 2 modele strzał używane w grze. Własne ikony powstały z modeli 3D. |
| [Forest Nature Pack 1.0](environment/KayKit_Forest_Nature_Pack_1.0_FREE.zip) | Drzewa, krzewy i podszyt na Trakcie. |
| [Resource Bits 1.0](items/KayKit_ResourceBits_1.0_FREE.zip) | Ruda żelaza i drewno. |
| [Free Fantasy SFX Pack](audio/free-fantasy-sfx-tommusic/) | Oryginały TomMusic w OGG i WAV. Wybrane nagrania obsługują walkę, kufer oraz zbieranie rudy. |
| [RPG Tools Bits 1.0](tools/KayKit_RPGToolsBits_1.0_FREE.zip) | Narzędzia górnicze. |
| [Dungeon Pack 1.1](environment/KayKit_Dungeon_Pack_1.1_FREE.zip) | Wyposażenie podziemi. |
| [Skeletons 1.1](enemies/skeleton/KayKit_Skeletons_1.1_FREE.zip) | Model kościanego wartownika i Dzwonnika, ich wyposażenie oraz animacje ruchu, trafienia i śmierci. Zamach mieczem jest animacją przygotowaną dla Traktu. |
| [Zombie](enemies/zombie/) i [szczur](enemies/szczur/) | Oryginalne zasoby przeciwników. |
| [Ikonki przedmiotów](ui/ikonki/) | Źródłowe zestawy ikon. |
| [Arkusz monet](items/monety/monety.png) | Oryginalna grafika monet gracza. |
| [Rycerz](characters/) | Trzy archiwa RAR serii Knight — Basic, Advanced Combat i Extended Movement. Zgodność z modelami Low Poly People wymaga sprawdzenia. |
| [Przeciwnicy](enemies/) | Arkusz grella. Wyciętą klatkę wykorzystuje prototyp. |
| [Gotycki interfejs](ui/gothic/) | Gothic Pixel UI — pełny arkusz oraz osobne ramki, narożniki i paski do menu, kart postaci i HUD-u. |
| [Interfejs horror](ui/horror/) | Free Horror UI — pojedynczy arkusz PNG do wycinania elementów. |
| [Ikony sterowania](ui/controls/) | Kenney Input Prompts 1.5 — symbole klawiatury i myszy do podpowiedzi i ustawień sterowania. |
| [Efekty ognia](effects/fireball/) | Archiwum źródłowe, arkusz PNG i podgląd GIF. Pliki przygotowane dla gry znajdują się w [prototype/art](../../prototype/art/). |
| [Średniowieczne wyposażenie](weapons/) | Low Poly Medieval Starter autorstwa KAMSTYX. Trzy bronie i dwie tarcze trafiły do gry. W archiwum są również wersje do Blendera i FBX. |
| [Tekstury lochu](textures/) | Archiwum dungeon_pack. |
| [Tiny Dungeon](items/) | Paczka Kenney Tiny Dungeon. |
| [Szkielet](enemies/skeleton/) | FREE Skeleton Pack autorstwa Phewcumber. Arkusze sprite’ów PNG z animacjami bezczynności, chodu, biegu, ataku i otrzymywania obrażeń. |
| [Smart UI](ui/smart/) | Elementy zestawu Humblepixel wykorzystane w paskach zasobów i gniazdach przedmiotów. Ozdoby pasków pochodzą też z wgranego zestawu Horror Healthbar. |


## Pliki gotowe do pracy w Godot

- [Bohaterowie graczy](../../prototype/art/characters/adventurers/) — sześć animowanych wyglądów KayKit. [Low Poly People](../../prototype/art/characters/people/) obejmuje 18 pierwotnych modeli.
- [Szkielet 3D](../../prototype/art/enemies/kaykit_skeleton/) — model KayKit Skeleton Warrior oraz klipy używane przez przeciwników. [Starsze arkusze 2D](../../prototype/art/enemies/skeleton/) zachowano jako materiał graficzny.
- [Interfejs](../../prototype/art/ui/) — gotyckie elementy, arkusz horror oraz klawisze i ikony myszy używane w sterowaniu gry.
- [Motyw interfejsu Traktu](../../prototype/art/ui/trakt_interface.res) zawiera grafikę używaną podczas gry. Pełny arkusz Smart UI do pracy lokalnej można przygotować w pomijanym przez Git folderze `art/ui/smart_local/`.

Aby odtworzyć zestaw Low Poly People, sprite’y szkieletów i podstawowe elementy interfejsu, uruchom z katalogu repozytorium `python tools/prepare_art.py` (Windows: `py tools/prepare_art.py`), a następnie otwórz `prototype/project.godot`. Gotowe zasoby można obejrzeć w panelu FileSystem pod `res://art/`. Paczki rycerza, alternatywne formaty wyposażenia i projekt referencyjny pozostają w archiwach źródłowych.
