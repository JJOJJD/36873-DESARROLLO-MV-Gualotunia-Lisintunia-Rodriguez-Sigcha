import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions? get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    return null;
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBPWX-y9uTODmY6Bo0M7HlCSMN_7-Bhep8',
    appId: '1:277278167299:android:fe58ab0f7be02a849d1936',
    messagingSenderId: '277278167299',
    projectId: 'appmoviles-f9767',
    storageBucket: 'appmoviles-f9767.firebasestorage.app',
  );
}
