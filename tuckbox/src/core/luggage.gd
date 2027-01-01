class_name Luggage
extends RefCounted
## Progress as a line of text, to take along to another phone. Taking it in only ever adds:
## of two results for one puzzle the better one stays.

const STAMP := "BOXWARDS-PROGRESS-1:"
const END := "."  # words may follow in the message it is pasted from
const MOST_BYTES := 200000  # unpacked. All there is to solve fits many times over


static func pack() -> String:
	var contents := JSON.stringify(Progress.record())
	return STAMP + Marshalls.raw_to_base64(contents.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)) + END


## Returns how many solved puzzles are new or better, or -1 when this is not progress at all.
static func take_in(pasted: String) -> int:
	var at := pasted.find(STAMP)
	if at < 0:
		return -1
	var last := pasted.find(END, at)
	if last < 0:
		return -1
	var coded := ""
	for c in pasted.substr(at + STAMP.length(), last - at - STAMP.length()).left(MOST_BYTES):
		if c in " \n\r\t":
			continue  # a message may have been broken into lines
		if not (c >= "a" and c <= "z" or c >= "A" and c <= "Z" or c >= "0" and c <= "9" or c in "+/="):
			return -1
		coded += c
	if coded.length() % 4 != 0 or coded == "":
		return -1
	var bytes := Marshalls.base64_to_raw(coded)
	if bytes.size() < 18 or bytes[0] != 0x1f or bytes[1] != 0x8b:
		return -1
	var reader := JSON.new()  # says nothing about what it cannot read
	if reader.parse(bytes.decompress_dynamic(MOST_BYTES, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()) != OK:
		return -1
	return _add(reader.data) if reader.data is Dictionary else -1


static func _add(found: Dictionary) -> int:
	var solved: Variant = found.get("solved")
	var helped: Variant = found.get("helped")
	var earned: Variant = found.get("earned")
	if not (solved is Dictionary and helped is Array and earned is Array):
		return -1
	var count := 0
	for w in Catalog.WORLDS.size():
		for level: Dictionary in Catalog.levels(w):
			var moves: Variant = solved.get(level.id)
			if moves is float or moves is int:
				var honest := int(moves) if moves > 0 and moves < 1000000 else 0
				if Progress.take_over(level.id, honest, helped.has(level.id)):
					count += 1
	for a in Achievements.FINDS + Achievements.DEEDS:
		if earned.has(a.id):
			Progress.take_over_award(a.id)
	Progress.save()
	return count
