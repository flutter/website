---
title: Set up universal links for iOS
description: >-
  Learn how to set up universal links for an iOS application built with Flutter
  using go_router, Xcode Associated Domains, and apple-app-site-association.
---

Deep linking opens a specific screen in your app from a URL containing a
scheme, host, and path.

A _universal link_ is a verified `http` or `https` deep link exclusive to Apple
platforms.
Because iOS verifies ownership of your web domain, universal links open your
app directly instead of falling back to Safari.

To set up universal links, you need to own a web domain.
If you don't have one yet, consider using [Firebase Hosting][] or
[GitHub Pages][] while testing.

After configuring your app and domain, verify your setup with the DevTools
Deep Links validator.
To learn more, check out [Validate deep links][].

## Create or modify a Flutter app

Write a Flutter app that routes incoming URLs to screens.
This example uses the [`go_router`][] package,
which the Flutter team maintains for declarative routing and deep links.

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

## Adjust iOS build settings

Enable Associated Domains for your Flutter project's iOS target.

:::version-note
If you use a Flutter version earlier than 3.27, manually opt in to deep linking
by adding `FlutterDeepLinkingEnabled` with a boolean value of `YES` to
`ios/Runner/Info.plist`.
:::

:::note
If you use a third-party plugin to handle deep links, such as [`app_links`][],
Flutter's default deep link handler conflicts with it.

To opt out of Flutter's default deep link handler, add
`FlutterDeepLinkingEnabled` with a boolean value of `NO` (`<false/>`) to
`ios/Runner/Info.plist`.
:::

### Add associated domains

:::important
Personal development teams don't support the Associated Domains capability.
To add associated domains, use a paid Apple Developer account and follow the
steps for your editor below.
:::

<Tabs key="darwin-editors">
<Tab name="Xcode">

1. Launch Xcode and open `ios/Runner.xcworkspace` inside your Flutter project's
   `ios` folder.
2. Select the top-level **Runner** project in the navigator.
3. In the editor, select the **Runner** target.
4. Select **Signing & Capabilities**.
5. Click **+ Capability** under **Signing & Capabilities**.
6. Select **Associated Domains**.

   <img
      src="/assets/images/docs/cookbook/set-up-universal-links-associated-domains.png"
      alt="Xcode associated domains screenshot"
      width="100%" />

7. In the **Associated Domains** section, click **+**.
8. Enter `applinks:<web-domain>`, replacing `<web-domain>` with your own domain
   name.

   <img
      src="/assets/images/docs/cookbook/set-up-universal-links-add-associated-domains.png"
      alt="Xcode add associated domains screenshot"
      width="100%" />

</Tab>
<Tab name="Other editors">

1. Open `ios/Runner/Runner.entitlements` in your preferred editor.
   If your project doesn't have a `Runner.entitlements` file yet, add the
   Associated Domains capability in Xcode first so Xcode generates and links
   the entitlements file for the **Runner** target.
2. Add an associated domain inside the `<dict>` tag:

   ```xml title="ios/Runner/Runner.entitlements"
   <?xml version="1.0" encoding="UTF-8"?>
   <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
   <plist version="1.0">
   <dict>
     [!<key>com.apple.developer.associated-domains</key>!]
     [!<array>!]
       [!<string>applinks:example.com</string>!]
     [!</array>!]
   </dict>
   </plist>
   ```

3. Save `ios/Runner/Runner.entitlements`.

To confirm that Xcode recognizes the associated domains you added:

1. Launch Xcode and open `ios/Runner.xcworkspace`.
2. Select the top-level **Runner** project.
3. In the editor, select the **Runner** target.
4. Select **Signing & Capabilities** and confirm the domain appears under
   **Associated Domains**.

   <img
      src="/assets/images/docs/cookbook/set-up-universal-links-add-associated-domains.png"
      alt="Xcode add associated domains screenshot"
      width="100%" />

</Tab>
</Tabs>

You've finished configuring the iOS project for universal links.

## Associate your app with your web domain

Host an `apple-app-site-association` (AASA) file on your web domain so iOS can
verify that your app owns the domain.
To create this file, find your app's `appID`.

### Locate components of the `appID`

Apple formats the `appID` as `<team-id>.<bundle-id>`.
Gather both values from your Apple setup:

* **Bundle ID**: find it in your Xcode project under **Runner** >
  **Signing & Capabilities** (or **General**).
* **Team ID**: find it in your Apple [developer account][].

For example, given a team ID of `S8QB4VV633` and a bundle ID of
`com.example.deeplinkCookbook`, the `appID` is
`S8QB4VV633.com.example.deeplinkCookbook`.

### Create and host `apple-app-site-association`

Create a JSON file named `apple-app-site-association` without a `.json` file
extension.
Following [Apple's documentation][apple-app-site-assoc], structure the file as
follows:

```json title=".well-known/apple-app-site-association"
{
  "applinks": {
    "details": [
      {
        "appIDs": [
          "S8QB4VV633.com.example.deeplinkCookbook"
        ],
        "components": [
          {
            "/": "/*"
          }
        ]
      }
    ]
  }
}
```

To publish the file on your domain:

1. Add your `<team-id>.<bundle-id>` entry to the `appIDs` array.
2. Configure the `components` array to specify allowed paths.
   In this example, the `/` key represents the URL path,
   and `/*` matches every path on your domain.
   Customize `components` to restrict routing to specific paths as needed.
3. Host the file at
   `https://<web-domain>/.well-known/apple-app-site-association` over HTTPS
   with `Content-Type: application/json`, an HTTP `200` status code, and no
   redirects.
4. Verify that a browser can access
   `https://<web-domain>/.well-known/apple-app-site-association`.

:::note
If you use multiple schemes or build flavors, you can list multiple `appID`
entries in the `appIDs` array.
:::

## Validate and test universal links

Before testing on a device, run the [DevTools Deep Links validator][] to check
your Xcode associated domains, AASA file hosting, `appIDs` match, and JSON
format.
If the AASA file is missing, DevTools generates a template pre-filled with your
team ID and bundle ID that you can copy and publish.

:::note
It might take up to 24 hours before Apple's [Content Delivery Network][] (CDN)
requests the `apple-app-site-association` file from your web domain.
Until the CDN caches the file, universal links won't open your app on a device.
To bypass Apple's CDN during development, check out Apple's [alternate mode][]
documentation.
:::

To test a universal link on an iOS Simulator or physical device, first install
the Flutter app by running `flutter run`:

<img
    src="/assets/images/docs/cookbook/set-up-universal-links-simulator.png"
    alt="Simulator screenshot showing the installed Flutter app"
    width="50%" />

When installation finishes, the Flutter app appears on the home screen.
Next, trigger the universal link using either the iOS Simulator or a physical
iOS device:

<Tabs key="ios-test-target">
<Tab name="iOS Simulator">

Open a URL with the Xcode CLI:

```console
$ xcrun simctl openurl booted https://<web-domain>/details
```

</Tab>
<Tab name="Physical iOS device">

1. Open the **Notes** app.
2. Type `https://<web-domain>/details` in a note.
3. Tap the resulting link.

</Tab>
</Tabs>

If everything is configured correctly, the Flutter app launches directly to
the details screen:

<img
   src="/assets/images/docs/cookbook/set-up-universal-links-simulator-deeplinked.png"
   alt="Simulator screenshot showing the Flutter app opened to the details screen via universal link"
   width="50%" />

## Find the source code

View the complete sample project in the [deeplink_cookbook][] repository.

[alternate mode]: {{site.apple-dev}}/documentation/bundleresources/entitlements/com_apple_developer_associated-domains?language=objc
[`app_links`]: {{site.pub-pkg}}/app_links
[apple-app-site-assoc]: {{site.apple-dev}}/documentation/xcode/supporting-associated-domains
[Content Delivery Network]: https://en.wikipedia.org/wiki/Content_delivery_network
[deeplink_cookbook]: {{site.repo.organization}}/codelabs/tree/main/deeplink_cookbook
[developer account]: {{site.apple-dev}}/account
[DevTools Deep Links validator]: /tools/devtools/deep-links#validate-ios-universal-links
[Firebase Hosting]: {{site.firebase}}/docs/hosting
[GitHub Pages]: https://pages.github.com
[`go_router`]: {{site.pub-pkg}}/go_router
[Validate deep links]: /tools/devtools/deep-links
