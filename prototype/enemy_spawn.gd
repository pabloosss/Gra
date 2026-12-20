extends Marker3D

@export_enum("rat", "skeleton", "zombie", "warden", "orc", "orc_archer", "orc_mage") var species: String = "rat"

## X/Z in the spawn group’s local space. The marker is the first point.
@export var pack := ""
@export var patrol := PackedVector2Array()
