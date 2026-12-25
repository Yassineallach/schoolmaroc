package com.operand.ads;

import android.app.Activity;
import android.os.SystemClock;

import androidx.annotation.NonNull;

import com.google.android.libraries.ads.mobile.sdk.MobileAds;
import com.google.android.libraries.ads.mobile.sdk.common.AdLoadCallback;
import com.google.android.libraries.ads.mobile.sdk.common.AdRequest;
import com.google.android.libraries.ads.mobile.sdk.common.FullScreenContentError;
import com.google.android.libraries.ads.mobile.sdk.common.LoadAdError;
import com.google.android.libraries.ads.mobile.sdk.common.RequestConfiguration;
import com.google.android.libraries.ads.mobile.sdk.common.RequestConfiguration.MaxAdContentRating;
import com.google.android.libraries.ads.mobile.sdk.initialization.InitializationConfig;
import com.google.android.libraries.ads.mobile.sdk.interstitial.InterstitialAd;
import com.google.android.libraries.ads.mobile.sdk.interstitial.InterstitialAdEventCallback;
import com.google.android.libraries.ads.mobile.sdk.rewarded.RewardedAd;
import com.google.android.libraries.ads.mobile.sdk.rewarded.RewardedAdEventCallback;
import com.google.android.ump.ConsentDebugSettings;
import com.google.android.ump.ConsentInformation;
import com.google.android.ump.ConsentRequestParameters;
import com.google.android.ump.UserMessagingPlatform;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;

/**
 * A thin bridge between the game and Google's SDKs. It decides nothing: it makes exactly the
 * requests it is told to (godot/ads/ads.gd) and reports what happened. No SDK preloading is used.
 */
public class OperandAds extends GodotPlugin {
    /** A loaded ad and the request it came from. */
    private static final class Loaded {
        final int token;
        final Object ad;

        Loaded(int token, Object ad) {
            this.token = token;
            this.ad = ad;
        }
    }

    private final Map<String, Loaded> ads = new ConcurrentHashMap<>();
    private Loaded onScreen;      // kept so the ad is not collected while it shows (UI thread)

    public OperandAds(Godot godot) {
        super(godot);
    }

    @NonNull
    @Override
    public String getPluginName() {
        return "OperandAds";
    }

    @NonNull
    @Override
    public Set<SignalInfo> getPluginSignals() {
        return new HashSet<>(Arrays.asList(
                new SignalInfo("consent_done", Boolean.class, Boolean.class),
                new SignalInfo("consent_failed", Boolean.class, Boolean.class, String.class),
                new SignalInfo("sdk_ready"),
                new SignalInfo("loaded", String.class, Integer.class),
                new SignalInfo("load_failed", String.class, Integer.class, String.class),
                new SignalInfo("shown", String.class, Integer.class),
                new SignalInfo("show_failed", String.class, Integer.class, String.class),
                new SignalInfo("earned", String.class, Integer.class),
                new SignalInfo("closed", String.class, Integer.class)));
    }

    /** Text, because whole numbers cross to the game as 32 bits. */
    @UsedByGodot
    public String nowMs() {
        return Long.toString(SystemClock.elapsedRealtime());
    }

    // ── Consent ─────────────────────────────────────────────────────────────────

    @UsedByGodot
    public void askConsent(String debugRegion, String testDevices) {
        final Activity activity = getActivity();
        if (activity == null) {
            emitSignal("consent_failed", false, false, "no activity");
            return;
        }
        runOnUiThread(() -> {
            ConsentRequestParameters.Builder params = new ConsentRequestParameters.Builder();
            if (!debugRegion.isEmpty()) {
                ConsentDebugSettings.Builder debug = new ConsentDebugSettings.Builder(activity)
                        .setDebugGeography(debugRegion.equals("EEA")
                                ? ConsentDebugSettings.DebugGeography.DEBUG_GEOGRAPHY_EEA
                                : ConsentDebugSettings.DebugGeography.DEBUG_GEOGRAPHY_REGULATED_US_STATE);
                for (String id : split(testDevices)) {
                    debug.addTestDeviceHashedId(id);
                }
                params.setConsentDebugSettings(debug.build());
            }
            ConsentInformation info = UserMessagingPlatform.getConsentInformation(activity);
            info.requestConsentInfoUpdate(activity, params.build(),
                    () -> UserMessagingPlatform.loadAndShowConsentFormIfRequired(activity, error -> {
                        if (error == null) {
                            consent("consent_done", info, null);
                        } else {
                            consent("consent_failed", info, error.getMessage());
                        }
                    }),
                    error -> consent("consent_failed", info, error.getMessage()));
        });
    }

    @UsedByGodot
    public void showPrivacy() {
        final Activity activity = getActivity();
        if (activity == null) {
            return;
        }
        runOnUiThread(() -> UserMessagingPlatform.showPrivacyOptionsForm(activity, error ->
                consent("consent_done", UserMessagingPlatform.getConsentInformation(activity), null)));
    }

    private void consent(String signal, ConsentInformation info, String why) {
        boolean privacy = info.getPrivacyOptionsRequirementStatus()
                == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED;
        if (why == null) {
            emitSignal(signal, info.canRequestAds(), privacy);
        } else {
            emitSignal(signal, info.canRequestAds(), privacy, why);
        }
    }

    // ── Ads ─────────────────────────────────────────────────────────────────────

    @UsedByGodot
    public void startSdk(String appId, String rating, String testDevices) {
        final Activity activity = getActivity();
        if (activity == null) {
            return;
        }
        RequestConfiguration requests = new RequestConfiguration.Builder()
                .setMaxAdContentRating(rating(rating))
                .setTestDeviceIds(split(testDevices))
                .build();
        InitializationConfig config = new InitializationConfig.Builder(appId)
                .setRequestConfiguration(requests)
                .build();
        // Google asks for this off the main thread.
        new Thread(() -> MobileAds.initialize(activity.getApplicationContext(), config,
                status -> emitSignal("sdk_ready"))).start();
    }

    @UsedByGodot
    public void loadAd(String placement, String unitId, boolean rewarded, int token) {
        ads.remove(placement);
        AdRequest request = new AdRequest.Builder(unitId).build();
        if (rewarded) {
            RewardedAd.load(request, new AdLoadCallback<RewardedAd>() {
                @Override
                public void onAdLoaded(@NonNull RewardedAd ad) {
                    keep(placement, token, ad);
                }

                @Override
                public void onAdFailedToLoad(@NonNull LoadAdError error) {
                    emitSignal("load_failed", placement, token, error.toString());
                }
            });
        } else {
            InterstitialAd.load(request, new AdLoadCallback<InterstitialAd>() {
                @Override
                public void onAdLoaded(@NonNull InterstitialAd ad) {
                    keep(placement, token, ad);
                }

                @Override
                public void onAdFailedToLoad(@NonNull LoadAdError error) {
                    emitSignal("load_failed", placement, token, error.toString());
                }
            });
        }
    }

    private void keep(String placement, int token, Object ad) {
        ads.put(placement, new Loaded(token, ad));
        emitSignal("loaded", placement, token);
    }

    @UsedByGodot
    public void showAd(String placement, int token) {
        runOnUiThread(() -> {
            Activity activity = getActivity();
            Loaded loaded = ads.remove(placement);
            if (activity == null || loaded == null || loaded.token != token) {
                emitSignal("show_failed", placement, token, "no ad to show");
                return;
            }
            onScreen = loaded;
            try {
                if (loaded.ad instanceof RewardedAd) {
                    RewardedAd ad = (RewardedAd) loaded.ad;
                    ad.setImmersiveMode(true);
                    ad.setAdEventCallback(new RewardedAdEventCallback() {
                        @Override
                        public void onAdShowedFullScreenContent() {
                            emitSignal("shown", placement, token);
                        }

                        @Override
                        public void onAdDismissedFullScreenContent() {
                            over("closed", placement, token, null);
                        }

                        @Override
                        public void onAdFailedToShowFullScreenContent(@NonNull FullScreenContentError error) {
                            over("show_failed", placement, token, error.toString());
                        }
                    });
                    ad.show(activity, item -> emitSignal("earned", placement, token));
                } else {
                    InterstitialAd ad = (InterstitialAd) loaded.ad;
                    ad.setImmersiveMode(true);
                    ad.setAdEventCallback(new InterstitialAdEventCallback() {
                        @Override
                        public void onAdShowedFullScreenContent() {
                            emitSignal("shown", placement, token);
                        }

                        @Override
                        public void onAdDismissedFullScreenContent() {
                            over("closed", placement, token, null);
                        }

                        @Override
                        public void onAdFailedToShowFullScreenContent(@NonNull FullScreenContentError error) {
                            over("show_failed", placement, token, error.toString());
                        }
                    });
                    ad.show(activity);
                }
            } catch (RuntimeException e) {
                over("show_failed", placement, token, e.toString());
            }
        });
    }

    private void over(String signal, String placement, int token, String why) {
        runOnUiThread(() -> onScreen = null);
        if (why == null) {
            emitSignal(signal, placement, token);
        } else {
            emitSignal(signal, placement, token, why);
        }
    }

    private static MaxAdContentRating rating(String name) {
        switch (name) {
            case "G": return MaxAdContentRating.MAX_AD_CONTENT_RATING_G;
            case "PG": return MaxAdContentRating.MAX_AD_CONTENT_RATING_PG;
            case "MA": return MaxAdContentRating.MAX_AD_CONTENT_RATING_MA;
            default: return MaxAdContentRating.MAX_AD_CONTENT_RATING_T;
        }
    }

    private static List<String> split(String ids) {
        return ids.isEmpty() ? java.util.Collections.emptyList() : Arrays.asList(ids.split(","));
    }
}
