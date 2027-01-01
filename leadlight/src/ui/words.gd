class_name Words
## The words of the game in the player's language. The English sentence is the key to all others.
## Forms for one and for many stand side by side: "{n} pane|{n} panes".

const TONGUES := {
	"en": "English", "de": "Deutsch", "es": "Español (Latinoamérica)", "fil": "Filipino", "fr": "Français",
	"it": "Italiano", "hu": "Magyar", "nl": "Nederlands", "pl": "Polski", "pt": "Português (Brasil)",
	"tr": "Türkçe", "cs": "Čeština", "ru": "Русский", "uk": "Українська", "th": "ไทย",
	"ja": "日本語", "ko": "한국어", "zh_CN": "简体中文", "zh_TW": "繁體中文",
}

static var tongue := "en"
static var _table := {}


## Takes a language of the list, or the phone's own for "".
static func speak(wish: String) -> void:
	tongue = wish if TONGUES.has(wish) else nearest(OS.get_locale())
	_table = {} if tongue == "en" else JSON.parse_string(FileAccess.get_file_as_string("res://data/words/%s.json" % tongue))
	if tongue == "ko":
		_keep_whole()
	TranslationServer.set_locale(tongue)  # decides how lines break and how Han letters are drawn


## Korean breaks its lines between words, but the engine would break them at any syllable.
static func _keep_whole() -> void:
	var inside := RegEx.create_from_string("(?<=[가-힣0-9}])(?=[가-힣])")
	for key: String in _table:
		_table[key] = inside.sub(_table[key], "\u2060", true)


## The language of the list that suits a locale such as "es_MX" or "zh_Hant_HK".
static func nearest(locale: String) -> String:
	var parts := locale.replace("-", "_").split("_")
	if parts[0] == "zh":
		return "zh_TW" if ["Hant", "TW", "HK", "MO"].any(func(p: String) -> bool: return parts.has(p)) else "zh_CN"
	if parts[0] == "tl":
		return "fil"
	return parts[0] if TONGUES.has(parts[0]) else "en"


static func of(text: String) -> String:
	return _table.get(text, text)


static func fill(text: String, data: Dictionary) -> String:
	return of(text).format(data)


## Picks the form for n, which also fills {n}.
static func count(text: String, n: int, data := {}) -> String:
	var forms := of(text).split("|")
	var known := _table.has(text)
	return forms[mini(form(tongue if known else "en", n), forms.size() - 1)].format({"n": n}.merged(data, true))


## Puts sentences one after the other, with the full stop and the gap of the language.
static func sentences(parts: Array) -> String:
	var stop: String = {"ja": "。", "zh_CN": "。", "zh_TW": "。", "th": " "}.get(tongue, ". ")
	var out := PackedStringArray()
	for p: String in parts:
		if p:
			out.append(p.trim_suffix(".").trim_suffix("。"))
	var text := stop.join(out).replace("?" + stop, "? ").replace("!" + stop, "! ").replace("？" + stop, "？")
	return text if not text or text[-1] in ["?", "!", "？"] else text + stop.strip_edges()


## Which of its forms a language uses for a number.
static func form(language: String, n: int) -> int:
	match language:
		"fr", "pt":
			return 0 if n < 2 else 1
		"cs":
			return 0 if n == 1 else (1 if n > 1 and n < 5 else 2)
		"pl", "ru", "uk":
			if n == 1 or (language != "pl" and n % 10 == 1 and n % 100 != 11):
				return 0
			return 1 if n % 10 > 1 and n % 10 < 5 and (n % 100 < 12 or n % 100 > 14) else 2
	return 0 if n == 1 else 1
