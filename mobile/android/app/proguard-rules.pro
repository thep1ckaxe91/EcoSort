# Keep LiteRT / TensorFlow Lite JNI and reflection entrypoints for tflite_flutter
-keep class org.tensorflow.lite.** { *; }
-keep class com.google.ai.edge.litert.** { *; }
-dontwarn org.tensorflow.**
-dontwarn com.google.ai.edge.litert.**
