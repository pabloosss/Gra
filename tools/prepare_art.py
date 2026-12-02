"""Prepare the Godot versions of the character and interface packs."""
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets/source"
ART = ROOT / "prototype/art"
KEYS = {f"keyboard_{key}" for key in ("w", "a", "s", "d", "1", "2", "n", "escape")} | {"mouse_left", "mouse_move"}


def target(family, member):
    name = member.name
    if family == "people" and member.suffix in {".glb", ".png"}:
        return ART / "characters/people" / member.relative_to("assets")
    if family == "skeleton" and member.suffix == ".png":
        return ART / "enemies/skeleton" / member.relative_to("FREE_SkeletonPack_ByPhewcumber/Default")
    if family == "controls" and (name == "License.txt" or
            (member.parent.as_posix() == "Keyboard & Mouse/Default" and member.stem in KEYS)):
        return ART / "ui/controls" / name
    if family == "gothic" and "split_assets" in member.parts and member.suffix == ".png":
        return ART / "ui/gothic" / member.parent.name / name
    if family == "horror" and len(member.parts) == 1 and member.suffix == ".png":
        return ART / "ui/horror" / name
    if family == "smart" and name in {"UI SpriteSheet.png", "License.pdf"}:
        return ART / "ui/smart_local" / name
    return None


def main():
    packs = {"people": "characters/low-poly-people.zip",
             "skeleton": "enemies/skeleton/FREE_SkeletonPack_ByPhewcumber.zip",
             "controls": "ui/controls/kenney_input-prompts_1.5.zip",
             "gothic": "ui/gothic/gothic_pixel_ui_free_v_1-0-2.zip",
             "horror": "ui/horror/FreeHorrorUi.png.zip",
             "smart": "ui/smart/Humble Gift - Smart UI.zip"}
    for family, archive in packs.items():
        with ZipFile(SOURCE / archive) as pack:
            for info in pack.infolist():
                member = Path(info.filename)
                if info.is_dir() or member.is_absolute() or ".." in member.parts:
                    continue
                dest = target(family, member)
                if dest:
                    data = pack.read(info)
                    dest.parent.mkdir(parents=True, exist_ok=True)
                    if not dest.exists() or dest.read_bytes() != data:
                        dest.write_bytes(data)


if __name__ == "__main__":
    main()
