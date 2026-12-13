# PlanB Android R8 / ProGuard rules
# Keep Flutter, PowerSync SQLite JNI, local notifications, speech recognition,
# Google Sign-In, PostHog, and Sentry classes intact while obfuscating app code.

# Flutter wrapper & engine
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# Keep Kotlin coroutines & annotations
-keepnames class kotlinx.coroutines.internal.MainDispatcherFactory {}
-keepnames class kotlinx.coroutines.CoroutineExceptionHandler {}
-dontwarn kotlinx.coroutines.**

# Keep PowerSync / SQLite native JNI bindings
-keep class com.powersync.** { *; }
-keep class org.sqlite.** { *; }
-dontwarn com.powersync.**

# Keep flutter_local_notifications receivers & Gson models
-keep class com.dexterous.** { *; }
-keepclassmembers class * extends java.lang.Enum { *; }

# Keep Sentry line numbers & source file names for readable stack traces
-keepattributes LineNumberTable,SourceFile
-renamesourcefileattribute SourceFile
-keep class io.sentry.** { *; }
-dontwarn io.sentry.**

# Keep PostHog SDK classes
-keep class com.posthog.** { *; }
-dontwarn com.posthog.**

# Keep Google Sign-In & Play Services
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**
