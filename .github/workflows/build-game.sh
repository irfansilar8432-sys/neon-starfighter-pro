#!/usr/bin/env bash
set -e

mkdir -p android-wrapper/app/src/main/java/com/neonstarfighter/pro
mkdir -p android-wrapper/app/src/main/assets
cp index.html android-wrapper/app/src/main/assets/index.html

SDK_PATH="${ANDROID_HOME:-$ANDROID_SDK_ROOT}"
if [ -z "$SDK_PATH" ] && [ -d "$HOME/Android/Sdk" ]; then
  SDK_PATH="$HOME/Android/Sdk"
fi
if [ -n "$SDK_PATH" ]; then
  echo "sdk.dir=$SDK_PATH" > android-wrapper/local.properties
fi

cat << 'EOF' > android-wrapper/settings.gradle
rootProject.name = "NeonStarfighterPro"
include ':app'
EOF

cat << 'EOF' > android-wrapper/gradle.properties
org.gradle.jvmargs=-Xmx2048m
android.useAndroidX=true
EOF

cat << 'EOF' > android-wrapper/build.gradle
buildscript {
  repositories {
    google()
    mavenCentral()
  }
  dependencies {
    classpath 'com.android.tools.build:gradle:8.3.2'
  }
}
allprojects {
  repositories {
    google()
    mavenCentral()
  }
}
EOF

cat << 'EOF' > android-wrapper/app/build.gradle
plugins {
  id 'com.android.application'
}

android {
  namespace 'com.neonstarfighter.pro'
  compileSdk 34

  defaultConfig {
    applicationId "com.neonstarfighter.pro"
    minSdk 24
    targetSdk 34
    versionCode 1
    versionName "1.0.0"
  }

  buildTypes {
    release {
      minifyEnabled false
      proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'
    }
  }

  compileOptions {
    sourceCompatibility JavaVersion.VERSION_17
    targetCompatibility JavaVersion.VERSION_17
  }
}

dependencies {
  implementation 'androidx.appcompat:appcompat:1.6.1'
  implementation 'com.google.android.gms:play-services-ads:23.3.0'
}
EOF

cat << 'EOF' > android-wrapper/app/proguard-rules.pro
-keep class com.google.android.gms.ads.** { *; }
EOF

cat << 'EOF' > android-wrapper/app/src/main/AndroidManifest.xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
  <uses-permission android:name="android.permission.INTERNET" />
  <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />

  <application
    android:label="Neon Starfighter Pro"
    android:usesCleartextTraffic="true"
    android:theme="@style/Theme.AppCompat.NoActionBar">

    <meta-data
      android:name="com.google.android.gms.ads.APPLICATION_ID"
      android:value="ca-app-pub-9782103156907801~2332887278" />

    <activity
      android:name=".MainActivity"
      android:exported="true"
      android:configChanges="orientation|screenSize|keyboardHidden">
      <intent-filter>
        <action android:name="android.intent.action.MAIN" />
        <category android:name="android.intent.category.LAUNCHER" />
      </intent-filter>
    </activity>
  </manifest>
</manifest>
EOF

cat << 'EOF' > android-wrapper/app/src/main/java/com/neonstarfighter/pro/MainActivity.java
package com.neonstarfighter.pro;

import android.annotation.SuppressLint;
import android.os.Bundle;
import android.view.View;
import android.webkit.JavascriptInterface;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import androidx.annotation.NonNull;
import androidx.appcompat.app.AppCompatActivity;
import com.google.android.gms.ads.AdRequest;
import com.google.android.gms.ads.FullScreenContentCallback;
import com.google.android.gms.ads.LoadAdError;
import com.google.android.gms.ads.MobileAds;
import com.google.android.gms.ads.interstitial.InterstitialAd;
import com.google.android.gms.ads.interstitial.InterstitialAdLoadCallback;
import com.google.android.gms.ads.rewarded.RewardedAd;
import com.google.android.gms.ads.rewarded.RewardedAdLoadCallback;

public class MainActivity extends AppCompatActivity {
  private WebView webView;
  private InterstitialAd interstitialAd;
  private RewardedAd rewardedAd;

  private static final String INTERSTITIAL_ID = "ca-app-pub-9782103156907801/3071253872";
  private static final String REWARDED_ID = "ca-app-pub-9782103156907801/4523615549";

  @SuppressLint("SetJavaScriptEnabled")
  @Override
  protected void onCreate(Bundle savedInstanceState) {
    super.onCreate(savedInstanceState);

    MobileAds.initialize(this, initializationStatus -> {
      loadInterstitial();
      loadRewarded();
    });

    webView = new WebView(this);
    setContentView(webView);
    hideSystemUI();

    WebSettings ws = webView.getSettings();
    ws.setJavaScriptEnabled(true);
    ws.setDomStorageEnabled(true);
    ws.setMediaPlaybackRequiresUserGesture(false);

    webView.setWebViewClient(new WebViewClient());
    webView.addJavascriptInterface(new NativeAdBridge(), "AndroidBridge");
    webView.loadUrl("file:///android_asset/index.html");
  }

  private void hideSystemUI() {
    View decorView = getWindow().getDecorView();
    decorView.setSystemUiVisibility(
      View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
      | View.SYSTEM_UI_FLAG_FULLSCREEN
      | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
      | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
      | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
      | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
    );
  }

  private void loadInterstitial() {
    AdRequest adRequest = new AdRequest.Builder().build();
    InterstitialAd.load(this, INTERSTITIAL_ID, adRequest, new InterstitialAdLoadCallback() {
      @Override
      public void onAdLoaded(@NonNull InterstitialAd ad) {
        interstitialAd = ad;
      }
      @Override
      public void onAdFailedToLoad(@NonNull LoadAdError loadAdError) {
        interstitialAd = null;
      }
    });
  }

  private void loadRewarded() {
    AdRequest adRequest = new AdRequest.Builder().build();
    RewardedAd.load(this, REWARDED_ID, adRequest, new RewardedAdLoadCallback() {
      @Override
      public void onAdLoaded(@NonNull RewardedAd ad) {
        rewardedAd = ad;
      }
      @Override
      public void onAdFailedToLoad(@NonNull LoadAdError loadAdError) {
        rewardedAd = null;
      }
    });
  }

  public class NativeAdBridge {
    @JavascriptInterface
    public void showInterstitial(String adUnitId) {
      runOnUiThread(() -> {
        if (interstitialAd != null) {
          interstitialAd.setFullScreenContentCallback(new FullScreenContentCallback() {
            @Override
            public void onAdDismissedFullScreenContent() {
              interstitialAd = null;
              loadInterstitial();
            }
          });
          interstitialAd.show(MainActivity.this);
        } else {
          loadInterstitial();
        }
      });
    }

    @JavascriptInterface
    public void showRewarded(String rewardType, String adUnitId) {
      runOnUiThread(() -> {
        if (rewardedAd != null) {
          final boolean[] earned = {false};
          rewardedAd.setFullScreenContentCallback(new FullScreenContentCallback() {
            @Override
            public void onAdDismissedFullScreenContent() {
              rewardedAd = null;
              loadRewarded();
              if (!earned[0]) {
                webView.evaluateJavascript("if(window.onAdMobClosed)window.onAdMobClosed();", null);
              }
            }
          });
          rewardedAd.show(MainActivity.this, rewardItem -> {
            earned[0] = true;
            webView.evaluateJavascript("if(window.onAdMobRewardEarned)window.onAdMobRewardEarned('" + rewardType + "');", null);
          });
        } else {
          loadRewarded();
          webView.evaluateJavascript("if(window.onAdMobClosed)window.onAdMobClosed();", null);
        }
      });
    }
  }
}
EOF

cd android-wrapper
gradle bundleRelease --no-daemon
