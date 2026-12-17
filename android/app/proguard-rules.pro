# ML Kit's text recognizer references the optional Chinese, Devanagari, Japanese and Korean
# models. The app bundles only the Latin model, so these classes are missing on purpose.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# ML Kit's MlKitInitProvider creates its component registrars by reflection from the manifest. R8
# keeps their names but strips the unused-looking no-argument constructors, and text recognition
# then fails in release builds only.
-keep class com.google.mlkit.**.*Registrar { <init>(); }
