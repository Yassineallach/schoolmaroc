package com.mardev.glazaria.ads;

import android.app.Activity;
import android.os.SystemClock;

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
import com.google.android.ump.ConsentInformation;
import com.google.android.ump.ConsentRequestParameters;
import com.google.android.ump.UserMessagingPlatform;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.Collections;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicBoolean;

/** Consent, loading and showing. When to do any of it is decided in src/ads of the game. */
public class GlazariaAds extends GodotPlugin {
    private static final SignalInfo EVENT = new SignalInfo("ad_event", String.class, String.class);

    private final Map<String, Object> ads = new ConcurrentHashMap<>();
    private final AtomicBoolean starting = new AtomicBoolean();
    private volatile boolean running;
    private volatile ConsentInformation consent;
    private String appId = "";
    private String mostMature = "";

    public GlazariaAds(Godot godot) {
        super(godot);
    }

    @NonNull
    @Override
    public String getPluginName() {
        return "GlazariaAds";
    }

    @NonNull
    @Override
    public Set<SignalInfo> getPluginSignals() {
        return Collections.singleton(EVENT);
    }

    private void tell(String what, String place) {
        emitSignal(EVENT, what, place);
    }

    @UsedByGodot
    public long uptime() {
        return SystemClock.elapsedRealtime();
    }

    /** Asks for consent where the law wants it, then starts the SDK if ads are allowed. */
    @UsedByGodot
    public void start(String id, String rating) {
        appId = id;
        mostMature = rating;
        runOnUiThread(() -> {
            Activity activity = getActivity();
            if (activity == null) {
                return;
            }
            ConsentInformation info = UserMessagingPlatform.getConsentInformation(activity);
            consent = info;
            ConsentRequestParameters params = new ConsentRequestParameters.Builder().setAdMobAppId(id).build();
            info.requestConsentInfoUpdate(activity, params,
                    () -> UserMessagingPlatform.loadAndShowConsentFormIfRequired(activity, error -> applyConsent()),
                    error -> applyConsent());
        });
    }

    /** Offline, the answer of an earlier launch still counts. */
    private void applyConsent() {
        tell("privacy", "");
        if (!consent.canRequestAds()) {
            tell("stopped", "");
        } else if (running) {
            tell("started", "");
        } else if (starting.compareAndSet(false, true)) {
            new Thread(this::startSdk).start();
        }
    }

    private void startSdk() {
        try {
            RequestConfiguration requests = new RequestConfiguration.Builder().setMaxAdContentRating(rating()).build();
            MobileAds.initialize(getContext(),
                    new InitializationConfig.Builder(appId).setRequestConfiguration(requests).build());
            running = true;
        } catch (RuntimeException e) {
            starting.set(false);
            return;
        }
        if (consent.canRequestAds()) {
            tell("started", "");
        }
    }

    private RequestConfiguration.MaxAdContentRating rating() {
        switch (mostMature) {
            case "G":
                return RequestConfiguration.MaxAdContentRating.MAX_AD_CONTENT_RATING_G;
            case "PG":
                return RequestConfiguration.MaxAdContentRating.MAX_AD_CONTENT_RATING_PG;
            case "MA":
                return RequestConfiguration.MaxAdContentRating.MAX_AD_CONTENT_RATING_MA;
            default:
                return RequestConfiguration.MaxAdContentRating.MAX_AD_CONTENT_RATING_T;
        }
    }

    @UsedByGodot
    public boolean privacyRequired() {
        ConsentInformation info = consent;
        return info != null && info.getPrivacyOptionsRequirementStatus()
                == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED;
    }

    @UsedByGodot
    public void showPrivacy() {
        runOnUiThread(() -> {
            Activity activity = getActivity();
            if (activity != null && consent != null) {
                UserMessagingPlatform.showPrivacyOptionsForm(activity, error -> applyConsent());
            }
        });
    }

    /** One request. The game decides if and when another one follows. */
    @UsedByGodot
    public void loadAd(String place, String unit, boolean rewarded) {
        runOnUiThread(() -> {
            forget(place);
            AdRequest request = new AdRequest.Builder(unit).build();
            try {
                if (rewarded) {
                    RewardedAd.load(request, new Loading<RewardedAd>(place));
                } else {
                    InterstitialAd.load(request, new Loading<InterstitialAd>(place));
                }
            } catch (RuntimeException e) {
                tell("load_failed", place);
            }
        });
    }

    private void forget(String place) {
        Object old = ads.remove(place);
        if (old instanceof RewardedAd) {
            ((RewardedAd) old).destroy();
        } else if (old instanceof InterstitialAd) {
            ((InterstitialAd) old).destroy();
        }
    }

    private class Loading<T> implements AdLoadCallback<T> {
        private final String place;

        Loading(String place) {
            this.place = place;
        }

        @Override
        public void onAdLoaded(@NonNull T ad) {
            ads.put(place, ad);
            tell("loaded", place);
        }

        @Override
        public void onAdFailedToLoad(@NonNull LoadAdError error) {
            tell("load_failed", place);
        }
    }

    @UsedByGodot
    public void showAd(String place) {
        runOnUiThread(() -> {
            Object ad = ads.remove(place);
            Activity activity = getActivity();
            if (ad == null || activity == null || activity.isFinishing()) {
                tell("show_failed", place);
                return;
            }
            try {
                if (ad instanceof RewardedAd) {
                    show((RewardedAd) ad, place, activity);
                } else {
                    show((InterstitialAd) ad, place, activity);
                }
            } catch (RuntimeException e) {
                tell("show_failed", place);
            }
        });
    }

    private void show(RewardedAd ad, String place, Activity activity) {
        ad.setImmersiveMode(true);
        ad.setAdEventCallback(new RewardedAdEventCallback() {
            @Override
            public void onAdShowedFullScreenContent() {
                tell("shown", place);
            }

            @Override
            public void onAdDismissedFullScreenContent() {
                ad.destroy();
                tell("closed", place);
            }

            @Override
            public void onAdFailedToShowFullScreenContent(@NonNull FullScreenContentError error) {
                ad.destroy();
                tell("show_failed", place);
            }
        });
        ad.show(activity, item -> tell("earned", place));
    }

    private void show(InterstitialAd ad, String place, Activity activity) {
        ad.setImmersiveMode(true);
        ad.setAdEventCallback(new InterstitialAdEventCallback() {
            @Override
            public void onAdShowedFullScreenContent() {
                tell("shown", place);
            }

            @Override
            public void onAdDismissedFullScreenContent() {
                ad.destroy();
                tell("closed", place);
            }

            @Override
            public void onAdFailedToShowFullScreenContent(@NonNull FullScreenContentError error) {
                ad.destroy();
                tell("show_failed", place);
            }
        });
        ad.show(activity);
    }
}
