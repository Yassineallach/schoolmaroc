# AdMob Today

An Android app that shows your **AdMob estimated earnings for today, so far** in the status bar.

- The status bar icon *is* the number (e.g. `$4.27`, `42.7`, `1.2k`), redrawn on every update.
- Pull down the shade for the full amount, impressions, clicks, last update time and a **Refresh** button.
- On Android 16+ the app also asks for a *Live Update* chip, so the full amount (e.g. `$42.70`) can show as a pill in the status bar.
- Updates every 15 min / 30 min / 1 hour (Android won't schedule background work more often than every 15 minutes).
- Uses the official AdMob API, read-only (`admob.readonly` scope). Nothing leaves your phone except calls to Google.

## One-time setup (≈5 minutes)

The AdMob API only answers apps you've registered in your own Google Cloud project:

1. Open <https://console.cloud.google.com/>, then create a project (or pick an existing one).
2. **APIs & Services → Library**: search for **AdMob API** and click **Enable**.
3. **APIs & Services → OAuth consent screen**: choose *External*, fill in the app name and your email.
   Under **Test users**, add the Google account that owns your AdMob account.
   Then click **Publish app** to move it to *In production*. You don't need Google's verification
   for personal use: you'll just see an "unverified app" warning once when connecting. If you leave it
   in *Testing*, Google cancels the app's access every 7 days and you have to reconnect.
4. **APIs & Services → Credentials → Create credentials → OAuth client ID**:
   - Application type: **Android**
   - Package name: `app.admobtoday`
   - SHA-1 certificate fingerprint: `59:78:25:29:71:CA:CD:13:C8:4C:26:21:72:94:E2:40:D3:E7:E7:83`
     (the fingerprint of `app/debug.keystore`, which signs every build of this project)
5. Install the APK, open **AdMob Today**, tap **Connect AdMob account**, pick your Google account and allow access.

The amount appears in your status bar within a few seconds.

## Build

```bash
cd admob-today
./gradlew assembleDebug
# APK: app/build/outputs/apk/debug/app-debug.apk
```

Every push that touches `admob-today/` also builds the APK on GitHub Actions. Download it from the run's **Artifacts**.

## Notes

- **"Today"** follows your AdMob account's reporting time zone, the same as the AdMob dashboard.
- **The figures lag:** AdMob's estimated earnings usually trail real time by an hour or more.
- **Android 14+** lets you swipe away ongoing notifications. The next refresh brings it back.
- **If a battery saver** (Xiaomi, Huawei, Samsung "sleeping apps") stops the updates, set the app's battery usage to *Unrestricted*.
- **Errors** such as "Sign-in failed" or `DEVELOPER_ERROR` almost always mean the package name or SHA-1 in step 4 doesn't match, or the AdMob API isn't enabled.
- **For the Play Store,** sign with your own release key, then add that key's SHA-1 as another Android OAuth client.
