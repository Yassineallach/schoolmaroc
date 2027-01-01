package com.mardev.boxwards.ads;

import android.app.Activity;
import android.util.Log;

import androidx.annotation.NonNull;

import com.google.android.libraries.ads.mobile.sdk.MobileAds;
import com.google.android.libraries.ads.mobile.sdk.common.AdLoadCallback;
import com.google.android.libraries.ads.mobile.sdk.common.AdRequest;
import com.google.android.libraries.ads.mobile.sdk.common.FullScreenContentError;
import com.google.android.libraries.ads.mobile.sdk.common.LoadAdError;
import com.google.android.libraries.ads.mobile.sdk.common.RequestConfiguration;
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

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Passes the game's wishes to Google's SDKs and their news back to the game. It decides nothing:
 * when to load, when to show and what to do after a failure is up to src/ads in the game.
 * Every call that is answered at all is answered, also when something goes wrong here.
 */
public class BoxwardsAds extends GodotPlugin {
    private static final String TAG = "BoxwardsAds";

    private final Map<String, Object> ads = new ConcurrentHashMap<>(); // placement -> loaded ad
    private boolean started = false;

    public BoxwardsAds(Godot godot) {
        super(godot);
    }

    @NonNull
    @Override
    public String getPluginName() {
        return TAG;
    }

    @NonNull
    @Override
    public Set<SignalInfo> getPluginSignals() {
        return Set.of(
                new SignalInfo("consented", Boolean.class),
                new SignalInfo("started"),
                new SignalInfo("loaded", String.class),
                new SignalInfo("load_failed", String.class, String.class),
                new SignalInfo("shown", String.class),
                new SignalInfo("show_failed", String.class, String.class),
                new SignalInfo("earned", String.class),
                new SignalInfo("closed", String.class));
    }

    // ---- consent -------------------------------------------------------------------

    /** Asks Google whether consent is needed, and shows its form if it is. */
    @UsedByGodot
    public void askConsent(String appId, String testRegion, String testDevices) {
        runOnHostThread(() -> {
            try {
                Activity activity = getActivity();
                ConsentRequestParameters.Builder wishes = new ConsentRequestParameters.Builder().setAdMobAppId(appId);
                if (!testRegion.isEmpty()) {
                    ConsentDebugSettings.Builder debug = new ConsentDebugSettings.Builder(activity)
                            .setDebugGeography(testRegion.equals("EEA")
                                    ? ConsentDebugSettings.DebugGeography.DEBUG_GEOGRAPHY_EEA
                                    : ConsentDebugSettings.DebugGeography.DEBUG_GEOGRAPHY_REGULATED_US_STATE);
                    for (String device : list(testDevices)) {
                        debug.addTestDeviceHashedId(device);
                    }
                    wishes.setConsentDebugSettings(debug.build());
                }
                consent().requestConsentInfoUpdate(activity, wishes.build(),
                        () -> UserMessagingPlatform.loadAndShowConsentFormIfRequired(activity, error -> {
                            if (error != null) {
                                Log.w(TAG, "Consent form: " + error.getMessage());
                            }
                            tellConsent();
                        }),
                        error -> {
                            Log.w(TAG, "Consent: " + error.getMessage());
                            tellConsent(); // what was answered at an earlier launch still counts
                        });
            } catch (Exception e) {
                Log.e(TAG, "Consent", e);
                emitSignal("consented", false);
            }
        });
    }

    private void tellConsent() {
        emitSignal("consented", consent().canRequestAds());
    }

    private ConsentInformation consent() {
        return UserMessagingPlatform.getConsentInformation(getContext());
    }

    @UsedByGodot
    public boolean needsPrivacyButton() {
        return consent().getPrivacyOptionsRequirementStatus()
                == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED;
    }

    @UsedByGodot
    public void showPrivacy() {
        runOnHostThread(() -> UserMessagingPlatform.showPrivacyOptionsForm(getActivity(), error -> {
            if (error != null) {
                Log.w(TAG, "Privacy choices: " + error.getMessage());
            }
            tellConsent();
        }));
    }

    // ---- the ads -------------------------------------------------------------------

    @UsedByGodot
    public void start(String appId, String maxRating, String testDevices) {
        if (started) {
            return;
        }
        started = true;
        new Thread(() -> { // Google asks for this to stay off the main thread
            try {
                RequestConfiguration.Builder wishes = new RequestConfiguration.Builder()
                        .setMaxAdContentRating(rating(maxRating))
                        .setTestDeviceIds(list(testDevices));
                MobileAds.initialize(getContext(),
                        new InitializationConfig.Builder(appId).setRequestConfiguration(wishes.build()).build());
                emitSignal("started");
            } catch (Exception e) {
                Log.e(TAG, "Start", e); // no ads until the next launch
            }
        }).start();
    }

    private static RequestConfiguration.MaxAdContentRating rating(String name) {
        switch (name) {
            case "PG":
                return RequestConfiguration.MaxAdContentRating.MAX_AD_CONTENT_RATING_PG;
            case "T":
                return RequestConfiguration.MaxAdContentRating.MAX_AD_CONTENT_RATING_T;
            case "MA":
                return RequestConfiguration.MaxAdContentRating.MAX_AD_CONTENT_RATING_MA;
            default:
                return RequestConfiguration.MaxAdContentRating.MAX_AD_CONTENT_RATING_G;
        }
    }

    @UsedByGodot
    public void load(String placement, String unit, boolean rewarded) {
        runOnHostThread(() -> {
            try {
                AdRequest request = new AdRequest.Builder(unit).build();
                if (rewarded) {
                    RewardedAd.load(request, new Loading<RewardedAd>(placement));
                } else {
                    InterstitialAd.load(request, new Loading<InterstitialAd>(placement));
                }
            } catch (Exception e) {
                Log.e(TAG, "Load " + placement, e);
                emitSignal("load_failed", placement, String.valueOf(e));
            }
        });
    }

    @UsedByGodot
    public void show(String placement) {
        runOnHostThread(() -> {
            Object ad = ads.remove(placement); // an ad can be shown once
            Activity activity = getActivity();
            try {
                if (ad instanceof RewardedAd) {
                    RewardedAd rewarded = (RewardedAd) ad;
                    rewarded.setAdEventCallback(new RewardedShowing(placement));
                    rewarded.show(activity, reward -> emitSignal("earned", placement));
                } else if (ad instanceof InterstitialAd) {
                    InterstitialAd between = (InterstitialAd) ad;
                    between.setAdEventCallback(new BetweenShowing(placement));
                    between.show(activity);
                } else {
                    emitSignal("show_failed", placement, "No ad is loaded");
                }
            } catch (Exception e) {
                Log.e(TAG, "Show " + placement, e);
                emitSignal("show_failed", placement, String.valueOf(e));
            }
        });
    }

    @UsedByGodot
    public void discard(String placement) {
        Object ad = ads.remove(placement);
        if (ad instanceof com.google.android.libraries.ads.mobile.sdk.common.Ad) {
            runOnHostThread(((com.google.android.libraries.ads.mobile.sdk.common.Ad) ad)::destroy);
        }
    }

    private static List<String> list(String commas) {
        return commas.isEmpty() ? new ArrayList<>() : Arrays.asList(commas.split(","));
    }

    // ---- news from Google ----------------------------------------------------------

    private class Loading<T> implements AdLoadCallback<T> {
        private final String placement;

        Loading(String placement) {
            this.placement = placement;
        }

        @Override
        public void onAdLoaded(@NonNull T ad) {
            ads.put(placement, ad);
            emitSignal("loaded", placement);
        }

        @Override
        public void onAdFailedToLoad(@NonNull LoadAdError error) {
            Log.i(TAG, placement + " did not load: " + error.getMessage());
            emitSignal("load_failed", placement, error.getMessage());
        }
    }

    private class RewardedShowing implements RewardedAdEventCallback {
        private final String placement;

        RewardedShowing(String placement) {
            this.placement = placement;
        }

        @Override
        public void onAdShowedFullScreenContent() {
            emitSignal("shown", placement);
        }

        @Override
        public void onAdDismissedFullScreenContent() {
            emitSignal("closed", placement);
        }

        @Override
        public void onAdFailedToShowFullScreenContent(@NonNull FullScreenContentError error) {
            emitSignal("show_failed", placement, error.getMessage());
        }
    }

    private class BetweenShowing implements InterstitialAdEventCallback {
        private final String placement;

        BetweenShowing(String placement) {
            this.placement = placement;
        }

        @Override
        public void onAdShowedFullScreenContent() {
            emitSignal("shown", placement);
        }

        @Override
        public void onAdDismissedFullScreenContent() {
            emitSignal("closed", placement);
        }

        @Override
        public void onAdFailedToShowFullScreenContent(@NonNull FullScreenContentError error) {
            emitSignal("show_failed", placement, error.getMessage());
        }
    }
}
