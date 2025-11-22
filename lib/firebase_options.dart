import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Replace every placeholder below with the values from your Firebase project.
/// You can generate this file automatically by running `flutterfire configure`.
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
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAK3Of_C2lmiKVm7DtKuBjklkv2PXRoEzk',
    appId: '1:585409538114:web:f36b26771c5bd81e9025db',
    messagingSenderId: '585409538114',
    projectId: 'lab-tool-a1e1e',
    authDomain: 'lab-tool-a1e1e.firebaseapp.com',
    storageBucket: 'lab-tool-a1e1e.firebasestorage.app',
    measurementId: 'G-TH6VXNR1JG',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBx6IV5pWjxvGt6CGrLYfCGLaT90mdiClE',
    appId: '1:585409538114:android:8010d9e1e0e40c3d9025db',
    messagingSenderId: '585409538114',
    projectId: 'lab-tool-a1e1e',
    storageBucket: 'lab-tool-a1e1e.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCXUQjPdxL9QDjyBXpokIMWdZlmmp215ik',
    appId: '1:585409538114:ios:6bdef040eae44c4e9025db',
    messagingSenderId: '585409538114',
    projectId: 'lab-tool-a1e1e',
    storageBucket: 'lab-tool-a1e1e.firebasestorage.app',
    iosClientId:
        '585409538114-c7b45ns8pat8n717hli1qohr6sp8hrcn.apps.googleusercontent.com',
    iosBundleId: 'com.example.labTool',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyCXUQjPdxL9QDjyBXpokIMWdZlmmp215ik',
    appId: '1:585409538114:ios:6bdef040eae44c4e9025db',
    messagingSenderId: '585409538114',
    projectId: 'lab-tool-a1e1e',
    storageBucket: 'lab-tool-a1e1e.firebasestorage.app',
    iosClientId:
        '585409538114-c7b45ns8pat8n717hli1qohr6sp8hrcn.apps.googleusercontent.com',
    iosBundleId: 'com.example.labTool',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyAK3Of_C2lmiKVm7DtKuBjklkv2PXRoEzk',
    appId: '1:585409538114:web:f9d2c4683c92e6979025db',
    messagingSenderId: '585409538114',
    projectId: 'lab-tool-a1e1e',
    authDomain: 'lab-tool-a1e1e.firebaseapp.com',
    storageBucket: 'lab-tool-a1e1e.firebasestorage.app',
    measurementId: 'G-Y4ZZ8L8NFZ',
  );
}
