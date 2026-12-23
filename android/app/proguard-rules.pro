# flutter_local_notifications keeps scheduled notifications with Gson
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.dexterous.** { *; }
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken

# Plugins reached through the Flutter plugin registry and through platform
# channels. Their names are resolved at runtime, so R8 cannot see the call.
-keep class io.flutter.** { *; }
-keep class com.baseflow.** { *; }
-keep class com.ryanheise.** { *; }
-keep class dev.fluttercommunity.plus.** { *; }
