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
Apps can now build with the [new AGP DSL][] when `android.newDsl=true`, and
most projects need no changes.

First ensure your project uses [supported Flutter 3.50 versions][min-versions]:
Gradle 9.3.1, AGP 9.1.1, and Kotlin Gradle plugin 2.4.10 if applied.
Standard `flutter run`, APK, app bundle, AAR, and add-to-app builds keep the
same outputs and file paths.
Flutter 3.50 keeps `android.newDsl=false` by default, so most legacy
`applicationVariants` scripts keep running.
Exceptions are `--split-per-abi` version-code scripts and scripts configuring
Flutter's Gradle tasks.

:::important Use Flutter 3.50.1 or later
Upgrade directly to Flutter 3.50.1 or later, which fixes three Android
regressions from 3.50.0:

| 3.50.0 regression | Symptom | Issue |
| :--- | :--- | :--- |
| Plugin build-type failure | Setting `applicationIdSuffix`, `isShrinkResources`, `buildConfigField`, or `resValue` on `profile` or custom build types failed plugins with `Library projects cannot set applicationIdSuffix` or `Resource shrinker cannot be used for libraries`. | [Issue 196412][], [Issue 196696][] |
| Skipped manifest ABI offsets | `flutter build apk --split-per-abi` skipped per-ABI `versionCode` offsets when `android:versionCode` was set only in `src/main/AndroidManifest.xml`. | [Issue 196559][] |
| Omitted hidden assets | Android builds omitted dot-prefixed asset files (such as `.env`) and underscore-prefixed asset directories. | [Issue 196444][] |

Flutter 3.50.1 or later also fails `--split-per-abi` builds without a positive
32-bit decimal `versionCode` in Gradle or the main manifest, or on offset
overflow.
Refer to [Fix split-per-ABI version code errors][vc-split] for the fix.
:::

### Check whether your app needs updates

Jump to any section below that matches your project.
If none match, your app needs no migration changes for Flutter 3.50.

#### Split-per-ABI version codes

- Custom version codes in variant callbacks, or `resolveManifestVersionCode` /
  `CircularEvaluationException` errors:
  [Customize version codes in Gradle build scripts][vc-custom].
- Missing `versionCode` error or circular dependency on
  `resolveManifestVersionCode<Variant>` during `--split-per-abi` builds:
  [Fix split-per-ABI version code errors][vc-split].

#### Uncommon build patterns

Most apps don't use these patterns; skip the sections below unless your Gradle
scripts or error logs match:

- Setting `outputFileName`, copying APKs, or errors naming `SingleArtifact.APK`:
  [Rename, copy, or transform APK outputs][apk-outputs].
- `UnknownTaskException` or `ClassCastException` on
  `copyFlutterAssets<Variant>`, or reading intermediate merge-assets
  directories: [Configure Flutter Gradle tasks in build scripts][flutter-tasks].
- `flutter.hostAppProjectName` warning, custom host build types, or
  `flutter build aar --flavor`:
  [Update add-to-app projects and AAR builds][add-to-app].
- Testing `android.newDsl=true` early:
  [Opt in to the new AGP DSL early][opt-in].

### For plugin authors

Plugin authors calling legacy variant APIs or Flutter tasks can skip the app
sections and go straight to [Migrate Android plugins][plugins].

## Background

AGP 9 enables the new DSL by default and deprecates legacy variant APIs, which
aren't available under `android.newDsl=true`.
The [AGP 10 roadmap][AGP migration timeline] plans to remove those legacy APIs
and the `android.newDsl=false` opt-out.
To support the new DSL and AGP 10, the Flutter Gradle Plugin now configures
Android builds through `androidComponents.onVariants`.

## Migration guide

The examples below use Kotlin DSL (`build.gradle.kts`), though the same AGP
[Variant API][] works in Groovy `build.gradle` files.
In Groovy, append `.INSTANCE` to Kotlin object references such as
`SingleArtifact.APK.INSTANCE`.

### Customize version codes in Gradle build scripts

**Applies only if** your Gradle script computes custom `versionCode` values for
`--split-per-abi` APKs; skip this section if Flutter's default split numbering
fits your app.

In Flutter 3.47 and earlier, Flutter applied per-ABI offsets by setting
`output.versionCodeOverride` inside `applicationVariants`.
That left `variant.versionCode` unchanged, so custom app callbacks still
received the un-offset base number.
In Flutter 3.50, Flutter writes each ABI's offset directly to
`output.versionCode` inside `androidComponents.onVariants` before app callbacks
run.
Because Flutter runs first in `plugins {}`, reading `output.versionCode` or
legacy `variant.versionCode` returns Flutter's already-offset value.
Flutter computes each ABI's code as `abiOffset * 1000 + versionCode`.
The ABI multipliers are 1 for `armeabi-v7a`, 2 for `arm64-v8a`, and 4 for
`x86_64`.

Scripts that add to or multiply that offset ship inflated version codes.
Google Play accepts higher numbers as valid upgrades, so a broken formula can
ship unnoticed.
Reverting to your intended numbering later lowers `versionCode`, which Google
Play rejects.

To check your app, build `--split-per-abi` release APKs with the same
`--build-number` on Flutter 3.47 and 3.50, then compare them with
`apkanalyzer`:

```bash
apkanalyzer manifest version-code build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

Update your script if Flutter 3.50 reports a higher code than 3.47, or if
Gradle fails with `resolveManifestVersionCode` or
`CircularEvaluationException`.

Compute custom codes from a base you control: `flutter.versionCode`, a flavor's
version code, or your own Gradle `Provider`.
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

Re-run `apkanalyzer manifest version-code` before publishing to confirm your
expected sequence.

<details>
<summary><strong>Technical details: configuration errors and double-offset math</strong></summary>

Reading or mapping variant version codes can also fail at configuration time:

- On manifest-only split-per-ABI builds, `output.versionCode.get()` and
  `output.versionCode.orNull` fail with a "Querying the mapped value" error on
  `resolveManifestVersionCode<Variant>`.
- Mapping `output.versionCode` onto itself via
  `output.versionCode.set(output.versionCode.map { it + 1 })` throws
  `CircularEvaluationException`.
- Disabling `android.compatibility.enableLegacyApi` blocks configuration-time
  `output.versionCode` reads even when `defaultConfig` sets a version code.

When an unmigrated build succeeds for build number 42, legacy
`variant.versionCode` reuses a single value AGP picks from one ABI output
(1042 from `armeabi-v7a`), so every ABI starts from 1042.
In `onVariants`, `output.versionCode` returns each ABI's own offset of 1042,
2042, or 4042:

For build number 42, the table below compares the expected version codes
against the inflated values produced when a script reads `variant.versionCode`
or `output.versionCode` instead of `flutter.versionCode`:

| ABI (offset) | Expected (`flutter.versionCode`) | Unmigrated (`variant.versionCode`) | Double-offset (`output.versionCode`) |
| :--- | :--- | :--- | :--- |
| `armeabi-v7a` (1) | 421000 | 10421000 | 10420000 |
| `arm64-v8a` (2) | 422000 | 10422000 | 20420000 |
| `x86_64` (4) | 424000 | 10424000 | 40420000 |

</details>

### Fix split-per-ABI version code errors

**Applies only if** `flutter build apk --split-per-abi` fails with a
`versionCode` error.
Skip this section if `android {}` sets `versionCode` (the template default), or
if you only build app bundles and universal APKs.

In Flutter 3.50.1 or later, `--split-per-abi` needs a positive decimal base
`versionCode` to offset each ABI.
When `android {}` omits `versionCode` and the main manifest lacks a positive
integer `android:versionCode`, the build fails:

```plaintext noHighlight
Flutter cannot give the split APKs of variant 'release' a versionCode: its
android {} block sets no versionCode, and
<flutter-project>/android/app/src/main/AndroidManifest.xml does not set
android:versionCode. Android reads an APK without a versionCode as versionCode
0. Google Play rejects such APKs, and they cannot be installed over a build of
the app that has a versionCode. Set versionCode = flutter.versionCode in
defaultConfig (or on each product flavor).
```

Set `versionCode = flutter.versionCode` in `defaultConfig` (or per product
flavor) and remove `android:versionCode` from your manifests:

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

Flutter then reads `versionCode` from `android {}` and applies `--build-number`
automatically.
To manage a static code in the main manifest instead, set a positive decimal
`android:versionCode` in `src/main/AndroidManifest.xml`.
`--build-number` updates `flutter.versionCode` only.

Verify the fix by building split APKs and inspecting an output APK with
`apkanalyzer`:

```bash
flutter build apk --split-per-abi --build-number 42
apkanalyzer manifest version-code build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

Confirm each ABI reports a distinct positive code: 1042 for `armeabi-v7a`, 2042
for `arm64-v8a`, and 4042 for `x86_64`.
To share one `versionCode` across split APKs outside Google Play, see
[Keep a single version code across split APKs][vc-single].

<details>
<summary><strong>Technical details: error causes, older Flutter behavior, overflow limits, and circular dependencies</strong></summary>

- **Manifest rules:** When Gradle omits `versionCode`, Flutter matches AGP by
  reading `android:versionCode` only from the main manifest
  (`src/main/AndroidManifest.xml`), ignoring build-type, flavor, variant, and
  generated manifests.
  The `resolveManifestVersionCode<Variant>` task rejects missing, zero, or
  negative values, `${vc}` placeholders, `@integer/...` resources, and 0x hex
  literals.
  This check runs for `--split-per-abi` and `-Psplit-per-abi=true`, even with
  `-P force-version-code-ignoring-abi=true`.
- **32-bit overflow limit:** Without `-P force-version-code-ignoring-abi=true`,
  builds fail if `abiOffset * 1000 + versionCode` exceeds 2,147,483,647 (max
  base `versionCode` for all three ABIs: 2,147,479,647).
- **Flutter 3.50.0 and 3.47 behavior:** In 3.50.0 ([Issue 196559][]), omitting
  `versionCode` in `android {}` skipped per-ABI offsets; when the manifest also
  omitted it, empty codes caused `INSTALL_FAILED_VERSION_DOWNGRADE`.
  In 3.47 and earlier, `versionCodeOverride` offset legacy
  `variant.versionCode`: missing values defaulted to -1 (999, 1999, 3999), 0
  gave 1000, 2000, and 4000, and non-decimal values threw
  `NumberFormatException`.
- **Circular dependency with generated manifests:** If a task added via
  `variant.sources.manifests.addGeneratedManifestFile` reads
  `output.versionCode`, manifest-only split builds fail with a
  `Circular dependency` error.
  The error names `resolveManifestVersionCode<Variant>` even with
  `-P force-version-code-ignoring-abi=true`.
  Setting `versionCode = flutter.versionCode` in `defaultConfig` avoids
  registering that task.

</details>

#### Keep a single version code across split APKs

:::caution Google Play and missing version codes
Use `force-version-code-ignoring-abi=true` only outside Google Play, which
rejects split APKs in the same release that share a `versionCode`.
This property doesn't bypass the manifest check in
[Fix split-per-ABI version code errors][vc-split].
:::

To skip per-ABI offsets across split APKs, set
`force-version-code-ignoring-abi=true`:

- **Command line:** Pass `-P force-version-code-ignoring-abi=true`:

  ```bash
  flutter build apk --split-per-abi -P force-version-code-ignoring-abi=true
  ```

- **Project configuration:** Add the property to `android/gradle.properties`:

  ```properties title="<flutter-project>/android/gradle.properties"
  # Keep a single versionCode across --split-per-abi outputs.
  force-version-code-ignoring-abi=true
  ```

## Uncommon app build customizations

Skip this section unless your Gradle scripts rename APKs, configure Flutter
tasks, customize add-to-app or AAR builds, or opt in to the new AGP DSL early.

### Rename, copy, or transform APK outputs

**Applies only if** your Gradle script sets `outputFileName`, copies built
APKs, or transforms `SingleArtifact.APK`.

AGP's Variant API doesn't expose `outputFileName`.
To create renamed copies, register a `Copy` task reading `SingleArtifact.APK`
(or `SingleArtifact.APK.INSTANCE` in Groovy).
If your script also reads `variant.versionCode` or `output.versionCode`, see
[Customize version codes in Gradle build scripts][vc-custom].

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

Flutter still writes standard APKs (`app-release.apk`,
`app-arm64-v8a-release.apk`) to `build/app/outputs/flutter-apk/`.
Existing `flutter build apk` workflows keep working.

If a custom task transforms `SingleArtifact.APK` in place, preserve
`output-metadata.json` and emit one APK per variant output with its ABI filter;
otherwise Gradle fails with an error naming `SingleArtifact.APK`.

### Configure Flutter Gradle tasks in build scripts

**Applies only if** your Gradle script configures Flutter tasks such as
`copyFlutterAssets<Variant>` or reads `merge<Variant>Assets/` directories.

Flutter registers `copyFlutterAssets<Variant>` lazily in
`androidComponents.onVariants` after evaluating your top-level script, and only
for the requested `assemble<Variant>` variant.
Calling `tasks.named` therefore throws `UnknownTaskException`, even inside
`onVariants`.
Those tasks also use `CopyFlutterAssetsTask` instead of
`org.gradle.api.tasks.Copy`, so casting them throws `ClassCastException`.

Match Flutter's tasks lazily with `tasks.matching` and drop any `Copy` cast:

```kotlin title="<flutter-project>/android/app/build.gradle.kts" diff
- tasks.named("copyFlutterAssetsDebug", Copy::class) {
+ // Match lazily without casting CopyFlutterAssetsTask to Copy.
+ tasks.matching { it.name == "copyFlutterAssetsDebug" }.configureEach {
      // Custom task configuration.
  }
```

#### Read merged assets from Variant API artifacts

In Flutter 3.50.1 or later, `CopyFlutterAssetsTask` transforms
`SingleArtifact.ASSETS` after AGP merges Android assets ([Issue 196444][]).
As a result, `merge<Variant>Assets/` under `build/app/intermediates/` no longer
holds `flutter_assets/`.
Read `SingleArtifact.ASSETS` (or `SingleArtifact.ASSETS.INSTANCE` in Groovy),
or inspect the built APK or AAB instead.

Legacy scripts often read the intermediate merge directory directly:

```kotlin title="<flutter-project>/android/app/build.gradle.kts"
tasks.register("inspectDebugAssets") {
    inputs.dir(layout.buildDirectory.dir("intermediates/assets/debug/mergeDebugAssets"))
}
```

Replace that task with a Variant API task wired to `SingleArtifact.ASSETS`:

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

Because `:flutter` attaches assets and JNI libraries in `onVariants`, host apps
of any name need no cross-project configuration.
Leaving `flutter.hostAppProjectName` logs a warning without failing the build.
Remove it from the host app's `gradle.properties` and, if present, the module's
`.android/gradle.properties`:

```properties title="<host-app>/gradle.properties" diff
  org.gradle.jvmargs=-Xmx4G
- flutter.hostAppProjectName=my_host_app
```

#### Set matchingFallbacks on custom host build types

For custom host build types such as `staging`, set `matchingFallbacks` so AGP
and Flutter pick the same mode.
List `debug`, `profile`, or `release` first:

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

When running `flutter build aar --flavor <name>`, define that flavor in the
Flutter module and every Android plugin it uses.
Missing plugin variants fail the build; custom
`android.publishing.singleVariant` calls keep working.

### Opt in to the new AGP DSL early

**Applies only if** you want to test `android.newDsl=true` ahead of AGP 10.

Verify two prerequisites before enabling `android.newDsl=true`:

- Your app and plugins use `androidComponents.onVariants` instead of legacy
  variant APIs.
- Your app and every Android plugin have migrated off `kotlin-android` to
  [built-in Kotlin][Migrating Flutter Android projects to built-in Kotlin].
  Because `kotlin-android` rejects `android.newDsl=true`, keep both properties
  `false` if any plugin still applies it.

Once both are true, enable the new DSL in `android/gradle.properties` (Flutter's
migrator preserves an existing `android.newDsl` setting):

```properties title="<flutter-project>/android/gradle.properties"
# Opt in to the new AGP DSL after migrating off legacy variant APIs and KGP.
android.newDsl=true
android.builtInKotlin=true
```

## Migrate Android plugins

**Applies only if** you maintain a Flutter Android plugin.

Update your plugin's Gradle build script for AGP's public Variant API:

- Replace `android.libraryVariants` and `android.applicationVariants` with
  `androidComponents.onVariants`.
- Don't look up Flutter's tasks at top level or cast
  `copyFlutterAssets<Variant>` to `Copy`; see
  [Configure Flutter Gradle tasks in build scripts][flutter-tasks].
- Test your example app on AGP 9.1.1 or later with `android.newDsl=true` and
  `android.builtInKotlin=true` in `gradle.properties`.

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
