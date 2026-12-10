---
title: Android deferred components require Play Feature Delivery
description: >-
  The Flutter Android embedding now uses Play Feature Delivery
  instead of the Play Core library for deferred components.
---

{% render "docs/breaking-changes.md" %}

## Summary

Android apps that use deferred components must depend on
`com.google.android.play:feature-delivery` instead of
`com.google.android.play:core`.
Apps that still depend on Play Core can fail to build in release mode
with `Missing class com.google.android.gms.tasks.Task` errors from R8,
or crash with a `java.lang.NoSuchMethodError`
when they load a deferred component.

## Background

Flutter's default deferred components implementation,
`PlayStoreDeferredComponentManager`, uses Google Play's
split install APIs to download deferred components.
The Flutter Android embedding was previously compiled against
the monolithic Play Core library (`com.google.android.play:core`),
and the [deferred components guide][] told apps to add it.

Play Core 1.x is incompatible with apps that target
Android 14 (API 34) or later,
and Google Play Console flags apps that include it.
Google split Play Core into standalone libraries,
such as Play Feature Delivery.
Play Feature Delivery returns
`com.google.android.gms.tasks.Task` from its APIs
instead of `com.google.android.play.core.tasks.Task`,
so apps couldn't switch libraries without the
embedding crashing ([Issue 195160][]).

The Flutter Android embedding is now compiled against
Play Feature Delivery 2.1.0.
The embedding doesn't declare Play Feature Delivery as a dependency,
so apps that use deferred components must add it themselves.

In release builds of apps that haven't migrated,
R8 can fail with errors like the following:

```plaintext
Missing class com.google.android.gms.tasks.Task (referenced from: void io.flutter.embedding.engine.deferredcomponents.PlayStoreDeferredComponentManager.installDeferredComponent(int, java.lang.String))
```

If the build succeeds, for example because another dependency
includes the `com.google.android.gms.tasks` classes,
the app crashes when it calls `loadLibrary()` on a deferred import
with an error like the following:

```plaintext
java.lang.NoSuchMethodError: No interface method startInstall(Lcom/google/android/play/core/splitinstall/SplitInstallRequest;)Lcom/google/android/gms/tasks/Task; in class Lcom/google/android/play/core/splitinstall/SplitInstallManager;
```

Because `loadLibrary()` reaches the embedding through native code,
crash reports can show this as a native crash (`SIGABRT`)
with the Java error logged right before it.

## Migration guide

In your app-level `build.gradle.kts` or `build.gradle` file,
replace the Play Core dependency with Play Feature Delivery.

Code before migration:

<Tabs key="android-build-language">
<Tab name="Kotlin">

```kotlin title="android/app/build.gradle.kts"
dependencies {
    implementation("com.google.android.play:core:1.8.0")
}
```

</Tab>
<Tab name="Groovy">

```groovy title="android/app/build.gradle"
dependencies {
    implementation "com.google.android.play:core:1.8.0"
}
```

</Tab>
</Tabs>

Code after migration:

<Tabs key="android-build-language">
<Tab name="Kotlin">

```kotlin title="android/app/build.gradle.kts"
dependencies {
    implementation("com.google.android.play:feature-delivery:2.1.0")
}
```

</Tab>
<Tab name="Groovy">

```groovy title="android/app/build.gradle"
dependencies {
    implementation "com.google.android.play:feature-delivery:2.1.0"
}
```

</Tab>
</Tabs>

The same applies to any other Play Core version, such as `1.10.3`.
Remove Play Core instead of keeping both libraries.
The two libraries contain many of the same classes,
so keeping both causes duplicate class build errors.

Play Core can also come in through other dependencies.
If you use `com.google.android.play:core-ktx`,
replace it with `com.google.android.play:feature-delivery-ktx:2.1.0`.
If you still see duplicate class errors,
run `./gradlew :app:dependencies` from your `android` directory
to find which dependency brings in Play Core,
and migrate it as described in Android's [Play Core migration guide][].
If your own Android code imports `com.google.android.play.core.tasks.*`,
change those imports to `com.google.android.gms.tasks.*`.

Play Feature Delivery keeps the same package names as Play Core
for its split install classes, such as
`com.google.android.play.core.splitcompat.SplitCompatApplication`.
If your app uses `FlutterPlayStoreSplitApplication`,
`SplitCompatApplication`, or `SplitCompat`,
you don't need to change your `AndroidManifest.xml` or app code.

If R8 reports missing `com.google.android.gms.tasks` or
`com.google.android.play.core` classes,
add the Play Feature Delivery dependency
instead of adding `-dontwarn` rules.
`-dontwarn` rules hide the missing dependency
until the app crashes at runtime.
If your app doesn't use deferred components,
these errors usually come from a broad keep rule,
such as `-keep class io.flutter.** { *; }`.
Narrow that rule instead.

## Timeline

Landed in version: TBD<br>
In stable release: Not yet

## References

Relevant issues:

* [Issue 195160][]

Relevant PRs:

* [Migrate deferred components to Play Feature Delivery][]

[deferred components guide]: /perf/deferred-components
[Issue 195160]: {{site.repo.flutter}}/issues/195160
[Migrate deferred components to Play Feature Delivery]: {{site.repo.flutter}}/pull/197794
[Play Core migration guide]: {{site.android-dev}}/guide/playcore#playcore-migration
