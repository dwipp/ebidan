########################################
# Flutter — entry point JNI dari libapp.so
# (flutter gradle plugin sudah menyuntikkan consumer rules untuk
#  embedding; keep ini memastikan bridge plugin tidak di-rename)
########################################
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

########################################
# CATATAN RAMPING 17 Des 2026 (fix warning Play "DEX code
# optimisation is below our threshold: Obfuscation 11%")
#
# Sebelumnya file ini memakai -keep class X.** { *; } blanket untuk
# androidx, kotlin, firebase, gms, billing, mlkit, retrofit, gson —
# padahal itulah mayoritas isi DEX, jadi R8 hanya boleh me-rename
# ±11% kelas dan Play menandai app di bawah ambang 25%.
#
# Semua library di bawah ship consumer ProGuard/R8 rules sendiri di
# AAR-nya (firebase, play-services, billingclient, mlkit, androidx,
# kotlin) — cukup andalkan itu. Kalau release build gagal jalan atau
# ada crash NoClassDefFound/ClassNotFoundException di device, tambahkan
# keep SESEDAPI (narrow), bukan blanket lagi.
########################################

-dontwarn com.google.android.play.core.**
-dontwarn com.android.billingclient.**
-dontwarn java.lang.invoke.*
-dontwarn org.codehaus.mojo.animal_sniffer.IgnoreJRERequirement

# google_mlkit_text_recognition: plugin mereferensikan recognizer
# bahasa lain (chinese/devanagari/japanese/korean) yang tidak dibawa
# dependency latin-only ini — aman di-dontwarn, dipakai hanya bila
# model bahasa itu ditambahkan.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Retensi debug info agar stacktrace di Play Console bisa
# dideobfuskasi memakai mapping.txt (di-upload CI ke Play).
-keepattributes SourceFile,LineNumberTable
