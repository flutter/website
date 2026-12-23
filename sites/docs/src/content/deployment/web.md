---
title: Build and release a web app
description: How to prepare for and release a web app.
shortTitle: Web
---

During a typical development cycle,
you test an app using `flutter run -d chrome`
(for example) at the command line.
This builds a _debug_ version of your app.

This page helps you prepare a _release_ version
of your app and covers the following topics:

* [Build the app for release](#building-the-app-for-release)
* [Web content hashing and HTTP caching](#web-content-hashing)
* [Deploy WebAssembly in production](#deploy-webassembly-in-production)
* [Deploy to the web](#deploying-to-the-web)
* [Deploy to Firebase Hosting](#deploying-to-firebase-hosting)
* [Handle images on the web](#handling-images-on-the-web)
* [Minification](#minification)
* [Mobile browser viewport and SafeArea](#mobile-browser-viewport-and-safearea)
* [Embed a Flutter app into an HTML page][embed-html]

[embed-html]: #embedding-a-flutter-app-into-an-html-page

## Build the app for release {:#building-the-app-for-release}

Build the app for deployment using the `flutter build web` command.

```console
flutter build web
```

To build your application with WebAssembly (Wasm), pass the `--wasm` flag:

```console
flutter build web --wasm
```

This
generates the app, including the assets, and places the files into the
`/build/web` directory of the project.

To validate the release build of your app,
launch a web server (for example,
`python -m http.server 8000`,
or by using the [dhttpd][] package),
and open the /build/web directory. Navigate to
`localhost:8000` in your browser
(given the python SimpleHTTPServer example)
to view the release version of your app.

## Additional build flags

Pass `--release` (default), `--profile`, or `--debug` to `flutter build web`
depending on whether you are deploying to production, profiling in Chrome
DevTools, or testing with assertions:

| Build mode | WebAssembly (`--wasm`) | JavaScript (default) | Purpose |
| :--- | :--- | :--- | :--- |
| `--release` (default) | `-O2` (minified, stripped symbols) | `-O4` (minified) | Production deployment |
| `--profile` | `-O2 --no-strip-wasm` (readable function and type names) | `-O4` (unminified symbols) | Performance and memory profiling |
| `--debug` | `-O0` (assertions enabled) | `-O1` (assertions enabled) | Development testing |

{:.table .table-striped}

To override the default compiler optimization level, pass
`--optimization-level=LEVEL` (`-O0` through `-O4` for `dart2wasm`; `-O1`
through `-O4` for `dart2js`).
For `dart2wasm` optimization details,
refer to [Dart WebAssembly compilation][dart-wasm].

### Source maps

To generate source maps for symbolication in crash reporting services,
pass the `--source-maps` flag:

```console
flutter build web --source-maps
```

Generating source maps creates separate `.js.map` or `.wasm.map` files
(or both, depending on your build target) in the `build/web` directory
without adding binary overhead to the compiled output.

:::warning Exclude source maps from public hosting
By default, standard web deployment tools upload all files in `build/web/`.
If source maps are deployed publicly, browser DevTools will
automatically download them, exposing un-minified symbol names,
class hierarchies, and local file paths.

Upload `.map` files to your private error-monitoring service
(such as Sentry or Datadog) during CI/CD, and exclude `*.map` files
from public web hosting (for example, using `"ignore": ["**/*.map"]`
in `firebase.json` or stripping them prior to deployment).
:::

### Web content hashing (--web-content-hash) {:#web-content-hashing}

:::version-note
Web content hashing (`--web-content-hash`) requires Flutter 3.50 or later.
:::

To enable automatic content-based cache busting across deployments, pass
`--web-content-hash` to `flutter build web`:

```console
flutter build web --wasm --web-content-hash
```

When you pass `--web-content-hash`, Flutter inserts an eight-character
truncated SHA-256 content hash (`HASH`) before the file extension of compiled
entrypoints and every file under `build/web/assets/**`.
For example, `main.dart.js` becomes `main.dart.HASH.js`, `logo.png` becomes
`logo.HASH.png`, and the extensionless `NOTICES` file becomes `NOTICES.HASH`.
The flag works with release, profile, and debug builds,
and with both JavaScript-only and `--wasm` builds.

Flutter records the hashed entrypoint and asset manifest filenames in the
`_flutter.buildConfig` object.
Flutter writes this object to `flutter_bootstrap.js`, and also to `index.html`
when `index.html` inlines
`{% raw %}{{flutter_bootstrap_js}}{% endraw %}` or
`{% raw %}{{flutter_build_config}}{% endraw %}`.
The hashed asset manifests then map each asset key to its hashed filename,
so `rootBundle`, `Image.asset`, and fonts resolve hashed assets automatically.

| Artifact group | Files in `build/web` | Recommended `Cache-Control` |
| :--- | :--- | :--- |
| **Hashed immutable files** | `main.dart.HASH.js`, `main.dart.HASH.wasm`, `main.dart.HASH.mjs`, their `.js.map` and `.mjs.map` source maps (if you host them), and all files under `assets/**` (including `AssetManifest.HASH.bin`, `AssetManifest.bin.HASH.json`, `FontManifest.HASH.json`, `NOTICES.HASH`, fonts, images, `shaders/**`, and `packages/**`) | `public, max-age=31536000, immutable` |
| **Unhashed bootstrap and root files** | `index.html`, `flutter_bootstrap.js`, `flutter.js`, `flutter.js.map`, `manifest.json`, `version.json`, `favicon.png`, `icons/**`, other files copied from `web/` (such as `404.html`), `flutter_service_worker.js`, `precache_manifest.json`, `canvaskit/**`, and `main.dart.wasm.map` (with `--source-maps`) | `no-cache` (or `max-age=0, must-revalidate`) |

{:.table .table-striped}

By default, the app loads CanvasKit and Skwasm (`canvaskit.wasm`, `skwasm.wasm`,
and related files) from the `www.gstatic.com` CDN under a URL that is versioned
by the Flutter engine revision.
Flutter still copies an unhashed `canvaskit/` directory into `build/web`,
which the app uses only when you build with `--no-web-resources-cdn`.
Because those files keep the same names across Flutter upgrades,
don't serve your own copy of `canvaskit/**` with `immutable` caching.

:::important
When you build with `--web-content-hash`, Flutter renames files under
`build/web/assets/` on disk.
Code that references them by a fixed URL, such as `assets/...` paths in
`index.html`, CSS, or a JavaScript `fetch()` call, receives a `404 Not Found`
status code.
Load assets through `rootBundle` or the asset APIs instead.
:::

Running `flutter build web --web-content-hash` fails with an error in any of
the following cases:

* The `web/index.html` file or a custom `web/flutter_bootstrap.js` file
  references `main.dart.js` or calls the deprecated `loadEntrypoint()` method.
* The `web/index.html` file neither loads nor inlines `flutter_bootstrap.js`.
* A custom `web/flutter_bootstrap.js` file omits the
  `{% raw %}{{flutter_build_config}}{% endraw %}` token.

To migrate an older project, run `flutter create . --platforms web`
or follow [Flutter web app initialization][web-init-bootstrapping].

For a complete `firebase.json` example, refer to the [Web FAQ][web-faq-caching].

:::note
`--web-content-hash` does not yet support deferred imports (`deferred as`) in
either JavaScript (`dart2js`) or WebAssembly (`dart2wasm` /
`--enable-wasm-deferred-loading`) builds.
:::

#### Overlay deployments for active browser tabs

When you deploy a new release (`N`), users with an already-open browser tab
running the previous release (`N-1`) might lazily fetch an asset, font, or
image whose filename carries release `N-1`'s content hash.

To avoid mid-session `404` errors during rollouts, use an **overlay
deployment** strategy:

* Retain at least the previous release's (`N-1`) hashed `main.dart.*` and
  `assets/**` files in your CDN or storage bucket alongside release `N`'s
  hashed files (or prune old hashes after a 24–72 hour grace window).
* Update `index.html` and `flutter_bootstrap.js` atomically last.
* Exclude `/assets/**`, `/canvaskit/**`, `/icons/**`, and `/main.dart.*` from
  single-page application (SPA) `/index.html` catch-all rewrites so missing
  assets return a genuine `404` instead of `200 text/html`.

#### Custom service workers (`precache_manifest.json`)

When `--web-content-hash` is enabled, `flutter build web` writes a bill of
materials to `build/web/precache_manifest.json`:

```json title="build/web/precache_manifest.json"
{
  "version": 1,
  "entries": [
    {
      "url": "flutter_bootstrap.js",
      "hash": "a1b2c3d4",
      "size": 10432,
      "urlHashed": false
    },
    {
      "url": "main.dart.f215ce97.wasm",
      "hash": "f215ce97",
      "size": 1842104,
      "urlHashed": true
    }
  ]
}
```

Custom PWA service workers or [Workbox][] pipelines can consume
`precache_manifest.json` directly (passing `revision: entry.urlHashed ? null : entry.hash`
so URL-hashed files aren't double-cached with query parameters).

Each `url` value is a path relative to `build/web`, without a leading `/` or
`--base-href` prefix, and the manifest sorts entries by `url`.
The manifest omits dotfiles, `flutter_service_worker.js`, source maps
(`*.map`), `*.symbols` files, and `*.info.json` files.
When you build with `--no-web-resources-cdn`, the manifest includes
`canvaskit/**` files with `"urlHashed": false`; otherwise, it omits them.

<FragmentTarget id="opting-in-to-webassembly" />

## Deploy WebAssembly in production {:#deploy-webassembly-in-production}

Running `flutter build web --wasm` produces a dual-target release bundle
in `build/web`:

* **WebAssembly target (`dart2wasm`)**:
  Emits `main.dart.wasm` and its JS runtime module `main.dart.mjs`,
  paired with Flutter's WebAssembly rendering engine.
* **JavaScript fallback (`dart2js`)**:
  Emits `main.dart.js` for browsers without the required Wasm features.

At startup, `flutter_bootstrap.js` probes the browser's WebAssembly capabilities
and automatically falls back to `main.dart.js` when a browser doesn't support
the required Wasm features or isn't enabled in `wasmAllowList`.
For browser compatibility details,
refer to [Support for WebAssembly (Wasm)][Wasm support].
For `dart2wasm` compiler flags and generic Wasm server configuration,
refer to [Dart WebAssembly compilation][dart-wasm] and
[Serve WebAssembly in production][dart-wasm-serving].

### Configure server headers and compression {:#server-headers-and-compression}

Configure the production web server or CDN with the following headers and
compression settings:

* **Cross-origin isolation for multi-threaded rendering**:
  Return `Cross-Origin-Opener-Policy: same-origin` and
  `Cross-Origin-Embedder-Policy: credentialless` (Chromium and Firefox) or
  `require-corp` (all browsers, including Safari) on the document response to
  enable `SharedArrayBuffer` and multi-threaded WebAssembly rendering.
  Safari doesn't support `credentialless`, so use `require-corp` instead.
  Without cross-origin isolation,
  Flutter's WebAssembly build falls back to single-threaded rendering
  on supported browsers. If your host can't set these headers, refer to
  [the Flutter embedding guide][skwasm-without-isolation].
  For details, refer to the [COOP and COEP guide on web.dev][coep].
* **Wasm MIME type and static pre-compression**:
  Serve all `.wasm` files (both `main.dart.wasm` and self-hosted engine
  binaries) with `Content-Type: application/wasm`, and pre-compress `.wasm`,
  `.mjs`, `.js`, fonts, and `assets/**` manifests with Brotli (`br`) and Gzip
  (`gzip`).
  For streaming compilation and compression details, refer to
  [Serve WebAssembly in production][dart-wasm-serving].

### Reduce cold-start latency {:#reduce-cold-start-latency}

To shorten time-to-first-frame on cold cache loads:

* **Inline the bootstrap script**:
  Replace the external `<script src="flutter_bootstrap.js" async></script>` tag
  in `web/index.html` with an inline `<script>` containing
  `{% raw %}{{flutter_bootstrap_js}}{% endraw %}`.
  Inlining eliminates an extra network round-trip before the browser begins
  downloading `main.dart.wasm` and the rendering engine.
  For template syntax details,
  refer to [Bootstrap the app][web-init-bootstrapping].
* **Trim initial bundle weight**:
  Release builds enable font icon tree shaking automatically
  (pass `--no-tree-shake-icons` only when debugging dynamic icon code points).
  To split large features into on-demand `.wasm` chunks,
  build with the `--enable-wasm-deferred-loading` flag.
  Keep in mind that `--enable-wasm-deferred-loading` is incompatible with
  `--web-content-hash`.
* **Render an HTML loading shell**:
  Include lightweight HTML and CSS inside `web/index.html`
  (or update DOM state from the `onEntrypointLoaded` callback in
  `flutter_bootstrap.js`) so your app's users receive visual feedback while the
  engine initializes.

### Serve assets from a CDN or self-hosted origin {:#multi-asset-and-cdn-loading}

Customize where engine binaries, compiled modules, and assets load from to
match the hosting architecture and privacy requirements:

* **Self-host engine binaries and fallback fonts**:
  Pass `--no-web-resources-cdn` to bundle Flutter's rendering engine files
  directly into `build/web/canvaskit/` instead of fetching them from
  `gstatic.com` at runtime.
  When you build with the `--web-content-hash` flag, bundled files under
  `canvaskit/**` remain unhashed and require revalidating cache headers.
* **Serve static assets from a dedicated CDN**:
  Configure the `assetBase` and `entrypointBaseUrl` options in
  `_flutter.loader.load({ config: ... })` (and `canvasKitBaseUrl` when
  self-hosting engine binaries on a CDN).
  To inject a CDN prefix into `web/index.html` at build time, reference the
  `$FLUTTER_STATIC_ASSETS_URL` placeholder in `web/index.html` and pass
  `--static-assets-url=https://cdn.example.com/` (including the trailing `/`)
  to `flutter build web`.
  When you build with the `--enable-wasm-deferred-loading` flag and custom asset
  routing, provide a `wasmDeferredModulesLoader` callback to fetch deferred
  `.wasm` modules from the CDN.
  For configuration details,
  refer to [Customize the Flutter loader][web-init-loader].

## Deploy to the web {:#deploying-to-the-web}

When you are ready to deploy your app,
upload the release bundle
to Firebase, the cloud, or a similar service.
Here are a few possibilities, but there are
many others:

* [Firebase Hosting][]
* [GitHub Pages][]
* [Google Cloud Hosting][]

## Deploy to Firebase Hosting {:#deploying-to-firebase-hosting}

You can use the Firebase CLI to deploy your Flutter web app to Firebase Hosting.

### Before you begin

To get started, [install or update][install-firebase-cli] the Firebase CLI:

```console
npm install -g firebase-tools
```

<FragmentTarget id="initialize-firebase" />

### Initialize and deploy

1.  In the root directory of your Flutter project,
    run the initialization command:

    ```console
    firebase init hosting
    ```

1.  Follow the CLI prompts:

    * Select an existing Firebase project or create a new project.
    * When asked `What do you want to use as your public directory?`,
      enter `build/web`.
    * Choose whether to configure the site as a single-page application
      (rewriting all URLs to `/index.html`).
    * Choose whether to set up automatic builds and deploys with GitHub.
    * If `build/web/index.html` already exists,
      answer `no` when asked whether to overwrite it.

1.  Build your web app for release:

    ```console
    flutter build web
    ```

    :::tip
    To run `flutter build web` automatically whenever you deploy,
    add `"predeploy": ["flutter build web"]` to the `"hosting"` section
    of your `firebase.json` file.
    For recommended `Cache-Control` headers and
    single-page application rewrite rules in `firebase.json`,
    check out the [Web FAQ][web-faq-caching].
    :::

1.  Deploy the release bundle to Firebase Hosting:

    ```console
    firebase deploy
    ```

To learn more, visit the official [Firebase Hosting][] documentation.

## Handle images on the web {:#handling-images-on-the-web}

The web supports the standard `Image` widget to display images.
By design, web browsers run untrusted code without harming the host computer.
This limits what you can do with images compared to mobile and desktop platforms.

To learn more, refer to [Displaying images on the web][].

## Minification

To improve app start-up the compiler reduces the size of the compiled code by
removing unused code (known as _tree shaking_), and by renaming code symbols to
shorter strings (e.g. by renaming `AlignmentGeometryTween` to something like
`ab`). Which of these two optimizations are applied depends on the build mode:

| Type of web app build | Code minified? | Tree shaking performed? |
|-----------------------|----------------|-------------------------|
| debug                 | No             | No                      |
| profile               | No             | Yes                     |
| release               | Yes            | Yes                     |

{:.table .table-striped}

## Mobile browser viewport and SafeArea {:#mobile-browser-viewport-and-safearea}

:::version-note
Support for `viewport-fit=cover` `SafeArea` insets and URL percent-encoding
preservation in browser history requires Flutter 3.50 or later.
:::

On mobile browsers (such as iOS Safari and Android Chrome) with display cutouts,
notches, or home indicators, Flutter web defaults to rendering within the
browser's safe area (`viewport-fit=contain`).

To render edge-to-edge across the entire screen and populate Flutter's
[`SafeArea`][] and [`MediaQuery.paddingOf`][] with the browser's CSS
`env(safe-area-inset-*)` insets, add a `<meta name="viewport">` tag with
`viewport-fit=cover` inside the `<head>` of your `web/index.html` file (included
as a commented-out option in newly created `web/index.html` templates):

```html title="web/index.html"
<meta name="viewport" content="width=device-width, initial-scale=1.0, viewport-fit=cover">
```

:::note
If an existing web app already includes `viewport-fit=cover` in
`web/index.html`, Flutter 3.50 and later honors it instead of stripping it,
which causes the app to render behind device cutouts unless UI controls are
wrapped in a [`SafeArea`][] widget. For migration details, refer to the
[`viewport-fit=cover` SafeArea breaking change guide][viewport-fit-breaking].
:::

### URL percent-encoding in browser history

In Flutter 3.50 and later, route strings passed to
`SystemNavigator.routeInformationUpdated` preserve percent-encoded sequences
(such as `%2F`, `%26`, `%23`, and `%20`) when written to the browser's URL bar
and history, rather than decoding them using `Uri.decodeComponent`.

## Embed a Flutter app into an HTML page {:#embedding-a-flutter-app-into-an-html-page}

To embed Flutter into an existing web page,
refer to [Add Flutter to any web application][Embedding Flutter web].

[Embedding Flutter web]: /platform-integration/web/embedding-flutter-web

[coep]: https://web.dev/articles/coop-coep
[skwasm-without-isolation]: /platform-integration/web/embedding-flutter-web#coexist-with-third-party-scripts
[dart-wasm]: {{site.dart-site}}/web/wasm
[dart-wasm-serving]: {{site.dart-site}}/web/deployment#serving-wasm-in-production
[dhttpd]: {{site.pub}}/packages/dhttpd
[Displaying images on the web]: /platform-integration/web/web-images
[Firebase Hosting]: {{site.firebase}}/docs/hosting
[install-firebase-cli]: {{site.firebase}}/docs/cli#install_the_firebase_cli
[GitHub Pages]: https://pages.github.com/
[give us feedback]: {{site.repo.flutter}}/issues/new?title=%5Bweb%5D:+%3Cdescribe+issue+here%3E&labels=%E2%98%B8+platform-web&body=Describe+your+issue+and+include+the+command+you%27re+running,+flutter_web%20version,+browser+version
[Google Cloud Hosting]: https://cloud.google.com/solutions/web-hosting
[`MediaQuery.paddingOf`]: {{site.api}}/flutter/widgets/MediaQuery/paddingOf.html
[`SafeArea`]: {{site.api}}/flutter/widgets/SafeArea-class.html
[viewport-fit-breaking]: /release/breaking-changes/viewport-fit-cover-safe-area
[Wasm support]: /platform-integration/web/wasm
[web-faq-caching]: /platform-integration/web/faq#how-do-i-configure-my-cache-headers
[web-init-bootstrapping]: /platform-integration/web/initialization#bootstrapping
[web-init-loader]: /platform-integration/web/initialization#customize-the-flutter-loader
[Workbox]: https://github.com/GoogleChrome/workbox
