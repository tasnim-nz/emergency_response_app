import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBud-BwFJgPGM55v9-3OFpFHS_jLYZi0TA',
    appId: '1:153895527812:web:04f37321b6f6d545c829d1',
    messagingSenderId: '153895527812',
    projectId: 'khulna-emergency',
    authDomain: 'khulna-emergency.firebaseapp.com',
    storageBucket: 'khulna-emergency.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBud-BwFJgPGM55v9-3OFpFHS_jLYZi0TA',
    appId: '1:153895527812:android:04f37321b6f6d545c829d1',
    messagingSenderId: '153895527812',
    projectId: 'khulna-emergency',
    storageBucket: 'khulna-emergency.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBud-BwFJgPGM55v9-3OFpFHS_jLYZi0TA',
    appId: '1:153895527812:ios:04f37321b6f6d545c829d1',
    messagingSenderId: '153895527812',
    projectId: 'khulna-emergency',
    storageBucket: 'khulna-emergency.firebasestorage.app',
    iosBundleId: 'com.example.khulnaEmergencyResponse',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyBud-BwFJgPGM55v9-3OFpFHS_jLYZi0TA',
    appId: '1:153895527812:macos:04f37321b6f6d545c829d1',
    messagingSenderId: '153895527812',
    projectId: 'khulna-emergency',
    storageBucket: 'khulna-emergency.firebasestorage.app',
    iosBundleId: 'com.example.khulnaEmergencyResponse',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyBud-BwFJgPGM55v9-3OFpFHS_jLYZi0TA',
    appId: '1:153895527812:web:04f37321b6f6d545c829d1',
    messagingSenderId: '153895527812',
    projectId: 'khulna-emergency',
    authDomain: 'khulna-emergency.firebaseapp.com',
    storageBucket: 'khulna-emergency.firebasestorage.app',
  );
}
