# Ads

Google Mobile Ads Next-Gen SDK 1.7.0, with the UMP consent SDK 4.0.0. Android only; on desktop the ads module does nothing.

## Where your IDs go

Everything is in `godot/ads/ads_config.gd`:

1. `APP_ID`: the AdMob app ID (with `~`). The export copies it into the Android manifest.
2. `UNIT_IDS`: one ad unit ID (with `/`) per placement.
3. `USE_TEST_ADS`: set it to `false` for the build you publish.

Debug builds always show Google's test ads. Real ads appear only in a release build with `USE_TEST_ADS` off.
All limits, waits and rewards are in the same file.

## Placements

| Name | Type | Where |
|---|---|---|
| `continue` | Rewarded | Pop-up after a lost Challenge: +2 Plays, +1 Rewrite, once per run. Not in Trials. |
| `reroll` | Rewarded | Button in the shop: one free reroll, once per shop and 3 per run |
| `round` | Interstitial | After Cash Out, before the shop |
| `run_end` | Interstitial | Start New Run or Main Menu on the end screen |

## Building in Godot

The game now needs a Gradle build:

1. Install JDK 17 or newer and the Android SDK with Platform 36 and Build-Tools 36.1.0.
2. In Editor Settings > Export > Android, set the Java SDK and Android SDK paths.
3. Project > Install Android Build Template (once per computer, and again after a Godot update).
4. Project > Export > Android. The first build downloads Google's libraries, so it needs the internet.

For Google Play, export an AAB signed with your own release key.
The Java bridge is ready built. To change it, edit `android-plugin/` and run `gradle assembleRelease` there.

## Files

| Path | What it does |
|---|---|
| `godot/ads/ads_config.gd` | IDs, limits, waits, rewards |
| `godot/ads/ads.gd` | The module the game talks to (autoload `Ads`) |
| `godot/ads/ad_slot.gd` | When an ad unit may ask for an ad |
| `godot/ads/ad_limits.gd` | Time and count limits, kept in `user://ads.json` |
| `godot/ads/android_provider.gd`, `android-plugin/` | The bridge to Google's SDK |
| `godot/addons/operand_ads/` | Adds the bridge, the SDK and the app ID to Android exports |
| `godot/tests/ads_checks.gd`, `fake_ads.gd` | Tests with a pretend SDK: `godot --headless --path godot res://tests/ads_checks.tscn` |

## AdMob checklist

- [ ] Add the app (Android, `com.operand.game`) and copy the app ID.
- [ ] Create 4 ad units: 2 rewarded (`continue`, `reroll`) and 2 interstitial (`round`, `run_end`). The reward amount set in AdMob does not matter; the game decides the reward.
- [ ] Privacy & messaging: create and **publish** a European regulations message and a US states message for this app. Without the European one, players there may get no ads.
- [ ] Settings > Test devices: add your phone before trying a release build. Never tap your own real ads.
- [ ] app-ads.txt: put the line AdMob gives you at the root of your developer website, and list that website on your Play store page.
- [ ] After the game is on Play, link the store page to the AdMob app and wait for the review.

## Play Console checklist

- [ ] App content > Ads: yes, the app contains ads.
- [ ] App content > Advertising ID: yes, used for advertising.
- [ ] Data safety: declare what Google's SDK collects and shares (approximate location from the IP address, app interactions, diagnostics, device or other IDs) for advertising, analytics and fraud prevention. Check this against Google's current data disclosure page for the SDK.
- [ ] Privacy policy: a public link that mentions AdMob and advertising.
- [ ] Target audience: 13 and over. If you ever include children, the ads need different settings first.

## To check on a phone

- [ ] A test ad opens and closes for each of the 4 placements, and the game goes on.
- [ ] Music and sound stop during the ad and come back.
- [ ] Back, Home and the screen lock during an ad do not leave the game stuck.
- [ ] Airplane mode: no ad buttons, no waiting.
- [ ] Consent form: set `DEBUG_CONSENT_REGION` to `"EEA"` and add your phone's consent test ID (it is in the phone's log). Your own `APP_ID` and a published message are needed.
