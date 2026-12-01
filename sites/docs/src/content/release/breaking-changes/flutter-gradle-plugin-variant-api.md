---
title: Flutter Gradle Plugin uses the Android Gradle Plugin Variant API
description: >-
  The Flutter Gradle Plugin configures Android builds with public
  Android Gradle Plugin APIs.
  Learn whether your Flutter 3.50 Android build needs updates.
---

{% render "docs/breaking-changes.md" %}

## Summary

In Flutter 3.50, the Flutter Gradle Plugin configures Android builds with the
Android Gradle Plugin (AGP) [Variant API][] instead of
`android.applicationVariants`.
This change lets Flutter apps build with the [new AGP DSL][] when
`android.newDsl=true` is enabled.
Most apps need no changes.
Builds that customize `versionCode` for `--split-per-abi`, rename APK outputs,
or hook into Flutter's Gradle tasks might need updates.

First ensure your project uses [supported Flutter 3.50 versions][min-versions]:
Gradle 9.3.1, AGP 9.1.1, and Kotlin Gradle plugin 2.4.10 if applied.
Your Gradle scripts then need no changes in Flutter 3.50.1 or later when three
conditions hold:

- Your project runs standard `flutter run`, APK, app bundle, AAR, or add-to-app
  builds, which produce the same outputs at the same file paths.
- Your project sets `versionCode` in Gradle or as a positive decimal integer
  `android:versionCode` in the main manifest.
  When Gradle sets `versionCode = flutter.versionCode` in `defaultConfig` (the
  Flutter template default) or per flavor, you can omit `android:versionCode`
  from your manifest files.
  If you rely on a manifest instead, only the main manifest
  (`src/main/AndroidManifest.xml` by default) counts; build-type, flavor,
  variant, and generated manifests don't.
- Your build scripts don't compute custom version codes in variant callbacks,
  hook into Flutter's Gradle tasks or `merge<Variant>Assets/` directories, or
  use custom add-to-app settings.

Flutter 3.50 keeps `android.newDsl=false` by default, so most legacy
`applicationVariants` scripts continue to run.
The main exceptions are `--split-per-abi` scripts that read version codes from
AGP variants and scripts that configure Flutter's Gradle tasks directly.

:::important Use Flutter 3.50.1 or later
Upgrade directly to Flutter 3.50.1 or later when adopting Flutter 3.50.
Flutter 3.50.1 fixes three Android regressions from 3.50.0:

| 3.50.0 regression | Symptom | Issue |
| :--- | :--- | :--- |
| Plugin build-type failure | Setting `applicationIdSuffix`, `isShrinkResources`, `buildConfigField`, or `resValue` on `profile` or custom build types failed plugins with `Library projects cannot set applicationIdSuffix` or `Resource shrinker cannot be used for libraries`. | [Issue 196412][], [Issue 196696][] |
| Skipped manifest ABI offsets | `flutter build apk --split-per-abi` skipped per-ABI `versionCode` offsets when `android:versionCode` was set only in `src/main/AndroidManifest.xml`. | [Issue 196559][] |
| Omitted hidden assets | Android builds omitted assets with dot-prefixed filenames (such as `.env`) or underscore-prefixed directory names. | [Issue 196444][] |

Flutter 3.50.1 and later also fail `--split-per-abi` builds when Gradle omits a
version code and the main manifest lacks a positive 32-bit decimal
`android:versionCode`.
Builds also fail if the per-ABI offset overflows a 32-bit integer.
Set `versionCode = flutter.versionCode` in `defaultConfig`, and refer to
[Fix split-per-ABI version code errors][vc-split].
:::

### Check whether your app needs updates

Jump straight to any matching section below, or skip the migration guide if
none apply to your build.

#### Split-per-ABI version codes

- Your Gradle script computes custom version codes in variant callbacks or
  fails with `resolveManifestVersionCode` or `CircularEvaluationException`:
  refer to [Customize version codes in Gradle build scripts][vc-custom].
- Your `--split-per-abi` build fails with a missing `versionCode` error or a
  circular dependency on `resolveManifestVersionCode<Variant>`: refer to
  [Fix split-per-ABI version code errors][vc-split].

#### Uncommon build patterns

Skip these unless your Gradle scripts or error logs match:

- Your build sets `outputFileName`, copies APKs, or fails with an error naming
  `SingleArtifact.APK`: refer to
  [Rename, copy, or transform APK outputs][apk-outputs].
- Your build throws `UnknownTaskException` or `ClassCastException` on
  `copyFlutterAssets<Variant>`, or reads intermediate merge-assets directories:
  refer to [Configure Flutter Gradle tasks in build scripts][flutter-tasks].
- Your add-to-app or AAR project logs a `flutter.hostAppProjectName` warning,
  defines custom host build types, or runs `flutter build aar --flavor`: refer
  to [Update add-to-app projects and AAR builds][add-to-app].
- You want to enable `android.newDsl=true` to test without legacy AGP APIs:
  refer to [Opt in to the new AGP DSL early][opt-in].

### For plugin authors

Android plugin authors whose Gradle scripts call legacy variant APIs or hook
into Flutter's tasks should migrate to AGP's Variant API and test with the new
DSL enabled.
Skip the app-specific sections below and jump straight to
[Migrate Android plugins][plugins].

## Background

AGP 9 enables the new DSL by default and deprecates the legacy variant APIs.
Those legacy APIs aren't available when `android.newDsl=true` is enabled.
The [AGP 10 roadmap][AGP migration timeline] plans to remove both the legacy
APIs and the `android.newDsl=false` opt-out.
To build with the new DSL and AGP 10, the Flutter Gradle Plugin now configures
Android builds through `androidComponents.onVariants`.
Flutter 3.50 keeps `android.newDsl=false` by default, so most build scripts can
keep using legacy APIs until you opt in.

## Migration guide

The examples below use the Kotlin DSL (`build.gradle.kts`), which Flutter's
project templates generate.
The same AGP [Variant API][] works in Groovy `build.gradle` files.
In Groovy, append `.INSTANCE` to Kotlin `object` references such as
`SingleArtifact.APK.INSTANCE`.

### Customize version codes in Gradle build scripts

**Applies only if** your Gradle build script computes custom `versionCode`
values for `--split-per-abi` APKs.
If Flutter's default split numbering fits your app, skip this section.

In Flutter 3.47 and earlier, Flutter applied per-ABI offsets by setting
`output.versionCodeOverride` inside `applicationVariants`.
That left `variant.versionCode` unchanged, so custom app callbacks reading
`variant.versionCode` still received the un-offset base number.
In Flutter 3.50, Flutter writes each ABI's offset directly to
`output.versionCode` inside `androidComponents.onVariants` before your app's
callbacks run.
Because Flutter runs first when applied in `plugins {}`, reading
`output.versionCode` or legacy `variant.versionCode` now returns Flutter's
already-offset number.
Flutter computes each ABI's code as `abiOffset * 1000 + versionCode`.
The ABI multipliers are 1 for `armeabi-v7a`, 2 for `arm64-v8a`, and 4 for
`x86_64`.

If your script adds to or multiplies that already-offset value, your release
APKs ship with inflated version codes.
Google Play accepts higher numbers as valid upgrades, so a broken formula can
ship unnoticed.
Reverting to your intended numbering later lowers `versionCode`, which Google
Play rejects.

To check whether your app is affected, build `--split-per-abi` release APKs
with the same `--build-number` on Flutter 3.47 and Flutter 3.50, then compare
them with `apkanalyzer`:

```bash
apkanalyzer manifest version-code build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

Update your build script if Flutter 3.50 reports a higher version code than
Flutter 3.47.
You also need this fix if Gradle fails during configuration with
`resolveManifestVersionCode` or `CircularEvaluationException`.

Compute custom version codes from a base input you control, such as
`flutter.versionCode`, a product flavor's version code, or your own Gradle
`Provider`.
Don't read or map `output.versionCode` or legacy `variant.versionCode`.

Here is a typical legacy `applicationVariants` version-code block:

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

Replace it with an `androidComponents.onVariants` block that computes from
`flutter.versionCode`.
Place the import at the top of `build.gradle.kts` and add `androidComponents {}`
next to `android {}`:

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

Re-run `apkanalyzer manifest version-code` on your built release APKs to
confirm the numbers match your expected sequence before publishing.

<details>
<summary><strong>Technical details: configuration errors and double-offset math</strong></summary>

Reading or mapping variant version codes can also fail at Gradle configuration
time:

- On manifest-only split-per-ABI builds, reading `output.versionCode` or legacy
  `variant.versionCode` fails during configuration.
  Calls such as `output.versionCode.get()` and `output.versionCode.orNull` fail
  with a "Querying the mapped value" error on
  `resolveManifestVersionCode<Variant>`.
- Mapping `output.versionCode` back onto itself with
  `output.versionCode.set(output.versionCode.map { it + 1 })` fails with
  Gradle's `CircularEvaluationException`.
- Disabling `android.compatibility.enableLegacyApi` blocks configuration-time
  reads of `output.versionCode` even when `defaultConfig` sets a version code.

When an unmigrated build succeeds, legacy `variant.versionCode` reuses a single
value AGP picks from one ABI output.
For `--build-number 42`, AGP reads 1042 from `armeabi-v7a`, so every ABI row
starts from 1042.
In `onVariants`, `output.versionCode` returns each ABI output's own offset
value (1042, 2042, or 4042).
Compare the resulting `versionCode` values for `--build-number 42`:

| ABI (`abiOffset`) | `flutter.versionCode`: `abiOffset * 1000 + 42 * 10000` | Unmigrated `variant.versionCode`: `abiOffset * 1000 + 1042 * 10000` | `onVariants` scaling `output.versionCode`: `(abiOffset * 1000 + 42) * 10000` |
| :--- | :--- | :--- | :--- |
| `armeabi-v7a` (1) | 421000 | 10421000 | 10420000 |
| `arm64-v8a` (2) | 422000 | 10422000 | 20420000 |
| `x86_64` (4) | 424000 | 10424000 | 40420000 |

</details>

### Fix split-per-ABI version code errors

**Applies only if** running `flutter build apk --split-per-abi` fails with a
`versionCode` error.
If your `android {}` block already sets `versionCode` (the Flutter template
default), or you only build app bundles and universal APKs, skip this section.

In Flutter 3.50.1 and later, `--split-per-abi` requires a positive decimal base
`versionCode` so Flutter can assign distinct per-ABI version codes.
When `android {}` omits `versionCode` and your main manifest lacks a valid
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

To fix the build, set `versionCode = flutter.versionCode` in `defaultConfig`
(or per product flavor) and remove `android:versionCode` from your manifest
files:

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

With `versionCode` declared in Gradle, Flutter reads it directly from
`android {}` and applies `--build-number` automatically.
If you manage a static version code in the main manifest instead, set a plain
positive decimal `android:versionCode` in `src/main/AndroidManifest.xml`.
Note that `--build-number` updates `flutter.versionCode` only.

To verify your fix, run a split-per-ABI build and inspect an output APK with
`apkanalyzer`:

```bash
flutter build apk --split-per-abi --build-number 42
apkanalyzer manifest version-code build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

Confirm that the build succeeds and each ABI APK reports a distinct positive
version code.
For build number 42, expect 1042 for `armeabi-v7a`, 2042 for `arm64-v8a`, and
4042 for `x86_64`.
To share one positive `versionCode` across split APKs outside Google Play,
refer to [Keep a single version code across split APKs][vc-single].

<details>
<summary><strong>Technical details: error causes, older Flutter behavior, overflow limits, and circular dependencies</strong></summary>

- **Manifest values that trigger the error:** When Gradle omits a version code,
  Flutter matches AGP and reads `android:versionCode` only from the main
  manifest (`src/main/AndroidManifest.xml` by default).
  Manifests in build-type, flavor, or variant source sets and generated
  manifests aren't used.
  The `resolveManifestVersionCode<Variant>` task fails if `android:versionCode`
  is missing, zero, or negative.
  It also rejects `${vc}` placeholders, `@integer/...` resources, and 0x hex
  literals.
  This check runs for `--split-per-abi` and `-Psplit-per-abi=true`, both by
  default and with `-P force-version-code-ignoring-abi=true`.
- **Integer overflow limit:** Without `-P force-version-code-ignoring-abi=true`,
  builds also fail if `abiOffset * 1000 + versionCode` exceeds 2,147,483,647.
  The highest base `versionCode` supported across all three ABIs is
  2,147,479,647.
- **How Flutter 3.50.0 and 3.47 behaved:** In Flutter 3.50.0 ([Issue 196559][]),
  omitting `versionCode` in `android {}` skipped per-ABI offsets.
  When the manifest also omitted it, the APK shipped with an empty version
  code, failing upgrades with `INSTALL_FAILED_VERSION_DOWNGRADE`.
  In Flutter 3.47 and earlier, `versionCodeOverride` added offsets to legacy
  `variant.versionCode`.
  Missing manifest values defaulted to -1, producing 999, 1999, and 3999.
  Values at or below 0 were offset directly, so 0 produced 1000, 2000, and
  4000, while non-decimal values failed with `NumberFormatException`.
- **Circular dependency with generated manifests:** If a task registered via
  `variant.sources.manifests.addGeneratedManifestFile` also reads
  `output.versionCode` as an input, manifest-only split-per-ABI builds fail.
  Gradle reports a `Circular dependency` error naming
  `resolveManifestVersionCode<Variant>`, with or without
  `-P force-version-code-ignoring-abi=true`.
  Setting `versionCode = flutter.versionCode` in `defaultConfig` resolves the
  cycle because Flutter uses the DSL value instead of registering that task.

</details>

#### Keep a single version code across split APKs

:::caution Google Play and missing version codes
Use `force-version-code-ignoring-abi=true` only outside Google Play, which
rejects multiple split APKs in a release that share a `versionCode`.
Passing this property doesn't bypass the manifest `android:versionCode` check
in [Fix split-per-ABI version code errors][vc-split].
:::

To skip per-ABI `versionCode` offsets across split APKs, set the
`force-version-code-ignoring-abi=true` Gradle project property:

- **Command line:** Pass `-P force-version-code-ignoring-abi=true` when
  building:

  ```bash
  flutter build apk --split-per-abi -P force-version-code-ignoring-abi=true
  ```

- **Project configuration:** Add the property to `android/gradle.properties`:

  ```properties title="<flutter-project>/android/gradle.properties"
  # Keep a single versionCode across --split-per-abi outputs.
  force-version-code-ignoring-abi=true
  ```

## Uncommon app build customizations

Skip this section unless your app's Gradle scripts rename APKs, configure
Flutter's Gradle tasks, customize add-to-app or AAR builds, or opt in to the
new AGP DSL early.

### Rename, copy, or transform APK outputs

**Applies only if** your Gradle script sets `outputFileName`, copies built
APKs, or transforms `SingleArtifact.APK`.

AGP's public Variant API doesn't expose `outputFileName` on variant outputs.
To produce renamed copies of your APKs, register a `Copy` task that reads
`SingleArtifact.APK` (or `SingleArtifact.APK.INSTANCE` in Groovy).
If your script also reads `variant.versionCode` or `output.versionCode`, refer
to [Customize version codes in Gradle build scripts][vc-custom].

Here is a typical legacy `outputFileName` block in `applicationVariants`:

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
Place the import at the top of `android/app/build.gradle.kts` and add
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

Flutter still writes standard APKs to `build/app/outputs/flutter-apk/` with
unchanged filenames such as `app-release.apk` or `app-arm64-v8a-release.apk`.
Existing `flutter build apk` workflows and scripts reading that directory keep
working.

If a plugin or custom task transforms `SingleArtifact.APK` in place, preserve
`output-metadata.json` and emit one APK per variant output with the matching
ABI filter.
Otherwise, Gradle fails the build with an error naming `SingleArtifact.APK`.

### Configure Flutter Gradle tasks in build scripts

**Applies only if** your Gradle script configures Flutter's Gradle tasks (such
as `copyFlutterAssets<Variant>`) or reads intermediate `merge<Variant>Assets/`
directories.

The Flutter Gradle Plugin registers tasks such as `copyFlutterAssets<Variant>`
lazily inside `androidComponents.onVariants`, after Gradle evaluates the top
level of your build script.
Those tasks use `CopyFlutterAssetsTask` instead of `org.gradle.api.tasks.Copy`.
When an app runs a single `assemble<Variant>` task, Flutter registers tasks
only for that variant.
Calling `tasks.named` therefore throws `UnknownTaskException`, even inside
`onVariants`.

Configure Flutter's tasks lazily by name with `tasks.matching` and remove any
cast to `Copy`:

```kotlin title="<flutter-project>/android/app/build.gradle.kts" diff
- tasks.named("copyFlutterAssetsDebug", Copy::class) {
+ // Match lazily without casting CopyFlutterAssetsTask to Copy.
+ tasks.matching { it.name == "copyFlutterAssetsDebug" }.configureEach {
      // Custom task configuration.
  }
```

#### Read merged assets from Variant API artifacts

In Flutter 3.50.1 and later, `CopyFlutterAssetsTask` transforms
`SingleArtifact.ASSETS` after AGP merges Android assets ([Issue 196444][]).
The `merge<Variant>Assets/` directory under `build/app/intermediates/` no
longer contains `flutter_assets/`.
Wire custom tasks to `SingleArtifact.ASSETS` (or
`SingleArtifact.ASSETS.INSTANCE` in Groovy), or read packaged assets from the
built APK or AAB.

Legacy scripts often read the intermediate merge directory directly:

```kotlin title="<flutter-project>/android/app/build.gradle.kts"
tasks.register("inspectDebugAssets") {
    inputs.dir(layout.buildDirectory.dir("intermediates/assets/debug/mergeDebugAssets"))
}
```

Replace that task with a Variant API task that reads `SingleArtifact.ASSETS`:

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

**Applies only if** you embed a Flutter module in an Android host app or run
`flutter build aar`.

#### Remove the hostAppProjectName property

Because the `:flutter` module attaches assets and JNI libraries to its own
variants in `onVariants`, host apps of any name consume `:flutter` without
cross-project configuration.
Leaving `flutter.hostAppProjectName` set logs a warning without failing the
build.
Delete `flutter.hostAppProjectName` from your host app's `gradle.properties`
file and from the Flutter module's `.android/gradle.properties` file if
present:

```properties title="<host-app>/gradle.properties" diff
  org.gradle.jvmargs=-Xmx4G
- flutter.hostAppProjectName=my_host_app
```

#### Set matchingFallbacks on custom host build types

If your host app defines a custom build type such as `staging`, list the target
Flutter build mode first in `matchingFallbacks`.
Put `debug`, `profile`, or `release` first so AGP and Flutter select the same
module build mode:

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

When you run `flutter build aar --flavor <name>`, define that product flavor in
the Flutter module and in every Android plugin the module uses.
Missing plugin variants fail the build, while custom
`android.publishing.singleVariant` calls keep working.

### Opt in to the new AGP DSL early

**Applies only if** you want to test your app with AGP 9's new DSL
(`android.newDsl=true`) ahead of AGP 10.

AGP 9 deprecates its legacy variant APIs and enables the [new AGP DSL][] by
default, and the [AGP migration timeline][] targets AGP 10 to remove them along
with `android.newDsl=false`.
Flutter 3.50 sets `android.newDsl=false` by default.
For `--split-per-abi` scripts affected under that default, refer to
[Customize version codes in Gradle build scripts][vc-custom].

Before enabling `android.newDsl=true`, verify two prerequisites:

- Your app and plugins use `androidComponents.onVariants` instead of legacy
  variant APIs.
- Your app and every Android plugin in your build have migrated off the
  `kotlin-android` plugin to
  [built-in Kotlin][Migrating Flutter Android projects to built-in Kotlin].
  The `kotlin-android` plugin rejects `android.newDsl=true`, so keep both
  properties set to `false` if any plugin still applies it.

Once your project meets both prerequisites, test against the new AGP DSL in
`android/gradle.properties` (Flutter's migrator preserves an existing
`android.newDsl` setting):

```properties title="<flutter-project>/android/gradle.properties"
# Opt in to the new AGP DSL after migrating off legacy variant APIs and KGP.
android.newDsl=true
android.builtInKotlin=true
```

## Migrate Android plugins

**Applies only if** you maintain a Flutter Android plugin.

Update your plugin's Gradle build script to use AGP's public Variant API:

- Replace `android.libraryVariants` and `android.applicationVariants` in your
  plugin's Gradle build script with `androidComponents.onVariants`.
- Don't look up Flutter's tasks at the top level of a build script or cast
  `copyFlutterAssets<Variant>` to `Copy`.
  For lazy task patterns, refer to
  [Configure Flutter Gradle tasks in build scripts][flutter-tasks].
- Test your plugin's example app on AGP 9.1.1 or later with both
  `android.newDsl=true` and `android.builtInKotlin=true` in
  `gradle.properties`.

Legacy plugin build scripts often iterate over `libraryVariants`:

```groovy title="<flutter-plugin>/android/build.gradle"
android.libraryVariants.all { variant ->
    // Custom per-variant plugin configuration.
}
```

Replace that callback with an `androidComponents.onVariants` block to configure
library variants through AGP's public API:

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

- [Extend the Android Gradle Plugin][Variant API]: Official Android
  documentation for configuring builds and artifacts with
  `androidComponents.onVariants`.
- [Migrating Flutter Android projects to built-in Kotlin][]: Companion guide to
  migrating off the Kotlin Gradle Plugin before enabling
  `android.newDsl=true`.
- [Issue 180137][]: Tracking issue for enabling `android.newDsl=true` by
  default and removing `android.newDsl=false` from Flutter's project
  templates.
- [Issue 190845][]: Tracking issue for migrating Android plugins off the
  legacy variant API.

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
