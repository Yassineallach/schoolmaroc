extends Node
## Checks the languages: plural forms, the phone's language, and that every letter comes from the game's fonts.
## Run: godot --headless -s tests/drive_main.gd -- node=words

var failed := 0
var passed := 0


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL ", what)


func _run() -> void:
	_forms()
	_nearest()
	var english: Array = []
	for language: String in Words.TONGUES.keys().slice(1):
		Words.speak(language)
		Kit.dress()
		if english.is_empty():
			english = Words._table.keys()
		check(Words._table.keys() == english, "%s has the same texts as the others" % language)
		_slots(language)
		var side_by_side := ["Back", "Undo", "Redo"].map(Words.of)
		check(side_by_side[0] != side_by_side[1] and side_by_side[1] != side_by_side[2], "%s tells Back, Undo and Redo apart" % language)
		for font: Font in [Kit.body, Kit.bold, Kit.display()]:
			_letters(language, font)
	_sources(english)
	_sentences()
	Words.speak("en")
	print("words: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func _forms() -> void:
	var expected := {
		"en": {0: 1, 1: 0, 2: 1}, "fr": {0: 0, 1: 0, 2: 1}, "cs": {0: 2, 1: 0, 4: 1, 5: 2, 22: 2},
		"pl": {1: 0, 3: 1, 5: 2, 12: 2, 21: 2, 22: 1}, "ru": {1: 0, 3: 1, 5: 2, 11: 2, 12: 2, 21: 0, 22: 1, 111: 2},
	}
	for language: String in expected:
		for n: int in expected[language]:
			check(Words.form(language, n) == expected[language][n], "%s form for %d" % [language, n])


func _nearest() -> void:
	var expected := {"de_AT": "de", "es-ES": "es", "tl_PH": "fil", "zh_CN": "zh_CN", "zh_Hans_SG": "zh_CN",
			"zh_Hant_HK": "zh_TW", "zh_TW": "zh_TW", "pt_PT": "pt", "ar_MA": "en", "": "en"}
	for locale: String in expected:
		check(Words.nearest(locale) == expected[locale], "language for '%s'" % locale)


func _slots(language: String) -> void:
	var slot := RegEx.create_from_string("\\{[a-z_]+\\}")
	for key: String in Words._table:
		var names := {}
		for m in slot.search_all(key):
			names[m.get_string()] = true
		for form in String(Words._table[key]).split("|"):
			for m in slot.search_all(form):
				check(names.has(m.get_string()), "%s: %s is unknown in '%s'" % [language, m.get_string(), key])


## A letter that the fonts lack would come from the phone, in another style or not at all.
func _letters(language: String, font: Font) -> void:
	var own := font.get_rids()
	var ts := TextServerManager.get_primary_interface()
	for text: String in Words._table.values():
		var line := TextLine.new()
		line.add_string(text, font, 32, language)
		for g: Dictionary in ts.shaped_text_get_glyphs(line.get_rid()):
			if g.flags & (TextServer.GRAPHEME_IS_VIRTUAL | TextServer.GRAPHEME_IS_SPACE) or text.unicode_at(g.start) == 0x2060:
				continue
			if not own.has(g.font_rid) or g.index == 0:
				check(false, "%s: '%s' in '%s' is not in the fonts" % [language, text.substr(g.start, g.end - g.start), text])
				return
	check(true, "")


## Texts that the code hands over word for word.
func _sources(english: Array) -> void:
	var call := RegEx.create_from_string("(?:Words\\.(?:of|fill|count)|Kit\\.(?:button|paragraph|label|wrapped_label)|_say|Sheet\\.open\\(\\w+,)\\(? ?\"((?:[^\"\\\\]|\\\\.)*)\"")
	var texts := {}
	for folder in ["res://src", "res://src/ui", "res://src/core", "res://src/world"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".gd"):
				for m in call.search_all(FileAccess.get_file_as_string(folder.path_join(file))):
					texts[m.get_string(1).c_unescape()] = file
	check(texts.size() > 120, "texts are found in the code")
	for type: String in RuleBook.ORDER:
		for text: String in [RuleBook.NAMES[type], RuleBook.TEXT[type], RuleBook.BROKEN[type]]:
			texts[text] = "rule_book.gd"
	for island: Dictionary in Levels.ISLANDS:
		texts[island.name] = "levels.gd"
		texts[island.intro] = "levels.gd"
	for id: String in Levels.panes:
		if Levels.panes[id].nick:
			texts[Levels.panes[id].nick] = "panes"
	# The story is still in English everywhere. Its translation comes whole or not at all.
	var story := Story.texts()
	var there := story.filter(func(text: String) -> bool: return english.has(text) and not Story.LABELS.has(text) and not Isles.LIST.any(func(isle: Dictionary) -> bool: return isle.name == text))
	check(there.is_empty() or story.all(func(text: String) -> bool: return english.has(text)), "the story is translated in part: %d texts" % there.size())
	for text: String in texts:
		if there.is_empty() and story.has(text):
			continue
		if RegEx.create_from_string("[A-Za-z]{2}").search(text) and text != "Glazaria":
			check(english.has(text), "no translation of '%s' in %s" % [text, texts[text]])


func _sentences() -> void:
	Words.tongue = "en"
	check(Words.sentences(["One", "Two.", ""]) == "One. Two.", "sentences in English")
	check(Words.sentences(["Why?", "So"]) == "Why? So.", "a question keeps its mark")
	Words.tongue = "ja"
	check(Words.sentences(["一", "二。"]) == "一。二。", "sentences in Japanese")
	Words.tongue = "th"
	check(Words.sentences(["ก", "ข"]) == "ก ข", "sentences in Thai")
