---
title: Supported deployment platforms
shortTitle: Supported platforms
description: The platforms that Flutter supports by platform version.
showBreadcrumbs: false
---

As of Flutter {{site.documentedFlutterVersion}},
Flutter supports deploying apps on the following combinations of
hardware architectures and operating system versions.
These combinations are called _platforms_.

Flutter categorizes platforms as follows:

* **Supported**: The platforms and versions that the Flutter team supports.
* **CI-tested**: The Flutter team tests these platforms on every commit.
* **Unsupported**: The Flutter team doesn't test or support these platforms.

Based on these categories,
Flutter supports deploying to the following platforms.

## Mobile platforms

<PlatformsGrid>
  <PlatformCard
    name="Android"
    icon="mobile"
    arch="x64, Arm32, Arm64"
    supported="24 to 37"
    ci-tested="24 to 37"
    unsupported="23 and earlier"
    deploy-to-link="/deployment/android"
  />
  <PlatformCard
    name="iOS"
    icon="mobile"
    arch="Arm64"
    supported="15 to 27"
    ci-tested="18 and 26"
    unsupported="14 and earlier"
    deploy-to-link="/deployment/ios"
  />
</PlatformsGrid>

## Desktop platforms

:::important macOS Intel (x64) deprecation
Flutter is phasing out support for Intel-based Macs.
macOS Tahoe (26) is the last release for Intel-based Macs.
macOS Golden Gate (27) requires Apple Silicon.
For details on the timeline and impact,
refer to the [macOS Intel deprecation strategy][].

[macOS Intel deprecation strategy]: {{site.main-url}}/go/macos-intel-deprecation
:::

<PlatformsGrid>
  <PlatformCard
    name="Windows"
    icon="desktop_windows"
    arch="x64, Arm64"
    supported="10, 11"
    ci-tested="10"
    unsupported="8 and earlier"
    deploy-to-link="/deployment/windows"
  />
  <PlatformCard
    name="macOS"
    icon="laptop_mac"
    arch="x64, Arm64"
    supported="Monterey (12) to Golden Gate (27)"
    ci-tested="Sequoia (15) and Tahoe (26)"
    unsupported="Big Sur (11) and earlier"
    deploy-to-link="/deployment/macos"
  />
  <PlatformCard
    name="Debian (Linux)"
    icon="computer"
    arch="x64, Arm64"
    deploy-to="Linux"
    supported="10 to 13"
    ci-tested="12"
    unsupported="9 and earlier"
    deploy-to-link="/deployment/linux"
  />
  <PlatformCard
    name="Ubuntu (Linux)"
    icon="computer"
    arch="x64, Arm64"
    deploy-to="Linux"
    supported="20.04 LTS to 24.04 LTS"
    ci-tested="22.04 LTS"
    unsupported="25.10 and earlier non-LTS"
    deploy-to-link="/deployment/linux"
  />
</PlatformsGrid>

## Web platforms

:::version-note
In Flutter 3.50 and later,
apps built with `--wasm` use WebAssembly in
Firefox and WebKit-based browsers (Safari and all browsers on iOS)
only if you [enable them in your app's `wasmAllowList`][wasm-compatibility].
:::

<PlatformsGrid>
  <PlatformCard
    name="Chrome"
    icon="language"
    arch="JavaScript, WebAssembly"
    deploy-to="web"
    supported="[Latest 2](https://chromereleases.googleblog.com/search/label/Stable%20updates)"
    ci-tested="145"
    unsupported="95 and earlier"
    deploy-to-link="/deployment/web"
  />
  <PlatformCard
    name="Firefox"
    icon="language"
    arch="JavaScript, WebAssembly (147+ with opt-in)"
    deploy-to="web"
    supported="[Latest 2](https://www.mozilla.org/en-US/firefox/releases/)"
    ci-tested="148"
    unsupported="98 and earlier"
    deploy-to-link="/deployment/web"
  />
  <PlatformCard
    name="Safari"
    icon="language"
    arch="JavaScript, WebAssembly (26.2+ with opt-in)"
    deploy-to="web"
    supported="15.6 and newer"
    ci-tested="26"
    unsupported="15.5 and earlier"
    deploy-to-link="/deployment/web"
  />
  <PlatformCard
    name="Edge"
    icon="language"
    arch="JavaScript, WebAssembly"
    deploy-to="web"
    supported="[Latest 2](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-relnote-stable-channel)"
    ci-tested="145"
    unsupported="95 and earlier"
    deploy-to-link="/deployment/web"
  />
</PlatformsGrid>

[wasm-compatibility]: /platform-integration/web/wasm#learn-more-about-browser-compatibility

## Previous Flutter versions

To learn about support for previous versions of Flutter,
consult the following resources:

*   [Flutter SDK release notes][].
    Find breaking changes and support updates listed by release.
*   [Supported platforms page history][supported-platforms-history].
    To find historical support matrices,
    view previous versions of this page.

[Flutter SDK release notes]: /release/release-notes
[supported-platforms-history]: {{site.repo.this}}/commits/main/sites/docs/src/content/reference/supported-platforms.md
