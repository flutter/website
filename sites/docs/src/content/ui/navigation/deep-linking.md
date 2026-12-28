---
title: Deep linking
description: >-
  Configure your Flutter app to open specific screens from incoming URLs on
  Android, iOS, and web.
---

Deep links open your app and take users directly to a specific screen instead
of the home screen.
For example, a link in an email, website, or advertisement for a pair of
sneakers can open a shopping app directly to that product page.

Verified HTTP and HTTPS deep links (Android App Links and iOS universal links)
open your app directly instead of showing a mobile browser or app-chooser
dialog.
Verification is also required for accurate ad attribution and conversion
measurement when you run app campaigns that link into your Flutter app.

## How Flutter handles deep links

Flutter supports deep linking on Android, iOS, and the web.
To handle incoming URLs, use a declarative routing package built on the
[`Router`][] widget, such as [`go_router`][].
When the platform delivers a URL, `Router` parses the path and updates the
navigation stack to display the matching screen.

:::note
You can also handle deep links with named routes
(`routes` or `onGenerateRoute` on `MaterialApp`),
but named routes aren't recommended for most applications.
For details, check out [Limitations][] on the [Navigation and routing][] page.
:::

On the web, no extra platform configuration is required.
Route paths work the same way as mobile deep links.
By default, Flutter web apps read the path from the URL fragment
(for example, `/#/path/to/app/screen`),
which you can change by [configuring the URL strategy][].

For a short overview of deep linking in Flutter, watch this video:

<YouTubeEmbed id="KNAb2XL7k2g" title="Deep linking in Flutter"></YouTubeEmbed>

## Set up and validate deep links

To configure mobile deep links and verify your domain and app setup,
follow these guides:

<div class="card-grid">
  <a class="card outlined-card" href="/cookbook/navigation/set-up-app-links">
    <div class="card-header text-center">
      <span class="card-title">Set up Android App Links</span>
    </div>
  </a>
  <a class="card outlined-card" href="/cookbook/navigation/set-up-universal-links">
    <div class="card-header text-center">
      <span class="card-title">Set up iOS universal links</span>
    </div>
  </a>
  <a class="card outlined-card" href="/tools/devtools/deep-links">
    <div class="card-header text-center">
      <span class="card-title">Validate deep links</span>
    </div>
  </a>
</div>

## Opt out of Flutter's default deep link handler

Starting in Flutter 3.27, Flutter's default deep link handler is enabled
automatically.
If your app uses a third-party plugin to handle deep links
(such as [`app_links`][]),
disable Flutter's default handler so the two don't conflict:

* **Android**: add
  `<meta-data android:name="flutter_deeplinking_enabled" android:value="false" />`
  inside the `.MainActivity` `<activity>` tag in
  `android/app/src/main/AndroidManifest.xml`.
* **iOS**: add `<key>FlutterDeepLinkingEnabled</key><false/>` to
  `ios/Runner/Info.plist`.

For full migration details, refer to the [deep links flag change][] guide.

## Platform behavior

Deep link delivery varies slightly depending on the platform and whether the
app is already running.
The following table summarizes how `Navigator` and `Router` respond in each
scenario:

| Platform / Scenario | Using `Navigator` | Using `Router` |
|---|---|---|
| iOS (not launched) | App receives `initialRoute` (`"/"`), followed shortly by `pushRouteInformation` (which calls `Navigator.pushNamed`). | App receives `initialRoute` (`"/"`), then handles `pushRouteInformation` via `RouteInformationParser` and `RouterDelegate.setNewRoutePath` to configure the `Navigator` with the matching `Page` list. |
| Android (not launched) | App receives `initialRoute` containing the full URI (for example, `"https://example.com/deeplink"`). | App receives `initialRoute` containing the full URI and passes it to `RouteInformationParser` and `RouterDelegate.setInitialRoutePath` (which calls `setNewRoutePath` by default) to configure the `Navigator` with the matching `Page` list. |
| iOS (launched) | `pushRouteInformation` is called (triggering `Navigator.pushNamed`). | Path is parsed from `pushRouteInformation` and the `Navigator` is configured with a new set of `Page` objects. |
| Android (launched) | `pushRouteInformation` is called (triggering `Navigator.pushNamed`). | Path is parsed from `pushRouteInformation` and the `Navigator` is configured with a new set of `Page` objects. |

{:.table .table-striped}

When you use [`Router`][] (or [`go_router`][]), your app can replace the
current set of pages when a new deep link arrives while the app is already
open.

## Learn more

To learn more about routing and platform verification, check out these
resources:

* [Navigation and routing][]: learn how `Router`, `go_router`, and `Navigator`
  work together.
* [No more broken links: Deep linking success in Flutter][]: watch the Google
  I/O 2024 session on configuring and validating Flutter deep links.
* [Verify App Links][]: review Android's Digital Asset Links verification
  requirements.
* [Supporting universal links in your app][]: review Apple's associated domains
  and `apple-app-site-association` requirements.

[`app_links`]: {{site.pub-pkg}}/app_links
[configuring the URL strategy]: /ui/navigation/url-strategies
[deep links flag change]: /release/breaking-changes/deep-links-flag-change
[`go_router`]: {{site.pub-pkg}}/go_router
[Limitations]: /ui/navigation#limitations
[Navigation and routing]: /ui/navigation
[No more broken links: Deep linking success in Flutter]: {{site.yt.watch}}?v=d7sZL6h1Elw
[`Router`]: {{site.api}}/flutter/widgets/Router-class.html
[Supporting universal links in your app]: {{site.apple-dev}}/documentation/xcode/supporting-universal-links-in-your-app
[Verify App Links]: {{site.android-dev}}/training/app-links/verify-applinks
