## Every ad ID and every limit, in one place.
extends RefCounted

# ── IDs ─────────────────────────────────────────────────────────────────────────

## true: Google's test ads everywhere. Set to false for the build you publish.
## Debug builds always use test ads, so tapping an ad while testing can never harm the account.
const USE_TEST_ADS := true

## Your AdMob app ID (it has a "~"). Copied into the Android manifest when the game is exported.
const APP_ID := ""

## One ad unit per placement (these have a "/"). A placement left empty shows no ads.
const UNIT_IDS := {
	"continue": "",        # rewarded: one more try after a lost Challenge
	"reroll": "",          # rewarded: a free shop reroll
	"round": "",           # interstitial: after Cash Out, before the shop
	"run_end": "",         # interstitial: leaving a finished run
}

const REWARDED := ["continue", "reroll"]

## Google's public test IDs.
const TEST_APP_ID := "ca-app-pub-3940256099942544~3347511713"
const TEST_REWARDED := "ca-app-pub-3940256099942544/5224354917"
const TEST_INTERSTITIAL := "ca-app-pub-3940256099942544/1033173712"

## Phones that get test ads even with your real IDs. The ID to paste is in the phone's log.
const TEST_DEVICE_IDS: Array[String] = []

## Consent form testing in debug builds: "" (the phone's real place), "EEA" or "US".
## Needs the phone's consent test ID, also in its log.
const DEBUG_CONSENT_REGION := ""
const CONSENT_TEST_DEVICE_IDS: Array[String] = []

## Highest ad rating: "G", "PG", "T" or "MA". T suits an audience of 13 and over.
const MAX_AD_RATING := "T"

# ── Rewards ─────────────────────────────────────────────────────────────────────

const CONTINUE_PLAYS := 2
const CONTINUE_REWRITES := 1

# ── Limits ──────────────────────────────────────────────────────────────────────

const NEW_PLAYER_HOURS := 24.0              # until then, only when leaving a finished run
const INTERSTITIAL_GAP_MIN := 5.0
const INTERSTITIAL_GAP_ROUNDS := 3
const GAP_MIN_ADDED := 1.0                  # after each one shown in a session
const GAP_ROUNDS_ADDED := 1
const INTERSTITIALS_PER_SESSION := 4
const INTERSTITIALS_PER_DAY := 10
const QUIET_AFTER_REWARDED_MIN := 10.0
const REWARDED_PER_DAY := 12
const REWARDS_PER_RUN := {"continue": 1, "reroll": 3}
const REWARDS_PER_SHOP := {"reroll": 1}

# ── Loading ─────────────────────────────────────────────────────────────────────

const RETRY_WAIT_S := [30, 60, 120, 240, 480, 600]     # after the 1st, 2nd… failed load in a row
const TRIES_WITHOUT_ANY_AD := 6             # then nothing more until the next launch
const AD_LIFETIME_MIN := 55.0               # Google drops them after an hour
const SHOW_TIMEOUT_S := 8.0                 # an ad that never opens counts as failed to show
const RESUME_TIMEOUT_S := 3.0               # back in the game with no word from the ad: it is over


static func test_ads() -> bool:
	return USE_TEST_ADS or OS.is_debug_build()


static func app_id() -> String:
	return APP_ID if APP_ID != "" else TEST_APP_ID


static func unit_id(placement: String) -> String:
	if test_ads():
		return TEST_REWARDED if placement in REWARDED else TEST_INTERSTITIAL
	return UNIT_IDS[placement]
