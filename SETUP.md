# Setup

## 1. Generate platform folders
This zip contains only the Dart code and config. Add the Android/iOS folders:

    flutter create --org com.example --project-name trade_bot .

This keeps lib/main.dart and pubspec.yaml. Then:

    flutter pub get

## 2. Android permissions
Edit android/app/src/main/AndroidManifest.xml:

- Inside <manifest>, above <application>, add:
    <uses-permission android:name="android.permission.INTERNET"/>
- Inside <application>, add:
    android:usesCleartextTraffic="true"
  (needed because the bot server on your LAN uses http://)

## 3. iOS (only if you build for iPhone, needs a Mac)
Edit ios/Runner/Info.plist and add:

    <key>NSAppTransportSecurity</key>
    <dict>
      <key>NSAllowsLocalNetworking</key>
      <true/>
    </dict>

## 4. Run
Start the bot server on your computer:

    python -m binance_trade_bot.api_server

Then run the app:

    flutter run

In the app, set Server URL to your computer's LAN IP, e.g. http://192.168.1.10:5123.
Phone and computer must be on the same Wi-Fi.
