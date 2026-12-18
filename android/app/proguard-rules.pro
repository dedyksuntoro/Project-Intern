# Flutter wrapper & optional Play Core deferred components
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn com.google.android.play.core.**

# Keep image_cropper / uCrop
-dontwarn com.yalantis.ucrop**
-keep class com.yalantis.ucrop** { *; }
-keep interface com.yalantis.ucrop** { *; }

# Keep flutter_secure_storage / Tink / OkHttp
-dontwarn com.google.crypto.tink.**
-dontwarn okhttp3.**
-dontwarn okio.**
-keep class com.it_nomads.fluttersecurestorage.** { *; }
