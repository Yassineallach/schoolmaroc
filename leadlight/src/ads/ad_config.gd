@tool
class_name AdConfig
## The one place for AdMob IDs. The app ID also goes from here into the Android manifest.

## Google's test ads. Set to false only for the release, once all IDs below are filled in.
const TEST_ADS := true

## From AdMob > Apps > App settings. It has a "~" in it.
const APP_ID := ""

## From AdMob > Apps > Ad units, one for each placement. They have a "/" in them.
const UNITS := {
	"hint_piece": "",  # rewarded
	"find_hidden": "",  # rewarded
	"after_pane": "",  # interstitial
	"island_done": "",  # interstitial
}
const REWARDED: Array[String] = ["hint_piece", "find_hidden"]

## The game is for 13 and over: G, PG, T or MA.
const MOST_MATURE := "T"

const TEST_APP_ID := "ca-app-pub-3940256099942544~3347511713"
const TEST_REWARDED := "ca-app-pub-3940256099942544/5224354917"
const TEST_INTERSTITIAL := "ca-app-pub-3940256099942544/1033173712"


static func app_id() -> String:
	return TEST_APP_ID if TEST_ADS else APP_ID


## Empty when the placement has no ID yet, which switches it off.
static func unit(place: String) -> String:
	if TEST_ADS:
		return TEST_REWARDED if REWARDED.has(place) else TEST_INTERSTITIAL
	return UNITS[place]
