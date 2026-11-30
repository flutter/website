---
title: Validate deep links
description: >-
  Learn how to use the Flutter DevTools Deep Links view to validate Android
  App Links and iOS universal links and fix common configuration errors.
---

The DevTools **Deep Links** view checks your Flutter project's Android App
Links and iOS universal links, flags domain and manifest issues, and provides
guided fixes—including generated `assetlinks.json` and
`apple-app-site-association` files.

:::note
The Deep Links validator supports both Android and iOS (introduced for Android
in Flutter 3.19 and expanded to iOS in Flutter 3.27). You don't need to connect
DevTools to a running app to use it. Validating Android App Links requires the
Android SDK, and validating iOS universal links requires macOS with Xcode.
:::

## Why validate deep links

Verified HTTP and HTTPS deep links open your app directly to the intended
screen instead of sending users to a mobile browser or an app-chooser dialog.
Passing domain and app verification is also required for accurate ad
attribution and conversion tracking when you direct traffic from app campaigns
into your Flutter app.

Before you validate your links, configure your app and web domain using the
platform setup guides:

* [Set up app links for Android][]
* [Set up universal links for iOS][]

## Open the Deep Links view and load a project

You can run the Deep Links validator either standalone or while connected to a
running Flutter app.

1. Launch DevTools from [VS Code][], [Android Studio/IntelliJ][], or the
   [command line][] (`dart devtools`).
2. Select the **Deep Links** tab in the DevTools navigation bar.
3. Choose the local Flutter project you want to validate:
   * If DevTools is connected to a running Flutter app, it detects and loads
     the project directory automatically.
   * If you opened DevTools from an IDE workspace, pick your project from the
     project-root dropdown and select **Validate deep links**.
   * Otherwise, enter the local directory path in **Path to Flutter project**
     and select **Validate deep links**.

Loading a project typically takes about a minute while DevTools reads your
Android build variants and iOS Xcode build options.

![DevTools Deep Links view showing Android and iOS build configuration dropdowns, a Fix domain notification card, and the All deep links table](/assets/images/docs/tools/devtools/deep-link-validator.webp){:width="100%"}

:::tip
If DevTools displays **No iOS or Android build options found**, verify your
platform build setup from a terminal by running the following commands against
your project directory:

```console
$ flutter analyze --android --list-build-variants <path-to-app>
$ flutter analyze --ios --list-build-options <path-to-app>
```

Check [Build and release for Android][] or [Build and release for iOS][] if
either command fails to report your build configurations.
:::

## Select Android and iOS build configurations

After your project loads, DevTools opens the **Validate and fix** workspace.
Use the dropdowns in the top bar to pick the exact platform build settings you
want to inspect:

* **Android Variant**: selects the Gradle build variant to analyze (defaults to
  a `release` variant when available).
* **iOS Configuration**: selects the Xcode build configuration (defaults to a
  `Release` configuration when available).
* **iOS Target**: selects the Xcode target (defaults to `Runner` when
  available).

Changing any dropdown reloads your local platform settings and re-runs domain
and path validation automatically.

## Inspect deep links by domain, path, or URL

If DevTools detects domain or path errors, summary notification cards appear at
the top of the screen. Select **Fix domain** or **Fix path** to jump directly
to the first failing item in split-screen mode.

Below the summary cards, the **All deep links** table provides three tabs for
reviewing your app's configured deep links:

* **Domain view**: groups deep links by domain and shows the number of
  associated paths, schemes, platforms, and validation status.
* **Path view**: groups deep links by path and shows the number of associated
  domains, schemes, platforms, and validation status. Excluded iOS paths from
  your `apple-app-site-association` file appear with a `NOT ` prefix.
* **Single URL view**: lists every individual domain-and-path pair across
  Android and iOS.

Use the search bar (`Search a URL, domain or path`) and column header dropdowns
to sort **Domain** or **Path** (`Error on top`, `A-Z`, `Z-A`) and filter by
**Scheme** (`http://, https://`, `Custom scheme`), **OS** (`Android`, `iOS`),
or **Status** (`Failed domain checks`, `Failed path checks`,
`No issues found`).

Select any row in the table to open the split-screen validation details panel:

![Split-screen Selected domain validation details panel showing Android Digital Asset Links and iOS Apple-App-Site-Association web checks](/assets/images/docs/tools/devtools/deep-link-validation-details.webp){:width="100%"}

## Validate Android App Links

When you select an Android link or domain, DevTools splits its results into
**Web check** and **App check**.

### Check `assetlinks.json` and signing fingerprints

In **Domain view** or **Single URL view**, expand **Web check** >
**Digital assets link file** to inspect three areas:

1. **Signing fingerprint detection**: DevTools automatically checks whether
   Google Play Console has a SHA-256 signing fingerprint for your
   `applicationId`. If you haven't uploaded the app to Google Play yet, or if
   you also want to validate a local signing key, expand the fingerprint check,
   paste your colon-separated 32-byte SHA-256 fingerprint into **Local
   fingerprint**, and press Enter. Android domain checks run only after
   DevTools detects a Play Console or local fingerprint.
2. **Digital Asset Links JSON file related issues**: DevTools verifies that
   `https://<domain>/.well-known/assetlinks.json` exists, declares your
   `package_name` under the `android_app` namespace, and includes a matching
   `sha256_cert_fingerprints` entry. When one of these checks fails and a
   fingerprint is available, DevTools generates a copy-ready `assetlinks.json`
   file that you can publish to your domain.
3. **Hosting related issues**: DevTools checks that the file is served with
   `Content-Type: application/json`, is accessible over HTTPS without
   redirects, and that your `android:host` attribute doesn't include a scheme
   such as `http://` or `https://`.

### Check `AndroidManifest.xml` and path format

In **Path view** or **Single URL view**, expand **App check** to verify your
Android app configuration:

* **Manifest file**: verifies that your `<intent-filter>` declares
  `android:autoVerify="true"`, `android.intent.action.VIEW`,
  `android.intent.category.DEFAULT`, and `android.intent.category.BROWSABLE`,
  and checks that Flutter's deep linking flag isn't disabled. If any tag is
  missing, DevTools provides a copyable `<intent-filter>` snippet.
* **URL format**: verifies that each path starts with `/` or equals `.*`.

## Validate iOS universal links

DevTools reads the associated domains, bundle ID, and team ID from your
selected **iOS Configuration** and **iOS Target**.

In **Domain view** or **Single URL view**, expand **Web check** >
**Apple-App-Site-Association file** to review your web association checks:

* **File existence and hosting**: verifies that your domain serves an
  `apple-app-site-association` (AASA) file over HTTPS with no redirects.
* **App identifier**: checks that the AASA file includes your
  `<team-id>.<bundle-id>` identifier.
* **JSON format**: validates the AASA structure against Apple's schema,
  including `applinks`, `details`, `appIDs`, `components`, `defaults`, and
  `SubstitutionVariables`.

If the AASA file is missing, DevTools displays a generated
`apple-app-site-association` template pre-filled with your app's
`<team-id>.<bundle-id>` so you can copy and publish it to
`https://<domain>/.well-known/apple-app-site-association`.

### Catch cross-platform domain drift

In **Domain view**, **App check** also compares hosted web files against your
local project settings. If a domain hosts an `assetlinks.json` or AASA file
for one platform but is missing from `AndroidManifest.xml` or your iOS
associated domains settings, DevTools flags **Domain missing** so you can keep
Android and iOS in sync.

## Fix common validation errors

After editing your local project files or publishing an updated
`assetlinks.json` or `apple-app-site-association` file, select **Recheck all**
in the validation details panel to reload your configuration and re-run all
checks.

The following table maps the most common DevTools validation messages to how
you resolve them:

| Platform | DevTools message | How to fix |
|---|---|---|
| Android | No fingerprint detected locally or on PDC | Upload a build to Google Play Console, or paste a local SHA-256 fingerprint (`keytool -list -v -keystore <path>`) into **Local fingerprint**. |
| Android | Digital Asset Links JSON file does not exist | Publish the generated `assetlinks.json` file at `https://<domain>/.well-known/assetlinks.json`. |
| Android | Package name not found / Fingerprint validation failed | Confirm `package_name` matches `applicationId` in `android/app/build.gradle.kts` (`build.gradle`) and add your Play App Signing and local SHA-256 fingerprints to `sha256_cert_fingerprints`. |
| Android | JSON content type incorrect | Configure your web server to return `Content-Type: application/json` for `/.well-known/assetlinks.json`. |
| Android & iOS | HTTPS accessibility check failed / Domain non-redirect check failed | Serve the verification file over HTTPS with an HTTP `200` response and zero `301`/`302` redirects. |
| Android | Host attribute is not formed properly | Remove `http://` or `https://` from `android:host` in `AndroidManifest.xml` (for example, use `example.com`). |
| Android | Intent filter is missing `autoVerify`, `action`, `DEFAULT`, or `BROWSABLE` | Copy the complete `<intent-filter android:autoVerify="true">` snippet from **App check** into `AndroidManifest.xml`. |
| Android | Path format | Ensure each path pattern in `AndroidManifest.xml` starts with `/` or equals `.*`. |
| iOS | Apple-App-Site-Association file does not exist | Publish the generated JSON file (with no `.json` file extension) at `https://<domain>/.well-known/apple-app-site-association`. |
| iOS | App identifier not found | Add `<team-id>.<bundle-id>` to `applinks.details[].appIDs` in your AASA file. |
| iOS | Apple-App-Site-Association file format is incorrect | Expand the listed sub-checks in DevTools and align your AASA keys and types with Apple's [Associated Domains documentation][]. |
| Android & iOS | Domain missing (under **App check**) | Add the domain to `AndroidManifest.xml` (for Android) or **Signing & Capabilities** > **Associated Domains** in Xcode (for iOS) if you intend to support both platforms. |

{:.table .table-striped}

## Learn more

To continue configuring or debugging deep links, check out these resources:

* [Deep linking overview][]: understand how Flutter routes incoming URLs on
  Android, iOS, and web.
* [Set up app links for Android][]: configure `go_router`,
  `AndroidManifest.xml`, and `assetlinks.json`.
* [Set up universal links for iOS][]: configure `go_router`, Xcode Associated
  Domains, and `apple-app-site-association`.
* [No more broken links: Deep linking success in Flutter][]: watch the Google
  I/O 2024 demo of the DevTools Deep Links validator.

[Android Studio/IntelliJ]: /tools/devtools/android-studio
[Associated Domains documentation]: {{site.apple-dev}}/documentation/bundleresources/applinks
[Build and release for Android]: /deployment/android
[Build and release for iOS]: /deployment/ios
[command line]: /tools/devtools/cli
[Deep linking overview]: /ui/navigation/deep-linking
[No more broken links: Deep linking success in Flutter]: {{site.yt.watch}}?v=d7sZL6h1Elw
[Set up app links for Android]: /cookbook/navigation/set-up-app-links
[Set up universal links for iOS]: /cookbook/navigation/set-up-universal-links
[VS Code]: /tools/devtools/vscode
