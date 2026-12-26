class_name AdOffer
## The question before a rewarded ad. Only its buttons, the cross and Back answer it.


## Calls then(EARNED, EARLY or FAILED) after "Watch an ad", and nothing after "No thanks".
static func ask(host: Control, title: String, text: String, place: String, key: String, then: Callable) -> Sheet:
	var s := Sheet.open(host, title)
	s.asks = true
	s.body.add_child(Kit.paragraph(text))
	var yes := Kit.wrapped(Kit.button("Watch an ad", "main"))
	yes.pressed.connect(func() -> void:
		if s._closing:
			return
		s.close()
		Ads.rewarded(place, key, then))
	s.body.add_child(yes)
	var no := Kit.wrapped(Kit.button("No thanks"))
	no.pressed.connect(s.close)
	s.body.add_child(no)
	return s


## What to tell a player who gets nothing.
static func excuse(result: int) -> String:
	return "The ad was closed early, so there is no reward." if result == Ads.EARLY else "No ad is ready just now. Try again later."
