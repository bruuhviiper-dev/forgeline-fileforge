# Flutter wrapper
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# sqflite
-keep class com.tekartik.sqflite.** { *; }

# In-app purchase / Play Billing
-keep class com.android.billingclient.** { *; }

# Keep models (used via reflection in sqflite)
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes Exceptions

# Flutter deferred components — suppress warnings
-dontwarn com.google.android.play.core.splitcompat.SplitCompatApplication
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**
