# Keep Flutter embedding & engine classes under R8
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }

# Keep Flutter plugins and exact parameter/return descriptors for Dart JNI bindings
-keep,includedescriptorclasses class io.flutter.plugins.** { *; }
-keep,includedescriptorclasses class com.github.dart_lang.jni.** { *; }
-keep,includedescriptorclasses class com.github.dart_lang.jni_flutter.** { *; }
-keep,includedescriptorclasses class dev.fluttercommunity.plus.sensors.** { *; }
-keep,includedescriptorclasses class dev.steenbakker.mobile_scanner.** { *; }

# Kotlin & AndroidX classes referenced directly in JNI FindClass / GetMethodID signatures
-keep class kotlin.coroutines.** { *; }
-keep class kotlin.Unit { *; }
-keep class kotlin.Result { *; }
-keep class kotlin.Result$Failure { *; }
-keep class kotlin.enums.EnumEntries { *; }
-keep class kotlin.jvm.internal.DefaultConstructorMarker { *; }
-keep class androidx.datastore.** { *; }

-dontwarn com.google.android.play.core.**
-dontwarn com.google.mlkit.**
-dontwarn com.google.android.gms.**
