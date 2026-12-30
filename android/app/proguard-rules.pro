# Flutter Wrapper & Engine
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod

# Ignore unused optional Play Core deferred-components classes referenced by Flutter embedding
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**

# SQLite (sqflite)
-keep class com.tekartik.sqflite.** { *; }

# Local Notifications (flutter_local_notifications + Gson serialization)
-keep class com.dexterous.** { *; }
-keep class com.google.gson.** { *; }
-keep class androidx.media.** { *; }
-keepattributes SourceFile,LineNumberTable
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# Google Sign-In, Play Services & Google APIs (google_sign_in + googleapis)
-keep class io.flutter.plugins.googlesignin.** { *; }
-keep class com.google.android.gms.** { *; }
-keep class com.google.api.client.** { *; }
-keep class com.google.auth.** { *; }
-keep class com.google.http.** { *; }
-dontwarn com.google.api.client.**
-dontwarn com.google.auth.**
-dontwarn com.google.android.gms.**
-dontwarn javax.annotation.**
-dontwarn org.apache.http.**

# Biometric Unlock (local_auth)
-keep class io.flutter.plugins.localauth.** { *; }
-keep class androidx.biometric.** { *; }

# Encrypted Keystore Storage (flutter_secure_storage + Tink)
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-keep class androidx.security.** { *; }
-keep class com.google.crypto.tink.** { *; }
-dontwarn com.google.crypto.tink.**

# FileProvider, OTA Installer, File Picker, Share & Permissions
-keep class androidx.core.content.FileProvider { *; }
-keep class com.crazecoder.openfile.** { *; }
-keep class com.mr.flutter.plugin.filepicker.** { *; }
-keep class com.baseflow.permissionhandler.** { *; }
-keep class dev.fluttercommunity.plus.** { *; }
-keep class com.github.dart_lang.jni.** { *; }

# Firebase Core & Firebase Auth
-keep class com.google.firebase.** { *; }
-keep class io.flutter.plugins.firebase.** { *; }
-dontwarn com.google.firebase.**

# Prevent R8 warnings on optional desktop/error-prone annotations
-dontwarn com.google.errorprone.annotations.**
-dontwarn org.jspecify.annotations.**
-dontwarn org.checkerframework.**
-dontwarn java.awt.**
-dontwarn javax.swing.**
