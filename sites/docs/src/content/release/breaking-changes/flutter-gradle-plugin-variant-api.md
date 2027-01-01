---
title: Flutter Gradle Plugin uses the Android Gradle Plugin Variant API
description: >-
  The Flutter Gradle Plugin configures Android builds using AGP's public
  Variant API instead of legacy variant callbacks.
  Learn what changed in Flutter 3.50 and whether your Android build needs updates.
---

{% render "docs/breaking-changes.md" %}

## Summary

Starting in Flutter 3.50, the Flutter Gradle Plugin configures Android builds
through the Android Gradle Plugin (AGP) [Variant API][] instead of
`android.applicationVariants`.
This unblocks building with the [new AGP DSL][] (`android.newDsl=true`),
and most projects need no changes.

Before upgrading, make sure your project uses
[supported Flutter 3.50 versions][min-versions]
(Gradle 9.3.1, AGP 9.1.1, and Kotlin Gradle plugin 2.4.10 if applied).
Standard `flutter run`, APK, app bundle, AAR, and add-to-app builds
produce the same outputs at the same file paths.
Because Flutter 3.50 still defaults to `android.newDsl=false`,
most existing `applicationVariants` scripts continue to run unchanged.
The main exceptions are scripts that compute custom `--split-per-abi`
version codes or look up Flutter's Gradle tasks directly.

:::important Use Flutter 3.50.1 or later
Upgrade straight to Flutter 3.50.1 or later.
It fixes three Android regressions from 3.50.0:

| 3.50.0 regression | Symptom | Issue |
| :--- | :--- | :--- |
| Plugin build-type failure | Setting `applicationIdSuffix`, `isShrinkResources`, `buildConfigField`, or `resValue` on `profile` or custom build types broke plugins with `Library projects cannot set applicationIdSuffix` or `Resource shrinker cannot be used for libraries`. | [Issue 196412][], [Issue 196696][] |
| Skipped manifest ABI offsets | `flutter build apk --split-per-abi` skipped per-ABI `versionCode` offsets when `android:versionCode` was set only in `src/main/AndroidManifest.xml`. | [Issue 196559][] |
| Omitted hidden assets | Android builds dropped dot-prefixed asset files (such as `.env`) and underscore-prefixed asset directories. | [Issue 196444][] |

Starting in 3.50.1, `--split-per-abi` builds also fail when `android {}` omits
`versionCode` and the main manifest doesn't set a positive 32-bit decimal
`android:versionCode`, or when adding the ABI offset overflows.
Refer to [Fix split-per-ABI version code errors][vc-split] if you hit this.
:::

### Check whether your app needs updates

If any of the cases below match your project or build errors,
jump straight to that section.
If none apply, your app needs no migration changes for Flutter 3.50.

#### Split-per-ABI version codes

- Your Gradle script computes custom version codes in variant callbacks,
  or hits `resolveManifestVersionCode` or `CircularEvaluationException` errors:
  refer to [Customize version codes in Gradle build scripts][vc-custom].
- `--split-per-abi` fails with a missing `versionCode` error or a circular
  dependency on `resolveManifestVersionCode<Variant>`:
  refer to [Fix split-per-ABI version code errors][vc-split].

#### Uncommon build patterns

Most apps don't use these patterns; skip the sections below unless your
Gradle scripts or error logs match:

- Setting `outputFileName`, copying built APKs, or hitting errors mentioning
  `SingleArtifact.APK`:
  refer to [Rename, copy, or transform APK outputs][apk-outputs].
- `UnknownTaskException` or `ClassCastException` on
  `copyFlutterAssets<Variant>`, or reading intermediate
  `merge<Variant>Assets` directories:
  refer to [Configure Flutter Gradle tasks in build scripts][flutter-tasks].
- Warnings about `flutter.hostAppProjectName`, custom host build types, or
  `flutter build aar --flavor`:
  refer to [Update add-to-app projects and AAR builds][add-to-app].
- Testing `android.newDsl=true` early:
  refer to [Opt in to the new AGP DSL early][opt-in].

### For plugin authors

If you maintain an Android plugin that uses legacy variant APIs or references
Flutter's Gradle tasks, skip the app sections and jump straight to
[Migrate Android plugins][plugins].

## Background

AGP 9 turns on the new DSL by default and deprecates the legacy variant APIs,
which aren't available once `android.newDsl=true` is set.
On the [AGP 10 roadmap][AGP migration timeline], those legacy APIs and the
`android.newDsl=false` opt-out are scheduled for removal.
Moving the Flutter Gradle Plugin to `androidComponents.onVariants` prepares
Flutter for the new DSL and AGP 10.

## Migration guide

The examples below use Kotlin DSL (`build.gradle.kts`),
though the same AGP [Variant API][] works in Groovy `build.gradle` files.
In Groovy, append `.INSTANCE` to Kotlin object references
(for example, `SingleArtifact.APK.INSTANCE`).

### Customize version codes in Gradle build scripts

In Flutter 3.47 and earlier, Flutter applied per-ABI offsets by setting
`output.versionCodeOverride` inside `applicationVariants`.
That left `variant.versionCode` untouched, so custom app callbacks still saw
the un-offset base number.
In Flutter 3.50, Flutter writes each ABI's offset directly to
`output.versionCode` inside `androidComponents.onVariants`.
Because Flutter's plugin is applied in `plugins {}` before the rest of your
build script executes, your callbacks run after Flutter's, so reading
`output.versionCode` or legacy `variant.versionCode` returns Flutter's
already-offset value (`abiOffset * 1000 + versionCode`, where `abiOffset` is 1
for `armeabi-v7a`, 2 for `arm64-v8a`, and 4 for `x86_64`).

This is easy to miss because scripts that add to or multiply that value
silently produce inflated version codes.
Multiplying an already-offset value (for example, by `1000` or `10000`)
can also overflow a 32-bit signed integer (`2,147,483,647`),
failing the build or wrapping to an invalid code.
Even when the result fits in 32 bits, Google Play treats higher numbers as
valid upgrades, so a broken formula can ship without an error, and you can't
roll back to your intended numbering later because Play rejects lower
`versionCode` values.

A quick way to check your app is to build `--split-per-abi` release APKs with
the same `--build-number` on Flutter 3.47 and 3.50,
then compare them with `apkanalyzer`:

```bash
apkanalyzer manifest version-code build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

If Flutter 3.50 reports a higher code than 3.47, or if Gradle fails with
`resolveManifestVersionCode` or `CircularEvaluationException`,
update your build script.

Instead of reading or mapping `output.versionCode` or legacy
`variant.versionCode`, compute your custom codes from a base you control
(such as `flutter.versionCode`, a flavor's version code, or your own Gradle
`Provider`).

For example, a typical legacy `applicationVariants` block looks like this:

```groovy title="<flutter-project>/android/app/build.gradle"
def abiCodes = ['armeabi-v7a': 1, 'arm64-v8a': 2, 'x86_64': 4]

android.applicationVariants.all { variant ->
    variant.outputs.each { output ->
        def abiOffset = abiCodes.get(output.getFilter(OutputFile.ABI))
        if (abiOffset != null) {
            output.versionCodeOverride = abiOffset * 1000 + variant.versionCode * 10000
        }
    }
}
```

Replace it with an `androidComponents.onVariants` block that calculates from
`flutter.versionCode` directly.
Put the import at the top of `build.gradle.kts` and add `androidComponents {}`
alongside `android {}`:

```kotlin title="<flutter-project>/android/app/build.gradle.kts"
import com.android.build.api.variant.FilterConfiguration

val abiCodes = mapOf("armeabi-v7a" to 1, "arm64-v8a" to 2, "x86_64" to 4)

android {
    defaultConfig {
        // Set a DSL versionCode so manifest resolution isn't needed.
        versionCode = flutter.versionCode
    }
}

androidComponents {
    onVariants(selector().all()) { variant ->
        variant.outputs.forEach { output ->
            // Read the ABI filter from AGP's public Variant API.
            val abi = output.filters
                .find { it.filterType == FilterConfiguration.FilterType.ABI }
                ?.identifier
            // Skip non-split builds and universal APK outputs (abi == null).
            val abiOffset = abiCodes[abi] ?: return@forEach
            // Compute from flutter.versionCode instead of output.versionCode.
            output.versionCode.set(abiOffset * 1000 + flutter.versionCode * 10000)
        }
    }
}
```

Before publishing, re-run `apkanalyzer manifest version-code` to confirm the
numbers match your expected sequence.

<details>
<summary><strong>Technical details: configuration errors and double-offset math</strong></summary>

Reading or mapping variant version codes can also fail at configuration time:

- On manifest-only split-per-ABI builds, `output.versionCode.get()` and
  `output.versionCode.orNull` fail with a "Querying the mapped value" error on
  `resolveManifestVersionCode<Variant>`.
- Mapping `output.versionCode` onto itself (for example,
  `output.versionCode.set(output.versionCode.map { it + 1 })`) throws
  `CircularEvaluationException`.
- Turning off `android.compatibility.enableLegacyApi` blocks configuration-time
  `output.versionCode` reads even when `defaultConfig` sets a version code.

When an unmigrated build succeeds, the math still comes out wrong.
For example, with build number 42, legacy `variant.versionCode` reuses a single
value AGP picks from one ABI output (1042 from `armeabi-v7a`),
so every ABI starts from 1042.
In `onVariants`, `output.versionCode` returns each ABI's own offset
(1042, 2042, or 4042).
Using the `abiOffset * 1000 + versionCode * 10000` formula above,
here is how the expected values compare against the inflated values when a
script reads `variant.versionCode` or `output.versionCode` instead of
`flutter.versionCode`:

| ABI (offset) | Expected (`flutter.versionCode`) | Unmigrated (`variant.versionCode`) | Double-offset (`output.versionCode`) |
| :--- | :--- | :--- | :--- |
| `armeabi-v7a` (1) | 421000 | 10421000 | 10421000 |
| `arm64-v8a` (2) | 422000 | 10422000 | 20422000 |
| `x86_64` (4) | 424000 | 10424000 | 40424000 |

</details>

### Fix split-per-ABI version code errors

Starting in Flutter 3.50.1, `--split-per-abi` requires a positive decimal base
`versionCode` so Flutter can compute per-ABI offsets.
If `android {}` doesn't set `versionCode` and your main manifest doesn't set a
positive integer `android:versionCode`, the build fails with an error like
this:

```plaintext noHighlight
Flutter cannot give the split APKs of variant 'release' a versionCode: its
android {} block sets no versionCode, and
<flutter-project>/android/app/src/main/AndroidManifest.xml does not set
android:versionCode. Android reads an APK without a versionCode as versionCode
0. Google Play rejects such APKs, and they cannot be installed over a build of
the app that has a versionCode. Set versionCode = flutter.versionCode in
defaultConfig (or on each product flavor).
```

The simplest fix is to set `versionCode = flutter.versionCode` in
`defaultConfig` (or on each product flavor) and remove `android:versionCode`
from your manifests:

```kotlin title="<flutter-project>/android/app/build.gradle.kts" diff
  android {
      defaultConfig {
-         // Omitted versionCode, or relied on a ${vc} manifest placeholder.
+         // Set a base versionCode so Flutter offsets each ABI APK.
+         versionCode = flutter.versionCode
          versionName = flutter.versionName
      }
  }
```

With that in place, Flutter reads `versionCode` from `android {}` and applies
`--build-number` automatically.
If you prefer a static code in the main manifest instead, set a positive
decimal `android:versionCode` in `src/main/AndroidManifest.xml`
(note that `--build-number` updates `flutter.versionCode` only).

Verify the fix by building split APKs and checking one with `apkanalyzer`:

```bash
flutter build apk --split-per-abi --build-number 42
apkanalyzer manifest version-code build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

Each ABI reports its own positive code: 1042 for `armeabi-v7a`, 2042 for
`arm64-v8a`, and 4042 for `x86_64`.
If you distribute outside Google Play and want all split APKs to share one
`versionCode`, refer to
[Keep a single version code across split APKs][vc-single].

<details>
<summary><strong>Technical details: error causes, older Flutter behavior, overflow limits, and circular dependencies</strong></summary>

When Gradle omits `versionCode`, Flutter matches AGP by reading
`android:versionCode` only from the main manifest
(`src/main/AndroidManifest.xml`), ignoring build-type, flavor, variant, and
generated manifests.
The `resolveManifestVersionCode<Variant>` task rejects missing, zero, or
negative values, as well as `${vc}` placeholders, `@integer/...` resources,
and `0x` hex literals.
This check runs for both `--split-per-abi` and `-Psplit-per-abi=true`,
even when `-P force-version-code-ignoring-abi=true` is set.

Unless `-P force-version-code-ignoring-abi=true` is set, builds also fail if
`abiOffset * 1000 + versionCode` overflows a 32-bit signed integer
(2,147,483,647).
Across all three ABIs, that puts the maximum base `versionCode` at
2,147,479,647.

This differs from earlier releases.
In 3.50.0 ([Issue 196559][]), omitting `versionCode` in `android {}` skipped
per-ABI offsets, and when the manifest omitted it too, the empty codes caused
`INSTALL_FAILED_VERSION_DOWNGRADE`.
In 3.47 and earlier, `versionCodeOverride` offset legacy `variant.versionCode`:
missing values defaulted to -1 (giving 999, 1999, and 3999),
0 gave 1000, 2000, and 4000, and non-decimal values threw
`NumberFormatException`.

Finally, if a task registered via
`variant.sources.manifests.addGeneratedManifestFile` reads
`output.versionCode`, manifest-only split builds fail with a
`Circular dependency` error mentioning `resolveManifestVersionCode<Variant>`
(even with `-P force-version-code-ignoring-abi=true`).
Setting `versionCode = flutter.versionCode` in `defaultConfig` avoids
registering that task altogether.

</details>

#### Keep a single version code across split APKs

:::caution Google Play and missing version codes
Use `force-version-code-ignoring-abi=true` only when distributing outside
Google Play, which rejects split APKs in the same release that share a
`versionCode`.
This property doesn't bypass the manifest check in
[Fix split-per-ABI version code errors][vc-split].
:::

To skip per-ABI offsets across split APKs, pass
`-P force-version-code-ignoring-abi=true` on the command line:

```bash
flutter build apk --split-per-abi -P force-version-code-ignoring-abi=true
```

Or set it persistently in `android/gradle.properties`:

```properties title="<flutter-project>/android/gradle.properties"
# Keep a single versionCode across --split-per-abi outputs.
force-version-code-ignoring-abi=true
```

## Uncommon app build customizations

Most apps need nothing in this section.
Skip it unless your Gradle scripts rename APKs, configure Flutter's Gradle
tasks, customize add-to-app or AAR builds, or opt in to the new AGP DSL early.

### Rename, copy, or transform APK outputs

Because Flutter 3.50 keeps `android.newDsl=false` by default,
existing `applicationVariants` scripts that only set `outputFileName` continue
to run until you enable `android.newDsl=true` or upgrade to AGP 10.
AGP's Variant API doesn't expose `outputFileName`, so when you migrate off
`applicationVariants` (or if your script also reads `variant.versionCode`),
register a `Copy` task that reads `SingleArtifact.APK`
(or `SingleArtifact.APK.INSTANCE` in Groovy).
If your script also reads `variant.versionCode` or `output.versionCode`,
refer to [Customize version codes in Gradle build scripts][vc-custom].

A typical legacy `outputFileName` setup in `applicationVariants` looks like
this:

```groovy title="<flutter-project>/android/app/build.gradle"
android {
    applicationVariants.all { variant ->
        variant.outputs.all { output ->
            outputFileName = outputFileName.replace("app-", "myapp-${variant.versionName}-")
        }
    }
}
```

Replace it with a `Copy` task wired to `SingleArtifact.APK`.
Put the import at the top of `android/app/build.gradle.kts` and add
`androidComponents {}` next to `android {}`:

```kotlin title="<flutter-project>/android/app/build.gradle.kts"
import com.android.build.api.artifact.SingleArtifact

androidComponents {
    onVariants(selector().all()) { variant ->
        val variantName = variant.name.replaceFirstChar { it.uppercase() }
        val copyApks = tasks.register<Copy>("copy${variantName}RenamedApks") {
            // Read the built APK directory from AGP's Variant API.
            from(variant.artifacts.get(SingleArtifact.APK))
            include("*.apk")
            into(layout.buildDirectory.dir("renamed-apk/${variant.name}"))
            rename { it.replace("app-", "myapp-${flutter.versionName}-") }
        }
        // Run the copy task whenever this variant is assembled.
        tasks.matching { it.name == "assemble$variantName" }.configureEach {
            dependsOn(copyApks)
        }
    }
}
```

Flutter still writes the standard APKs (`app-release.apk`,
`app-arm64-v8a-release.apk`) to `build/app/outputs/flutter-apk/`,
so existing `flutter build apk` workflows keep working unchanged.

If a custom task transforms `SingleArtifact.APK` in place, preserve
`output-metadata.json` and emit one APK per variant output with its ABI
filter.
Otherwise Gradle fails with an error mentioning `SingleArtifact.APK`.

### Configure Flutter Gradle tasks in build scripts

Flutter registers `copyFlutterAssets<Variant>` lazily inside
`androidComponents.onVariants`, which runs after your top-level build script is
evaluated, and only for the requested `assemble<Variant>` variant.
Because of that, calling `tasks.named` throws `UnknownTaskException`
(even inside `onVariants`).
Those tasks also use `CopyFlutterAssetsTask` rather than
`org.gradle.api.tasks.Copy`, so casting them to `Copy` throws
`ClassCastException`.

Match Flutter's tasks lazily with `tasks.matching` and drop any `Copy` cast:

```kotlin title="<flutter-project>/android/app/build.gradle.kts" diff
- tasks.named("copyFlutterAssetsDebug", Copy::class) {
+ // Match lazily without casting CopyFlutterAssetsTask to Copy.
+ tasks.matching { it.name == "copyFlutterAssetsDebug" }.configureEach {
      // Custom task configuration.
  }
```

#### Read merged assets from Variant API artifacts

Starting in Flutter 3.50.1, `CopyFlutterAssetsTask` transforms
`SingleArtifact.ASSETS` after AGP merges Android assets ([Issue 196444][]).
That means `merge<Variant>Assets/` under `build/app/intermediates/` no longer
contains `flutter_assets/`.
Instead, read `SingleArtifact.ASSETS` (or `SingleArtifact.ASSETS.INSTANCE` in
Groovy), or inspect the built APK or AAB directly.

Legacy scripts often point directly at the intermediate merge directory:

```kotlin title="<flutter-project>/android/app/build.gradle.kts"
tasks.register("inspectDebugAssets") {
    inputs.dir(layout.buildDirectory.dir("intermediates/assets/debug/mergeDebugAssets"))
}
```

Replace that with a task registered inside `onVariants` that reads
`SingleArtifact.ASSETS`:

```kotlin title="<flutter-project>/android/app/build.gradle.kts"
import com.android.build.api.artifact.SingleArtifact

androidComponents {
    onVariants(selector().withName("debug")) { variant ->
        tasks.register("inspectDebugAssets") {
            // Includes both merged Android assets and flutter_assets/.
            inputs.dir(variant.artifacts.get(SingleArtifact.ASSETS))
        }
    }
}
```

### Update add-to-app projects and AAR builds

#### Remove the hostAppProjectName property

Because `:flutter` now attaches assets and JNI libraries in `onVariants`,
host apps of any name work without cross-project configuration.
Leaving `flutter.hostAppProjectName` in place doesn't break the build,
though it logs a warning.
Remove it from your host app's `gradle.properties`
(and from the module's `.android/gradle.properties` if present):

```properties title="<host-app>/gradle.properties" diff
  org.gradle.jvmargs=-Xmx4G
- flutter.hostAppProjectName=my_host_app
```

#### Set matchingFallbacks on custom host build types

If your host app defines custom build types (such as `staging`),
set `matchingFallbacks` so AGP and Flutter resolve to the same mode,
with `debug`, `profile`, or `release` listed first:

```kotlin title="<host-app>/app/build.gradle.kts" diff
  android {
      buildTypes {
          create("staging") {
              initWith(getByName("debug"))
+             // Put the target build mode ("debug", "profile", or "release") first.
+             matchingFallbacks += listOf("debug", "release")
          }
      }
  }
```

#### Match product flavors in AAR builds

When you run `flutter build aar --flavor <name>`, define that flavor in the
Flutter module and in every Android plugin it depends on.
Missing plugin variants fail the build, though custom
`android.publishing.singleVariant` calls still work as before.

### Opt in to the new AGP DSL early

Before turning on `android.newDsl=true`, make sure two things are true:

1. Your app and its plugins use `androidComponents.onVariants` instead of
   legacy variant APIs.
2. Your app and every Android plugin have migrated off `kotlin-android` to
   [built-in Kotlin][Migrating Flutter Android projects to built-in Kotlin]
   (`android.builtInKotlin=true`).
   Because `kotlin-android` rejects `android.newDsl=true`, keep both
   `android.newDsl` and `android.builtInKotlin` set to `false` if any plugin
   still applies `kotlin-android`.

Once both are true, enable the new DSL in `android/gradle.properties`
(Flutter's migrator preserves an existing `android.newDsl` setting):

```properties title="<flutter-project>/android/gradle.properties"
# Opt in to the new AGP DSL after migrating off legacy variant APIs and KGP.
android.newDsl=true
android.builtInKotlin=true
```

## Migrate Android plugins

If you maintain a Flutter Android plugin, update its Gradle build script for
AGP's public Variant API:

- Replace `android.libraryVariants` and `android.applicationVariants` with
  `androidComponents.onVariants`.
- Avoid looking up Flutter's tasks at top level or casting
  `copyFlutterAssets<Variant>` to `Copy`
  (refer to [Configure Flutter Gradle tasks in build scripts][flutter-tasks]).
- Test your example app on AGP 9.1.1 or later with `android.newDsl=true` and
  `android.builtInKotlin=true` in `gradle.properties`.

Legacy plugin build scripts typically iterate over `libraryVariants`:

```groovy title="<flutter-plugin>/android/build.gradle"
android.libraryVariants.all { variant ->
    // Custom per-variant plugin configuration.
}
```

Replace that callback with `androidComponents.onVariants` to configure library
variants through AGP's public API:

```kotlin title="<flutter-plugin>/android/build.gradle.kts"
androidComponents {
    // Configure library variants through AGP's public Variant API.
    onVariants(selector().all()) { variant ->
        // Custom per-variant plugin configuration.
    }
}
```

## Timeline

In stable release: 3.50

## References

- [Extend the Android Gradle Plugin][Variant API]: Android documentation for
  configuring builds and artifacts with `androidComponents.onVariants`.
- [Migrating Flutter Android projects to built-in Kotlin][]: Guide to migrating
  off the Kotlin Gradle Plugin before enabling `android.newDsl=true`.
- [Issue 180137][]: Tracking issue for enabling `android.newDsl=true` by
  default in Flutter templates.
- [Issue 190845][]: Tracking issue for migrating Android plugins off the legacy
  variant API.

[add-to-app]: #update-add-to-app-projects-and-aar-builds
[AGP migration timeline]: {{site.android-dev}}/build/releases/gradle-plugin-roadmap#agp-10
[apk-outputs]: #rename-copy-or-transform-apk-outputs
[flutter-tasks]: #configure-flutter-gradle-tasks-in-build-scripts
[Issue 180137]: {{site.repo.flutter}}/issues/180137
[Issue 190845]: {{site.repo.flutter}}/issues/190845
[Issue 196412]: {{site.repo.flutter}}/issues/196412
[Issue 196444]: {{site.repo.flutter}}/issues/196444
[Issue 196559]: {{site.repo.flutter}}/issues/196559
[Issue 196696]: {{site.repo.flutter}}/issues/196696
[Migrating Flutter Android projects to built-in Kotlin]: /release/breaking-changes/migrate-to-built-in-kotlin
[min-versions]: /release/breaking-changes/android-build-tool-minimum-versions
[new AGP DSL]: {{site.android-dev}}/build/releases/agp-9-0-0-release-notes#android-gradle-plugin-new-dsl
[opt-in]: #opt-in-to-the-new-agp-dsl-early
[plugins]: #migrate-android-plugins
[Variant API]: {{site.android-dev}}/build/extend-agp
[vc-custom]: #customize-version-codes-in-gradle-build-scripts
[vc-single]: #keep-a-single-version-code-across-split-apks
[vc-split]: #fix-split-per-abi-version-code-errors
