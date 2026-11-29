# Keep Flutter & SafeShield native bridge classes
-keep class com.safeshield.safeshield.** { *; }
-keepattributes Signature,InnerClasses,EnclosingMethod

# WorkManager, Room & App Startup (prevents R8 stripping WorkDatabase_Impl.<init>)
-keep class androidx.work.** { *; }
-keep class * extends androidx.work.Worker {
    public <init>(android.content.Context, androidx.work.WorkerParameters);
}
-keep class * extends androidx.work.CoroutineWorker {
    public <init>(android.content.Context, androidx.work.WorkerParameters);
}
-keep class * extends androidx.work.ListenableWorker {
    public <init>(android.content.Context, androidx.work.WorkerParameters);
}
-keep class * extends androidx.room.RoomDatabase {
    public <init>();
}
-keep class * extends androidx.room.RoomOpenHelper$Delegate { *; }
-keep class * extends androidx.startup.Initializer {
    public <init>();
}

# Biometric & AppCompat
-keep class androidx.biometric.** { *; }

# Sqflite
-keep class com.tekartik.sqflite.** { *; }
