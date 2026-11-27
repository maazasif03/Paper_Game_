# Proguard / R8 rules for StonePaper Android

# --- StonePaper Native MediaPipe Bridge ---
-keep class com.example.stone_paper.** { *; }

# --- Google MediaPipe Tasks Vision & Core ---
# Keep all public + internal MediaPipe classes and their members.
# This is essential: MediaPipe uses reflection to find fields (e.g. "platform_")
# on protobuf-generated classes. If those are renamed or stripped, it throws:
#   RuntimeException: Field platform_ for <obfuscated> not found.
-keep class com.google.mediapipe.** { *; }
-keepclassmembers class com.google.mediapipe.** { *; }
-keep class com.google.mediapipe.**$* { *; }
-keepclassmembers class com.google.mediapipe.**$* { *; }

# --- Protocol Buffers (GeneratedMessageLite) ---
# MediaPipe Tasks Vision relies on reflection to inspect Protobuf GeneratedMessageLite fields
# (such as "platform_", "subgraph_", etc.). Without these rules, R8 renames or strips these
# in release builds, causing "RuntimeException: Field platform_ for [obfuscated_class] not found".
-keep class com.google.protobuf.** { *; }
-keepclassmembers class com.google.protobuf.** { *; }
-keep class com.google.protobuf.**$* { *; }
-keepclassmembers class * extends com.google.protobuf.GeneratedMessageLite {
    <fields>;
    *;
}
-keep class com.google.mediapipe.proto.** { *; }
-keepclassmembers class com.google.mediapipe.proto.** { *; }

# --- Keep ALL fields in classes that extend GeneratedMessageLite ---
# This is the core fix for the "Field platform_ not found" family of errors.
-keepclassmembers,allowoptimization class * extends com.google.protobuf.GeneratedMessageLite {
    <fields>;
    private static final ** DEFAULT_INSTANCE;
    private static volatile ** INSTANCE;
}

# --- Native JNI Methods ---
-keepclasseswithmembernames class * {
    native <methods>;
}

# --- TensorFlow Lite & FlatBuffers ---
-keep class org.tensorflow.lite.** { *; }
-keepclassmembers class org.tensorflow.lite.** { *; }
-dontwarn org.tensorflow.lite.**

# --- Google Common Flogger ---
-keep class com.google.common.flogger.** { *; }

# --- Flutter & Dart ---
-keep class io.flutter.** { *; }
-keep class io.flutter.plugin.common.** { *; }

# --- Reflection & Annotation Attributes ---
-keepattributes InnerClasses,EnclosingMethod,Signature,AnnotationDefault,RuntimeVisibleAnnotations,RuntimeVisibleParameterAnnotations,*Annotation*

# --- Don't warn on optional / unresolved compile-only dependencies ---
-dontwarn com.google.mediapipe.**
-dontwarn com.google.protobuf.**
-dontwarn com.google.common.flogger.**
-dontwarn com.google.android.play.core.**
