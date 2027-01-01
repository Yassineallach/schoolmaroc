# Ads

The game uses Google AdMob, on Android only. On a desktop the ad code does nothing.

## Where your IDs go

Everything from your AdMob account goes into **`src/ads/ad_config.gd`** and nowhere else:

1. Paste the app ID (with `~` in it) into `APP_ID`.
2. Paste the four ad unit IDs (with `/` in them) into `UNITS`.
3. Set `TEST_ADS` to `false`.
4. Export again. The export copies the app ID into the Android manifest, and warns about any ID that is missing.

While `TEST_ADS` is `true` the game shows Google's own test ads, which earn nothing. Never tap your
own real ads: Google closes accounts for it. Put your phone in `TEST_DEVICES` instead.

## The four placements

A round is one solved puzzle. A run is one world with its main puzzles solved. The first run lasts until the first
world, Blocks, is finished, and leaving Blocks still belongs to it. A session lasts from opening the app until it closes.

| Ad unit | Kind | When |
|---|---|---|
| `puzzle_done` | interstitial | After "Next puzzle", "Try the extras" or "Choose a level" on the solved panel |
| `world_done` | interstitial | After any of those, or "On to ...", when that puzzle has just finished its world |
| `full_solution` | rewarded | In the hint box: "Watch an ad: see the whole solution" |
| `quiet_hour` | rewarded | In the settings: "Watch an ad: no ads between puzzles for 1 hour" |

There are none during a puzzle, on leaving one unsolved, on the Back button, before the ending, in the
player's own puzzles, or when the app opens.

"Show me" is still free. The whole solution is the same as tapping it until the puzzle is solved, and
counts as help in the same way. Once it has been earned it stays free until the player leaves the puzzle.

## The limits

All of them are in **`src/ads/ad_limits.gd`**.

## How it is built

| File | What |
|---|---|
| `src/ads/ad_config.gd` | Your IDs, and the switch for test ads |
| `src/ads/ad_limits.gd` | Every limit and waiting time |
| `src/ads/ads.gd` | What the game talks to. Pauses the game for an ad and always goes on after it |
| `src/ads/ad_slot.gd` | Loads the ads of one ad unit, and waits after failures |
| `src/ads/ad_diary.gd` | Counts, and says whether an ad is allowed. Kept in `user://ads.cfg`, apart from the player's progress |
| `src/ads/ad_clock.gd` | Real time |
| `src/ads/ad_provider.gd` | What an ad network has to do |
| `src/ads/admob_provider.gd` | Google's, through the library below |
| `addons/boxwards_ads/` | The Android library, and the export plugin that adds it, Google's SDKs and the app ID |
| `tests/ads.gd`, `tests/fake_ads.gd` | The tests, with a fake ad network and a clock they can move |

SDKs: Google Mobile Ads Next-Gen 1.7.0 and User Messaging Platform 4.0.0. To update them, change the numbers in
`addons/boxwards_ads/plugin.gd` and `addons/boxwards_ads/android/build.gradle`.

The library is stored ready to use. To build it again after changing its Java, with the Android build template
installed and `ANDROID_HOME` set to the Android SDK:

    android/build/gradlew -p addons/boxwards_ads/android install

The SDK can load ads ahead by itself ("preloading"). It is not used, because it retries by its own rules.

## Choices the rules left open

- A loaded ad is thrown away after an hour and a new one is loaded. This is the third reason to load,
  beside an ad that closed and one that failed to show. It happens only while the game is open.
- The first ad between puzzles in a session also waits for 5 minutes and 3 puzzles.
- For players who already have the game, the first 24 hours start when they install this version. If they have finished Blocks, their first run is over.
- An ad that has not opened after 10 seconds is given up, and so is one that is gone from the screen for 3 seconds without
  saying that it closed. The game goes on.
- Google sometimes confirms a reward just after its ad has closed. It is still given, once.
- Setting the phone's clock back does not start a new day.
- If the consent request fails, because the phone is offline for example, what the player chose earlier counts. A player who has never been asked gets
  no ads until the next launch.
- Ads are capped at a rating of PG.

## Checklist: AdMob

1. **App.** Apps > Add app > Android. Copy the app ID into `APP_ID`.
2. **Ad units.** Make four: two interstitials named `puzzle_done` and `world_done`, two rewarded named `full_solution` and
   `quiet_hour`. Any reward amount will do, the game does not read it. Leave frequency capping off, the game does it.
3. **Consent message.** Privacy & messaging: create and publish the European message for this app, and the one for US states. Without a
   published message no form appears, and players in Europe get no ads or only limited ones. Add the link to your privacy policy.
4. **Test device.** Settings > Test devices > Add. Do this for every phone you try the real IDs on. A test ad says "Test Ad" at the top.
5. **Content.** Blocking controls: the rating is already capped at PG by the game. You can block sensitive categories here as well.
6. **app-ads.txt.** You need a website. Put a file `app-ads.txt` at its root with the line AdMob shows you under Apps > View all
   apps > app-ads.txt. It looks like `google.com, pub-0000000000000000, DIRECT, f08c47fec0942fa0`, with your own number.
   Enter that website as the developer website in your Play listing. AdMob finds it once the app is in the store.
7. **Link the app** to its Play listing once it is published, and wait for AdMob's app review. Until then ads are limited.

## Checklist: Play Console

1. **Privacy policy.** You need a web page for it. It has to say that the app shows ads from Google, and what they collect. Enter its address under App content.
2. **Ads.** App content > Ads: "Yes, my app contains ads".
3. **Advertising ID.** App content > Advertising ID: "Yes", for advertising or marketing. Google's page on its SDK also lists analytics and
   fraud prevention, so tick those too. The permission is already in the app.
4. **Data safety.** Google says its ads SDK collects and shares these, for advertising, analytics and fraud prevention:
   approximate location (from the IP address), app interactions (launches, taps, video views), diagnostics (performance), and device or other IDs (the advertising ID).
   The game itself sends nothing. Check Google's page again when you fill in the form, since your answers are your responsibility:
   https://developers.google.com/admob/android/next-gen/privacy/play-data-disclosure
5. **Target audience.** Choose 13 and over. If you tick a younger group, Play's Families rules apply, and these ads are not set up for them. Play may ask
   whether the game appeals to children, because of its painted toys.
6. **Content rating.** Answer the questionnaire again, and say that the app has ads.
7. **Upload** a signed `.aab` made with your own release key, with `TEST_ADS` off.

In parts of Europe people of 13 to 15 cannot agree to personalised ads by themselves. This game does not ask for an age, so ask a lawyer if you
sell there and expect many players that young.
