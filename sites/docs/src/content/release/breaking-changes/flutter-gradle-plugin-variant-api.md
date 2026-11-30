---
title: Flutter Gradle Plugin uses the Android Gradle Plugin Variant API
description: >-
  The Flutter Gradle Plugin configures Android builds with public
  Android Gradle Plugin APIs.
  Learn whether your Flutter 3.50 Android build needs updates.
---

{% render "docs/breaking-changes.md" %}

## Summary

In Flutter 3.50, the Flutter Gradle Plugin configures Android builds with
the Android Gradle Plugin (AGP) [Variant API][] instead of
`android.applicationVariants`, so Flutter apps have the ability to build with
the [new AGP DSL][] (`android.newDsl=true`).
Most apps need no changes.
Builds that customize `versionCode` for `--split-per-abi`, rename APK outputs,
or hook into Flutter's Gradle tasks might need updates.

Assuming you use [supported Flutter 3.50 versions][min-versions] (Gradle 9.3.1,
AGP 9.1.1, and Kotlin Gradle plugin 2.4.10 if applied), your Gradle scripts need
no changes in Flutter 3.50.1 or later when your project meets three conditions:

- Uses standard `flutter run`, `flutter build apk`,
  `flutter build appbundle`, `flutter build aar`, or add-to-app builds.
  These builds produce the same outputs at the same file paths.
- Sets `versionCode` in one of these ways:
  - In `android {}`, such as `versionCode = flutter.versionCode` in
    `defaultConfig` (the Flutter template default) or a `versionCode` on
    each product flavor.
    When `android {}` sets `versionCode`,
    you don't need `android:versionCode` in any `AndroidManifest.xml`.
  - In the main manifest (`src/main/AndroidManifest.xml` by default),
    as a positive decimal integer `android:versionCode`.
    Manifests in other source sets (build type, flavor, or variant) and
    generated manifests don't count.
- Doesn't read or customize `versionCode` in `onVariants` or
  `applicationVariants`, hook into Flutter's Gradle tasks or
  `merge<Variant>Assets/` paths, or use custom add-to-app settings (uncommon).

Flutter 3.50 keeps the AGP property `android.newDsl=false` by default,
so `android.applicationVariants` scripts still run,
except `--split-per-abi` scripts that read `variant.versionCode` or
`output.versionCode`, and scripts that hook into Flutter's Gradle tasks.
Refer to [Customize version codes in Gradle build scripts][vc-custom],
[Configure Flutter Gradle tasks in build scripts][flutter-tasks],
or [Opt in to the new AGP DSL early][opt-in].

:::important Use Flutter 3.50.1 or later
Upgrade directly to Flutter 3.50.1 or later when adopting Flutter 3.50.
Flutter 3.50.1 fixes three Android regressions from 3.50.0:

| 3.50.0 regression | Symptom | Issue |
| :--- | :--- | :--- |
| Plugin build-type failure | Setting `applicationIdSuffix`, `isShrinkResources`, `buildConfigField`, or `resValue` on `profile` or custom build types failed plugins with `Library projects cannot set applicationIdSuffix` or `Resource shrinker cannot be used for libraries`. | [Issue 196412][], [Issue 196696][] |
| Skipped manifest ABI offsets | `flutter build apk --split-per-abi` skipped per-ABI `versionCode` offsets when `android:versionCode` was set only in `src/main/AndroidManifest.xml`. | [Issue 196559][] |
| Omitted hidden assets | Android builds omitted assets with dot-prefixed filenames (such as `.env`) or underscore-prefixed directory names. | [Issue 196444][] |

Flutter 3.50.1 and later also fail `--split-per-abi` builds when `android {}`
omits `versionCode` and `src/main/AndroidManifest.xml` lacks a positive decimal
`android:versionCode` that fits in `Int`, or when the offset `versionCode`
overflows `Int`.
Set `versionCode = flutter.versionCode` in `defaultConfig`,
and refer to [Fix split-per-ABI version code errors][vc-split].
:::

Match your role, build pattern, or Gradle error to its migration section:

| Role | Symptom, build pattern, or error | Migration section |
| :--- | :--- | :--- |
| App developer | Computes custom `versionCode` values in `onVariants`, `applicationVariants`, or `versionCodeOverride` | [Customize version codes in Gradle build scripts][vc-custom] |
| App developer | Hits `Querying the mapped value ... resolveManifestVersionCode<Variant>` or `CircularEvaluationException` on `versionCode` | [Customize version codes in Gradle build scripts][vc-custom] |
| App developer | Fails `--split-per-abi` with `Flutter cannot give ... variant '<name>' a versionCode` or `Circular dependency ... resolveManifestVersionCode<Variant>` (with or without `-P force-version-code-ignoring-abi=true`) | [Fix split-per-ABI version code errors][vc-split] |
| App developer | Sets `outputFileName`, copies APKs, or fails naming `SingleArtifact.APK` | [Rename, copy, or transform APK outputs][apk-outputs] |
| App developer | Hits `UnknownTaskException` or `ClassCastException` on `copyFlutterAssets<Variant>`, or reads `merge<Variant>Assets/` | [Configure Flutter Gradle tasks in build scripts][flutter-tasks] |
| App developer | Enables `android.newDsl=true` to test without legacy AGP APIs | [Opt in to the new AGP DSL early][opt-in] |
| Add-to-app or AAR | Logs a `flutter.hostAppProjectName` warning, uses custom host build types, or runs `flutter build aar --flavor` | [Update add-to-app projects and AAR builds][add-to-app] |
| Plugin author | Calls `android.libraryVariants`, `android.applicationVariants`, or Flutter's tasks in a plugin | [Migrate Android plugins][plugins] |

## Background

AGP 9 enables the new DSL by default and deprecates the legacy variant APIs
(`android.applicationVariants`, `android.libraryVariants`,
and `versionCodeOverride`).
Those APIs aren't available when `android.newDsl=true`.
The [AGP 10 roadmap][AGP migration timeline] plans to remove the legacy APIs
and the `android.newDsl=false` opt-out.
To build with the new DSL, and on AGP 10, the Flutter Gradle Plugin
now uses `androidComponents.onVariants`.
Flutter 3.50 still sets `android.newDsl=false` by default,
so most of your own scripts can keep using the legacy API until you opt in.

## Migration guide

The following examples use the Kotlin DSL (`build.gradle.kts`),
which Flutter's project templates generate.
The same AGP [Variant API][] (`androidComponents`) works in Groovy
(`build.gradle`).
In Groovy, append `.INSTANCE` to Kotlin `object` references
such as `SingleArtifact.APK.INSTANCE`.

### Customize version codes in Gradle build scripts

With `flutter build apk --split-per-abi`, Flutter sets each ABI output's
`versionCode` to `abiOffset * 1000 + versionCode`
(`1` for `armeabi-v7a`, `2` for `arm64-v8a`, and `4` for `x86_64`).
If that default numbering fits your app,
you don't need a custom `versionCode` block.
When you apply the Flutter Gradle Plugin in `plugins {}`,
Flutter's `androidComponents.onVariants` callback runs before both your app's
`onVariants` block and legacy `android.applicationVariants` callbacks.
By the time your build script runs, `output.versionCode` and legacy
`variant.versionCode` already include the per-ABI offset.

Compute custom `versionCode` values from a base input you control,
such as `flutter.versionCode`, a product flavor's `versionCode`,
or your own Gradle `Provider`.
Don't read or map `output.versionCode` or legacy `variant.versionCode`:

- On manifest-only `--split-per-abi` builds, calling `output.versionCode.get()`,
  `output.versionCode.orNull`, or legacy `variant.versionCode` or
  `output.versionCode` fails at configuration with
  `Querying the mapped value ... resolveManifestVersionCode<Variant>`.
- Calling `output.versionCode.set(output.versionCode.map { ... })` fails with
  Gradle's `CircularEvaluationException`.
- Disabling `android.compatibility.enableLegacyApi` also blocks
  configuration-time reads of `output.versionCode` when `defaultConfig` sets
  `versionCode`.

Code before migration:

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

Code after migration
(add the `import` at the top of `build.gradle.kts`,
and place `androidComponents {}` next to `android {}`):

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

Reading `variant.versionCode` in an unmigrated `applicationVariants` block
or reading `output.versionCode` in `onVariants` starts from Flutter's
already-offset value.
Legacy `variant.versionCode` returns a single value that AGP takes from one
ABI output (for example, `1042` from `armeabi-v7a` for `--build-number 42`),
so every ABI row reuses that same value.
In `onVariants`, `output.versionCode` returns each ABI output's own
already-offset value (`1042`, `2042`, or `4042`).
Compare the resulting `versionCode` values for `--build-number 42`:

| ABI (`abiOffset`) | `flutter.versionCode`: `abiOffset * 1000 + 42 * 10000` | Unmigrated `variant.versionCode`: `abiOffset * 1000 + 1042 * 10000` | `onVariants` scaling `output.versionCode`: `(abiOffset * 1000 + 42) * 10000` |
| :--- | :--- | :--- | :--- |
| `armeabi-v7a` (1) | 421000 | 10421000 | 10420000 |
| `arm64-v8a` (2) | 422000 | 10422000 | 20420000 |
| `x86_64` (4) | 424000 | 10424000 | 40420000 |

Google Play accepts the larger numbers as upgrades because they remain distinct
and increase monotonically.
However, reverting to values such as `422000` later lowers `versionCode`,
which Google Play rejects.
Verify the final `versionCode` in a built APK with `apkanalyzer` before
publishing:

```bash
apkanalyzer manifest version-code build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

### Fix split-per-ABI version code errors

You need no changes here if `android {}` sets `versionCode` in `defaultConfig`
(such as `versionCode = flutter.versionCode`) or on each product flavor,
or if the main manifest (`src/main/AndroidManifest.xml` by default)
sets a positive decimal integer `android:versionCode` ([Issue 196559][]).
When `android {}` sets `versionCode`,
Flutter uses that DSL value and doesn't read any `AndroidManifest.xml`.
Non-split APKs, `flutter build appbundle`, and `flutter run` don't run this
check.
If you set `android:versionCode` only in the main manifest,
`--build-number` has no effect because that flag updates `flutter.versionCode`
only.

When `android {}` omits `versionCode`, Flutter matches AGP and reads
`android:versionCode` only from the main manifest.
Manifests in other source sets (build type, flavor, or variant) and
generated manifests don't count.
In Flutter 3.50.1 and later, `--split-per-abi` (or `-Psplit-per-abi=true`)
fails in `resolveManifestVersionCode<Variant>` when `android {}` omits
`versionCode` and the main manifest lacks a positive decimal
`android:versionCode`.
This check runs both by default and with
`-P force-version-code-ignoring-abi=true`:

```plaintext noHighlight
Flutter cannot give the split APKs of variant 'release' a versionCode: its
android {} block sets no versionCode, and
<flutter-project>/android/app/src/main/AndroidManifest.xml does not set
android:versionCode. Android reads an APK without a versionCode as versionCode
0. Google Play rejects such APKs, and they cannot be installed over a build of
the app that has a versionCode. Set versionCode = flutter.versionCode in
defaultConfig (or on each product flavor).
```

When `android {}` omits `versionCode`, common causes of this error are
omitting `android:versionCode` in `src/main/AndroidManifest.xml`, setting a
manifest value `<= 0`, or using `${vc}` placeholders, `@integer/...`
resources, or `0x...` hex literals.
In Flutter 3.50.0, omitting `versionCode` in `android {}` left split APKs
without per-ABI offsets (or with an empty `versionCode` when the manifest
also omitted it, which fails updates over a versioned build with
`INSTALL_FAILED_VERSION_DOWNGRADE`).
In Flutter 3.47 and earlier, `versionCodeOverride` added the per-ABI offset to
the legacy `variant.versionCode`: omitting `android:versionCode` defaulted to
`-1` (producing `999`, `1999`, and `3999`), values `<= 0` were offset as-is
(for example, `0` produced `1000`, `2000`, and `4000`), and non-decimal
manifest values failed with a `NumberFormatException`.
Without `-P force-version-code-ignoring-abi=true`, builds also fail if
`abiOffset * 1000 + versionCode` exceeds 2,147,483,647
(the highest base `versionCode` across all three ABIs is 2,147,479,647).
To fix missing, non-positive, or non-decimal manifest values, set
`versionCode = flutter.versionCode` in `defaultConfig` (or per flavor) and
remove `android:versionCode` from `AndroidManifest.xml`.
To share an existing positive `versionCode` across split APKs outside Google
Play, refer to [Keep a single version code across split APKs][vc-single].

Code before migration:

```kotlin title="<flutter-project>/android/app/build.gradle.kts"
android {
    defaultConfig {
        // Omitted versionCode, or relied on a ${vc} manifest placeholder.
        versionName = flutter.versionName
    }
}
```

Code after migration:

```kotlin title="<flutter-project>/android/app/build.gradle.kts"
android {
    defaultConfig {
        // Set a base versionCode so Flutter offsets each ABI APK.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }
}
```

If a task registered with `variant.sources.manifests.addGeneratedManifestFile`
also reads `output.versionCode` as an input, manifest-only `--split-per-abi`
builds fail with
`Circular dependency between ... resolveManifestVersionCode<Variant>`.
This cycle occurs with or without `-P force-version-code-ignoring-abi=true`.
Set `versionCode = flutter.versionCode` in `defaultConfig` so Flutter uses the
DSL value without registering `resolveManifestVersionCode<Variant>`.

#### Keep a single version code across split APKs

:::caution Google Play and missing version codes
Use `force-version-code-ignoring-abi=true` only outside Google Play,
which rejects multiple split APKs in a release that share a `versionCode`.
Passing this property doesn't bypass the manifest `android:versionCode` check
in [Fix split-per-ABI version code errors][vc-split].
:::

To skip per-ABI `versionCode` offsets across split APKs,
set the `force-version-code-ignoring-abi=true` Gradle project property:

- **Command line:** Pass `-P force-version-code-ignoring-abi=true`:

  ```bash
  flutter build apk --split-per-abi -P force-version-code-ignoring-abi=true
  ```

- **Project configuration:** Add the property to `android/gradle.properties`:

  ```properties title="<flutter-project>/android/gradle.properties"
  # Keep a single versionCode across --split-per-abi outputs.
  force-version-code-ignoring-abi=true
  ```

### Rename, copy, or transform APK outputs

AGP's public Variant API doesn't expose `outputFileName` on variant outputs.
To produce renamed copies of your APKs,
register a `Copy` task that reads `SingleArtifact.APK`
(in Groovy `build.gradle`, use `SingleArtifact.APK.INSTANCE`).
If your script also reads `variant.versionCode` or `output.versionCode`,
refer to [Customize version codes in Gradle build scripts][vc-custom].

Code before migration:

```groovy title="<flutter-project>/android/app/build.gradle"
android {
    applicationVariants.all { variant ->
        variant.outputs.all { output ->
            outputFileName = outputFileName.replace("app-", "myapp-${variant.versionName}-")
        }
    }
}
```

Code after migration
(add the `import` at the top of `android/app/build.gradle.kts`,
and place `androidComponents {}` next to `android {}`):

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
unchanged filenames (such as `app-release.apk` or
`app-arm64-v8a-release.apk`),
so `flutter build apk` and scripts reading that directory keep working.

If a plugin or custom task transforms `SingleArtifact.APK` in place,
preserve `output-metadata.json` and emit one APK per variant output with the
matching ABI filter.
Otherwise, Gradle fails the build with an error naming `SingleArtifact.APK`.

### Configure Flutter Gradle tasks in build scripts

The Flutter Gradle Plugin registers tasks such as `copyFlutterAssets<Variant>`
lazily inside `androidComponents.onVariants`,
after Gradle evaluates the top level of your build script.
Those tasks use `CopyFlutterAssetsTask` instead of `org.gradle.api.tasks.Copy`.
When a single `assemble<Variant>` task runs in an app project,
Flutter registers tasks only for the requested variant,
so `tasks.named(...)` throws `UnknownTaskException` even inside `onVariants`.

Configure Flutter's tasks lazily by name with `tasks.matching`,
and remove any cast to `Copy`.

Code before migration:

```kotlin title="<flutter-project>/android/app/build.gradle.kts"
tasks.named("copyFlutterAssetsDebug", Copy::class) {
    // Custom task configuration.
}
```

Code after migration:

```kotlin title="<flutter-project>/android/app/build.gradle.kts"
// Match lazily without casting CopyFlutterAssetsTask to Copy.
tasks.matching { it.name == "copyFlutterAssetsDebug" }.configureEach {
    // Custom task configuration.
}
```

#### Read merged assets from Variant API artifacts

In Flutter 3.50.1 and later, `CopyFlutterAssetsTask` transforms
`SingleArtifact.ASSETS` after AGP merges Android assets ([Issue 196444][]).
The `merge<Variant>Assets/` directory under `build/app/intermediates/` no
longer contains `flutter_assets/`.
Wire custom tasks to `SingleArtifact.ASSETS`
(or `SingleArtifact.ASSETS.INSTANCE` in Groovy),
or read packaged assets from the built APK or AAB.

Code before migration:

```kotlin title="<flutter-project>/android/app/build.gradle.kts"
tasks.register("inspectDebugAssets") {
    inputs.dir(layout.buildDirectory.dir("intermediates/assets/debug/mergeDebugAssets"))
}
```

Code after migration:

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

If you embed a Flutter module in an Android host app or run
`flutter build aar`, check these three configurations.

#### Remove the hostAppProjectName property

Because the `:flutter` module attaches assets and JNI libraries to its own
variants in `onVariants`, host apps of any name consume `:flutter` without
cross-project configuration.
Leaving `flutter.hostAppProjectName` set logs a warning without failing the
build.
Delete `flutter.hostAppProjectName` from your host app's `gradle.properties`
file and from the Flutter module's `.android/gradle.properties` file if
present.

Code before migration:

```properties title="<host-app>/gradle.properties"
org.gradle.jvmargs=-Xmx4G
flutter.hostAppProjectName=my_host_app
```

Code after migration:

```properties title="<host-app>/gradle.properties"
org.gradle.jvmargs=-Xmx4G
# Remove flutter.hostAppProjectName; Flutter resolves module assets per variant.
```

#### Set matchingFallbacks on custom host build types

If your host app defines a custom build type such as `staging`,
list the target Flutter build mode first in `matchingFallbacks`.
Choose `debug`, `profile`, or `release` so AGP and Flutter select the same
module build mode.

Code before migration:

```kotlin title="<host-app>/app/build.gradle.kts"
android {
    buildTypes {
        create("staging") {
            initWith(getByName("debug"))
        }
    }
}
```

Code after migration:

```kotlin title="<host-app>/app/build.gradle.kts"
android {
    buildTypes {
        create("staging") {
            initWith(getByName("debug"))
            // Put the target build mode ("debug", "profile", or "release") first.
            matchingFallbacks += listOf("debug", "release")
        }
    }
}
```

#### Match product flavors in AAR builds

When you run `flutter build aar --flavor <name>`,
define that product flavor in the Flutter module and in every Android plugin
the module uses.
Missing plugin variants fail the build, while custom
`android.publishing.singleVariant(...)` calls keep working.

### Migrate Android plugins

If you maintain an Android plugin, update its Gradle build script for AGP's
public Variant API:

- Replace `android.libraryVariants` and `android.applicationVariants` in your
  plugin's `build.gradle(.kts)` file with `androidComponents.onVariants`.
- Don't look up Flutter's tasks at the top level of a build script or cast
  `copyFlutterAssets<Variant>` to `Copy`.
  For lazy task patterns,
  refer to [Configure Flutter Gradle tasks in build scripts][flutter-tasks].
- Test your plugin's example app on AGP 9.1.1 or later with both
  `android.newDsl=true` and `android.builtInKotlin=true` in
  `gradle.properties`.

Code before migration:

```groovy title="<flutter-plugin>/android/build.gradle"
android.libraryVariants.all { variant ->
    // Custom per-variant plugin configuration.
}
```

Code after migration:

```kotlin title="<flutter-plugin>/android/build.gradle.kts"
androidComponents {
    // Configure library variants through AGP's public Variant API.
    onVariants(selector().all()) { variant ->
        // Custom per-variant plugin configuration.
    }
}
```

### Opt in to the new AGP DSL early

AGP 9 deprecated its legacy variant APIs and enables the [new AGP DSL][] by
default, and the [AGP migration timeline][] targets AGP 10 to remove them
along with `android.newDsl=false`.
Flutter 3.50 sets `android.newDsl=false` by default.
For `--split-per-abi` scripts affected under that default,
refer to [Customize version codes in Gradle build scripts][vc-custom].

Before enabling `android.newDsl=true`, verify two prerequisites:

- Your app and plugins use `androidComponents.onVariants` instead of legacy
  variant APIs.
- Your app and every Android plugin in your build have migrated off the
  `kotlin-android` plugin to
  [built-in Kotlin][Migrating Flutter Android projects to built-in Kotlin].
  The `kotlin-android` plugin rejects `android.newDsl=true`;
  if any plugin still applies `kotlin-android`, keep both properties set to
  `false`.

Once your project meets both prerequisites, test against the new AGP DSL in
`android/gradle.properties`
(Flutter's migrator preserves an existing `android.newDsl` setting):

```properties title="<flutter-project>/android/gradle.properties"
# Opt in to the new AGP DSL after migrating off legacy variant APIs and KGP.
android.newDsl=true
android.builtInKotlin=true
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
