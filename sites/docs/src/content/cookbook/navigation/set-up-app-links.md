---
title: Set up app links for Android
description: >-
  Learn how to set up Android App Links for a Flutter application using
  go_router, AndroidManifest.xml, and Digital Asset Links.
---

Deep linking launches your app from a URI—containing a scheme, host, and
path—and opens directly to a specific screen.

An _Android App Link_ is a verified `http` or `https` deep link exclusive to
Android devices. Because Android verifies ownership of your web domain, App
Links open your app directly without showing an app-chooser dialog.

To set up Android App Links, you need to own a web domain. If you don't have
one yet, consider using [Firebase Hosting][] or [GitHub Pages][] while testing.

After configuring your app and domain, verify your setup with the DevTools
Deep Links validator. To learn more, check out [Validate deep links][].

{% render "docs/cookbook/material-ui-dependency.md", site: site %}

## Customize a Flutter application

Write a Flutter app that routes incoming URLs to screens. This example uses the
[`go_router`][] package, which the Flutter team maintains to handle declarative
routing and deep links.

1. Create a new Flutter application:

   ```console
   $ flutter create deeplink_cookbook
   $ cd deeplink_cookbook
   ```

2. Add the `go_router` and `material_ui` packages as dependencies:

   ```console
   $ flutter pub add go_router material_ui
   ```

3. Replace `lib/main.dart` with a `GoRouter` configuration that handles `/` and
   `/details`:

   <?code-excerpt "ui/navigation/lib/deep_link_router.dart"?>
   ```dart title="lib/main.dart"
   import 'package:go_router/go_router.dart';
   import 'package:material_ui/material_ui.dart';
   
   void main() => runApp(MaterialApp.router(routerConfig: router));
   
   /// Handles `/` and `/details`.
   final GoRouter router = GoRouter(
     routes: [
       GoRoute(
         path: '/',
         builder: (_, _) =>
             Scaffold(appBar: AppBar(title: const Text('Home Screen'))),
         routes: [
           GoRoute(
             path: 'details',
             builder: (_, _) =>
                 Scaffold(appBar: AppBar(title: const Text('Details Screen'))),
           ),
         ],
       ),
     ],
   );
   ```

## Modify `AndroidManifest.xml`

Declare the domain and intent filter that Android uses to route incoming web
links to your app:

1. Open the Flutter project in VS Code or Android Studio.
2. Open `android/app/src/main/AndroidManifest.xml`.
3. Add the following `<intent-filter>` inside the `<activity>` tag with
   `android:name=".MainActivity"`, replacing `example.com` with your own web
   domain (without `http://` or `https://`):

   ```xml title="android/app/src/main/AndroidManifest.xml"
   <intent-filter android:autoVerify="true">
       <action android:name="android.intent.action.VIEW" />
       <category android:name="android.intent.category.DEFAULT" />
       <category android:name="android.intent.category.BROWSABLE" />
       <data android:scheme="http" android:host="example.com" />
       <data android:scheme="https" />
   </intent-filter>
   ```

   :::version-note
   If you use a Flutter version earlier than 3.27, manually opt in to deep
   linking by adding the following metadata tag inside `<activity>`:

   ```xml
   <meta-data android:name="flutter_deeplinking_enabled" android:value="true" />
   ```
   :::

   :::note
   If you use a third-party plugin to handle deep links, such as
   [`app_links`][], Flutter's default deep link handler conflicts with it.

   To opt out of Flutter's default deep link handler, add the following
   metadata tag inside `<activity>`:

   ```xml
   <meta-data android:name="flutter_deeplinking_enabled" android:value="false" />
   ```
   :::

## Host the `assetlinks.json` file

Host a Digital Asset Links file (`assetlinks.json`) on your web domain so
Android can verify that your app owns the domain. To create this file, gather
your app's Android application ID and the SHA-256 fingerprint of your signing
certificate.

### Find your application ID

Open `android/app/build.gradle.kts` (or `android/app/build.gradle` in older
Groovy-based projects) and locate `applicationId` inside the `defaultConfig`
block. Application IDs typically follow reverse-domain format, such as
`com.example.deeplink_cookbook`.

### Find your SHA-256 certificate fingerprint

How you retrieve your SHA-256 fingerprint depends on how you sign your Android
app.

#### Using Google Play App Signing

If you publish through Google Play with Play App Signing enabled, retrieve the
production signing key fingerprint from the Google Play Console:

1. Open your app in the [Google Play Console][].
2. Navigate to **Test and release** > **Setup** > **App integrity**, then open
   the **App signing** tab.
3. Under **App signing key certificate**, copy the **SHA-256 certificate
   fingerprint**. Use the app signing key certificate rather than the upload
   key certificate for Play Store builds.

<img src="/assets/images/docs/cookbook/set-up-app-links-pdc-signing-key.png" alt="Screenshot of the SHA-256 certificate fingerprint in Google Play Console" width="50%" />

#### Using a local keystore

If you sign the app locally (for example, during local debug testing), run the
following command to display the SHA-256 fingerprint:

```console
$ keytool -list -v -keystore <path-to-keystore>
```

### Create and host `assetlinks.json`

Create an `assetlinks.json` file that resembles the following example:

```json title=".well-known/assetlinks.json"
[{
  "relation": ["delegate_permission/common.handle_all_urls"],
  "target": {
    "namespace": "android_app",
    "package_name": "com.example.deeplink_cookbook",
    "sha256_cert_fingerprints": [
      "FF:2A:CF:7B:DD:CC:F1:03:3E:E8:B2:27:7C:A2:E3:3C:DE:13:DB:AC:8E:EB:3A:B9:72:A1:0E:26:8A:F5:EC:AF"
    ]
  }
}]
```

To publish the file on your domain, complete the following steps:

1. Set `package_name` to the `applicationId` from your Gradle build file.
2. Add your SHA-256 certificate fingerprint to `sha256_cert_fingerprints`.
3. Host the file at `https://<web-domain>/.well-known/assetlinks.json` over
   HTTPS with `Content-Type: application/json`, an HTTP `200` status code, and
   no redirects.
4. Verify that a browser can open
   `https://<web-domain>/.well-known/assetlinks.json`.

:::note
You can include multiple fingerprints in the `sha256_cert_fingerprints` array—
for example, your Play App Signing fingerprint for production alongside your
local debug keystore fingerprint or additional build flavors.
:::

## Validate and test app links

Before testing on a device, run the [DevTools Deep Links validator][] to check
your `AndroidManifest.xml`, `assetlinks.json` syntax, HTTPS hosting, and
signing fingerprints. If any check fails, DevTools can generate a copy-ready
`assetlinks.json` file for your domain.

To test app links on a physical Android device or emulator, first run
`flutter run` at least once so your Flutter app is installed on the device:

<img src="/assets/images/docs/cookbook/set-up-app-links-emulator-installed.png" alt="Emulator screenshot showing the installed Flutter app" width="50%" />

### Test the app configuration with `adb`

To test **only** your app's manifest and routing configuration, run the
following `adb` command:

```console
$ adb shell 'am start -a android.intent.action.VIEW \
    -c android.intent.category.BROWSABLE \
    -d "https://<web-domain>/details"' \
    <package-name>
```

:::note
This command doesn't verify that `assetlinks.json` is hosted correctly—it
launches your app even if the web file is missing.
:::

### Test domain verification end to end

To verify **both** your web file and app setup:

1. Check Android's domain verification status for your installed package:

   ```console
   $ adb shell pm get-app-links <package-name>
   ```

   Confirm your domain reports `verified`.

2. Tap a link to `https://<web-domain>/details` from another app—such as a note,
   message, or Google Doc.

:::note
When debugging a locally signed build (not downloaded from Google Play), you
might need to enable **Supported web addresses** manually in the app's Android
system settings unless your local keystore's SHA-256 fingerprint is also listed
in `assetlinks.json`.
:::

If everything is configured correctly, the Flutter app launches directly to the
details screen:

<img src="/assets/images/docs/cookbook/set-up-app-links-emulator-deeplinked.png" alt="Emulator screenshot showing the Flutter app opened to the Details Screen via deep link" width="50%" />

## Appendix

View the complete sample project in the [deeplink_cookbook][] repository.

[`app_links`]: {{site.pub-pkg}}/app_links
[deeplink_cookbook]: {{site.repo.organization}}/codelabs/tree/main/deeplink_cookbook
[DevTools Deep Links validator]: /tools/devtools/deep-links#validate-android-app-links
[Firebase Hosting]: {{site.firebase}}/docs/hosting
[GitHub Pages]: https://pages.github.com
[`go_router`]: {{site.pub-pkg}}/go_router
[Google Play Console]: https://play.google.com/console
[Validate deep links]: /tools/devtools/deep-links
