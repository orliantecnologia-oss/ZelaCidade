# Flutter Wrapper & Embedding
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# Keep Generated Plugin Registrant & Platform Channels
-keep class io.flutter.plugins.GeneratedPluginRegistrant { *; }
-keepclassmembers class * {
    @androidx.annotation.Keep <methods>;
}

# Image Picker & Geolocator / Play Services Location
-keep class com.baseflow.geolocator.** { *; }
-keep class com.baseflow.permissionhandler.** { *; }
-keep class io.flutter.plugins.imagepicker.** { *; }
-keep class io.flutter.plugins.sharedpreferences.** { *; }
-keep class com.it_nomads.fluttersecurestorage.** { *; }

# Keep generic signatures & annotations
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes Exceptions
