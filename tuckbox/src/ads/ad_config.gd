class_name AdConfig
extends RefCounted
## Everything that comes from your AdMob account. Paste your IDs here and nowhere else: the
## export reads the app ID from this file and puts it in the Android manifest.

## Google's own test ads. Leave this on until your IDs are in, and never tap your own real ads.
const TEST_ADS := true

const APP_ID := ""  # ca-app-pub-0000000000000000~0000000000

## One ad unit for each placement, so that their earnings can be told apart. A placement with
## no ID here shows nothing.
const UNITS := {
	"puzzle_done": "",  # interstitial, ca-app-pub-0000000000000000/0000000000
	"world_done": "",  # interstitial
	"full_solution": "",  # rewarded
	"quiet_hour": "",  # rewarded
}

const REWARDED: Array[String] = ["full_solution", "quiet_hour"]

## The strongest ads allowed: G, PG, T or MA.
const MAX_RATING := "PG"

## Your phones, by the ID the Android log shows. They get test ads even with your own ad units.
const TEST_DEVICES: Array[String] = []

## Where the consent form believes the phone is, on test devices only: "", "EEA" or "US".
const TEST_REGION := ""

const TEST_APP_ID := "ca-app-pub-3940256099942544~3347511713"
const TEST_INTERSTITIAL := "ca-app-pub-3940256099942544/1033173712"
const TEST_REWARDED := "ca-app-pub-3940256099942544/5224354917"


static func app_id() -> String:
	return TEST_APP_ID if TEST_ADS else APP_ID


static func unit_id(placement: String) -> String:
	if TEST_ADS:
		return TEST_REWARDED if is_rewarded(placement) else TEST_INTERSTITIAL
	return UNITS[placement]


static func is_rewarded(placement: String) -> bool:
	return placement in REWARDED


static func placements() -> Array[String]:
	var out: Array[String] = []
	for placement: String in UNITS:
		if app_id() != "" and unit_id(placement) != "":
			out.push_back(placement)
	return out


## What still has to be filled in before real ads can run.
static func missing() -> PackedStringArray:
	var out := PackedStringArray()
	if TEST_ADS:
		return out
	if APP_ID == "":
		out.push_back("APP_ID")
	for placement: String in UNITS:
		if UNITS[placement] == "":
			out.push_back(placement)
	return out
