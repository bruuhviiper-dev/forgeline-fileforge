# Flutter wrapper
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# sqflite
-keep class com.tekartik.sqflite.** { *; }

# In-app purchase / Play Billing
-keep class com.android.billingclient.** { *; }

# FileProvider (used by share_plus and open_file_plus for file sharing)
-keep class androidx.core.content.FileProvider { *; }

# Kotlin coroutines (used internally by several plugins)
-keepclassmembernames class kotlinx.** { volatile <fields>; }
-dontwarn kotlinx.coroutines.**

# Keep models and reflection metadata
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes Exceptions
-keepattributes InnerClasses

# Flutter deferred components — suppress warnings
-dontwarn com.google.android.play.core.splitcompat.SplitCompatApplication
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**

# Reduce R8 memory: keep ads SDK classes to avoid deep analysis
-keep class com.google.ads.** { *; }
-keep class com.google.android.gms.ads.** { *; }
-dontwarn com.google.android.gms.ads.**
-dontwarn com.google.ads.**