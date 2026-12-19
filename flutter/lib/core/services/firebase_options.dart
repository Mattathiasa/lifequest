// PLACEHOLDER — run `flutterfire configure` to replace this file.
//
// Steps:
//   1. Create a Firebase project at https://console.firebase.google.com
//   2. Register Android app: package com.mattathias.lifequest
//   3. Register iOS app: bundle ID com.mattathias.lifequest
//   4. Enable Analytics and Crashlytics in the Firebase console
//   5. Install the CLI:  dart pub global activate flutterfire_cli
//   6. Run:              flutterfire configure
//      This overwrites this file with real keys.
//
// Until step 6 is complete, Firebase initialisation is skipped gracefully —
// the app continues to work without crash reporting or analytics.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return _web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return _android;
      case TargetPlatform.iOS:
        return _iOS;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not configured for this platform. '
          'Run `flutterfire configure` to generate real options.',
        );
    }
  }

  static const FirebaseOptions _android = FirebaseOptions(
    apiKey: 'PLACEHOLDER_RUN_FLUTTERFIRE_CONFIGURE',
    appId: '1:000000000000:android:0000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'lifequest-placeholder',
    storageBucket: 'lifequest-placeholder.appspot.com',
  );

  static const FirebaseOptions _iOS = FirebaseOptions(
    apiKey: 'PLACEHOLDER_RUN_FLUTTERFIRE_CONFIGURE',
    appId: '1:000000000000:ios:0000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'lifequest-placeholder',
    storageBucket: 'lifequest-placeholder.appspot.com',
    iosBundleId: 'com.mattathias.lifequest',
  );

  static const FirebaseOptions _web = FirebaseOptions(
    apiKey: 'PLACEHOLDER_RUN_FLUTTERFIRE_CONFIGURE',
    appId: '1:000000000000:web:0000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'lifequest-placeholder',
    storageBucket: 'lifequest-placeholder.appspot.com',
  );
}
