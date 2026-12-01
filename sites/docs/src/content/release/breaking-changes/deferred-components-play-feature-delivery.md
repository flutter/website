---
title: Deferred components require Play Feature Delivery
description: >-
  The Flutter Android embedding now uses Play Feature Delivery
  instead of the deprecated Play Core library for deferred components.
---

{% render "docs/breaking-changes.md" %}

## Summary

Android apps that use deferred components must depend on
`com.google.android.play:feature-delivery` instead of
`com.google.android.play:core`.
Apps that still depend on Play Core crash with a
`NoSuchMethodError` when they load a deferred component.

## Background

Flutter's default deferred components implementation,
`PlayStoreDeferredComponentManager`, uses Google Play's
split install APIs to download deferred components.
The Flutter Android embedding was previously compiled against
the monolithic Play Core library (`com.google.android.play:core`),
and the [deferred components][] guide told apps to add it.

Google Play rejects Play Core 1.x for apps that target
Android 14 (API 34) or later.
Google replaced it with standalone libraries,
such as Play Feature Delivery.
Play Feature Delivery returns
`com.google.android.gms.tasks.Task` from its APIs
instead of `com.google.android.play.core.tasks.Task`,
so apps couldn't switch libraries without the
embedding crashing.

The Flutter Android embedding is now compiled against
Play Feature Delivery 2.1.0.
The embedding doesn't bundle the library,
so apps that use deferred components must still add it.

Apps that haven't migrated crash when they call `loadLibrary()`
on a deferred import, with an error like the following:

```plaintext
java.lang.NoSuchMethodError: No interface method startInstall(Lcom/google/android/play/core/splitinstall/SplitInstallRequest;)Lcom/google/android/gms/tasks/Task; in class Lcom/google/android/play/core/splitinstall/SplitInstallManager;
```

## Migration guide

In your app-level `build.gradle.kts` or `build.gradle` file,
replace the Play Core dependency with Play Feature Delivery.

Code before migration:

```kotlin title="android/app/build.gradle.kts"
dependencies {
    implementation("com.google.android.play:core:1.8.0")
}
```

Code after migration:

```kotlin title="android/app/build.gradle.kts"
dependencies {
    implementation("com.google.android.play:feature-delivery:2.1.0")
}
```

If you use Groovy:

Code before migration:

```groovy title="android/app/build.gradle"
dependencies {
    implementation "com.google.android.play:core:1.8.0"
}
```

Code after migration:

```groovy title="android/app/build.gradle"
dependencies {
    implementation "com.google.android.play:feature-delivery:2.1.0"
}
```

If your app uses other Play Core features,
such as in-app updates or in-app reviews,
migrate those to their standalone libraries too.
If your own code imports `com.google.android.play.core.tasks.*`,
switch those imports to `com.google.android.gms.tasks.*`.
To learn more, check out Android's [Play Core migration guide][].

If you use `FlutterPlayStoreSplitApplication` or
`SplitCompatApplication`, you don't need any other changes.

## Timeline

Landed in version: TBD<br>
In stable release: Not yet

## References

Relevant issues:

* [Issue 195160][]

Relevant PRs:

* [Migrate deferred components to Play Feature Delivery][]

[deferred components]: /perf/deferred-components
[Issue 195160]: {{site.repo.flutter}}/issues/195160
[Migrate deferred components to Play Feature Delivery]: {{site.repo.flutter}}/pull/195272
[Play Core migration guide]: {{site.android-dev}}/guide/playcore#playcore-migration
