extends RefCounted

# Independent full snapshots. Losing one update never invalidates the next.
const CODEC := "zstd1"
const LIMIT := 1024 * 1024
const HEADER := 4

static func pack(actors: Dictionary, encounters: Array, shots: Dictionary, loot: Dictionary) -> PackedByteArray:
	var raw := var_to_bytes([actors,encounters,shots,loot])
	if raw.size() > LIMIT or raw.size() < 1024: return PackedByteArray()
	var packet := raw.compress(FileAccess.COMPRESSION_ZSTD)
	if packet.is_empty() or packet.size() + HEADER >= raw.size(): return PackedByteArray()
	# Append the uncompressed length so no prefix copy is needed on send.
	var offset := packet.size()
	packet.resize(offset + HEADER)
	packet.encode_u32(offset,raw.size())
	return packet

static func unpack(packet: PackedByteArray) -> Array:
	if packet.size() <= HEADER or packet.size() > LIMIT: return []
	var offset := packet.size() - HEADER
	var size := packet.decode_u32(offset)
	if size <= offset or size > LIMIT: return []
	var raw := packet.slice(0,offset).decompress(size,FileAccess.COMPRESSION_ZSTD)
	if raw.size() != size: return []
	var parts: Variant = bytes_to_var(raw)
	if not parts is Array or parts.size() != 4: return []
	if not (parts[0] is Dictionary and parts[1] is Array and parts[2] is Dictionary and parts[3] is Dictionary):
		return []
	return parts
