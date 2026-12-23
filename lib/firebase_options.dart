// Generated Firebase configuration for the existing cafeteria Firebase project.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError('This platform is not configured for Firebase.');
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAlYGZJM6VE1dQhpvxnrauIKV_X-WPIH0I',
    appId: '1:719278971252:web:60e82219ee999f78dab421',
    messagingSenderId: '719278971252',
    projectId: 'cafeteria-app-9866a',
    authDomain: 'cafeteria-app-9866a.firebaseapp.com',
    storageBucket: 'cafeteria-app-9866a.firebasestorage.app',
    measurementId: 'G-NDP97QE7M8',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAtbn2G8ZwmNyOf4Bt_cBgyvPKyQy42M04',
    appId: '1:719278971252:android:be67a78e1bcb1436dab421',
    messagingSenderId: '719278971252',
    projectId: 'cafeteria-app-9866a',
    storageBucket: 'cafeteria-app-9866a.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyArxwajfQht_pSYLDpp3Uj_dxHwLfO60GY',
    appId: '1:719278971252:ios:7ba551f1b1d09739dab421',
    messagingSenderId: '719278971252',
    projectId: 'cafeteria-app-9866a',
    storageBucket: 'cafeteria-app-9866a.firebasestorage.app',
    iosBundleId: 'com.cafeteria.cafeteriaApp',
  );
}
