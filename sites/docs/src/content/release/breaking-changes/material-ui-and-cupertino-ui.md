---
title: Migrate to standalone material_ui and cupertino_ui packages
description: >-
  The Material and Cupertino design libraries are now available as
  standalone packages, decoupling design systems from the Flutter SDK.
---

{% render "docs/breaking-changes.md" %}

## Summary

The Material and Cupertino design libraries are now available as
standalone packages: [`package:material_ui`][] and [`package:cupertino_ui`][].
Starting in Flutter 3.47, developers could opt in to these packages ahead of
the formal deprecation of the in-framework design libraries in Flutter 3.50.

## Background

Historically, Flutter's Material (`package:flutter/material.dart`)
and Cupertino (`package:flutter/cupertino.dart`) widget libraries
were bundled directly inside the core Flutter SDK.
While this made it easy to get started with pixel-perfect widgets,
bundling design systems inside the core framework presented several challenges:

* Widget updates, bug fixes, and new components were tied to
  quarterly Flutter SDK releases.
* Contributions and iteration on design libraries moved slower
  than standalone Dart packages.
* Applications couldn't update design libraries independently of
  the engine and framework.

To resolve these challenges, the design systems are now decoupled
from the core framework.
Starting in Flutter 3.47, version 1.0 of the standalone
`material_ui` and `cupertino_ui` packages is published on `pub.dev`.

Decoupling the design systems provides several benefits:

* **Independent release cycles**:
  The packages can ship bug fixes, improvements, and new components
  on their own release schedules (planned for weekly releases),
  without requiring a full Flutter SDK upgrade.
* **Faster contributions**:
  Community members can contribute directly to the libraries in the
  [`flutter/packages`][] repository.
* **Style-neutral core**:
  Decoupling lays the groundwork for a style-neutral Flutter core widget
  catalog, making it easier to build and maintain custom design systems.

Contributions to Material and Cupertino packages inside the core SDK
were frozen starting in Flutter 3.44.
The initial 1.0.0 versions of `package:material_ui` and `package:cupertino_ui`
match the frozen framework code to provide a seamless transition.
Future releases of the packages will use semantic versioning for major, minor,
and patch updates.
The in-framework design libraries are formally deprecated in Flutter 3.50.

## Migration guide

To migrate your project from the in-framework design libraries to the
standalone packages, you can use the automated `dart fix` tool
or perform the migration manually.

### Automated migration with dart fix

The quickest way to migrate is using the `migrate_design_widgets` fix rule
with `dart fix`:

```console
$ dart fix --apply --code=migrate_design_widgets
```

This command automatically updates your imports from
`package:flutter/material.dart` and `package:flutter/cupertino.dart`
to the corresponding standalone package imports.

:::note
If `dart fix` doesn't automatically add the new packages to your
`pubspec.yaml` dependencies, manually add them by running
`flutter pub add material_ui` or `flutter pub add cupertino_ui` as needed.
:::

Run `dart fix` once more to ensure all other automated migrations are applied,
and lint warnings addressed, such as import sorting.

#### Resolve ambiguous imports

`dart fix` adds the standalone package imports,
but it doesn't remove existing imports of
`package:flutter_localizations/flutter_localizations.dart`.
Because `flutter_localizations` still exports its own deprecated
`GlobalMaterialLocalizations` and `GlobalCupertinoLocalizations` classes,
importing it alongside `material_ui` or `cupertino_ui` causes an
`ambiguous_import` error wherever you reference them.

To fix the error, remove the `flutter_localizations` import from
files that no longer need it.
If a file still uses `GlobalWidgetsLocalizations`
(which only `flutter_localizations` exports),
restrict the import with `show`:

```dart
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
```

### Manual migration

To migrate manually, follow these steps:

1.  Add the standalone packages to your `pubspec.yaml` dependencies:

    ```console
    $ flutter pub add material_ui
    $ flutter pub add cupertino_ui
    ```

1.  Update the imports in your Dart files to reference the new packages.

    Code before migration:

    ```dart
    import 'package:flutter/cupertino.dart';
    import 'package:flutter/material.dart';
    ```

    Code after migration:

    ```dart
    import 'package:cupertino_ui/cupertino_ui.dart';
    import 'package:material_ui/material_ui.dart';
    ```

### Compatibility bridge

During the ecosystem transition, your application might depend on
third-party packages that still import the legacy in-framework libraries
(`package:flutter/material.dart` or `package:flutter/cupertino.dart`).

To allow your application to migrate to the standalone packages immediately
without waiting for all dependencies to update, `material_ui` and
`cupertino_ui` provide compatibility bridge utilities.
Wrap your app using `MaterialUiCompatibilityBridge` inside
`MaterialApp.builder`:

```dart
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6750A4),
        ),
      ),
      builder: (BuildContext context, Widget? child) {
        // ignore: deprecated_member_use
        return MaterialUiCompatibilityBridge(child: child!);
      },
      home: const HomeScreen(),
    );
  }
}
```

:::note
`MaterialUiCompatibilityBridge` and `CupertinoUiCompatibilityBridge`
are temporary migration tools, so they're deprecated by design and
trigger `deprecated_member_use` warnings.
Ignore the warning with `// ignore: deprecated_member_use` while you
need the bridge, then remove it once your dependencies migrate to the
standalone packages.
:::

#### Bridge capabilities and limitations

`MaterialUiCompatibilityBridge` injects theme and localization data
downward into the widget tree.
This allows unmigrated child widgets and dependencies that read design state
from context
(such as `Theme.of(context)` or `MaterialLocalizations.of(context)`)
to continue functioning properly.

##### API-signature coupling

The compatibility bridge cannot resolve type mismatches
when a dependency exposes, accepts, or returns in-framework SDK types
in its public API signatures (such as passing a `FloatingActionButtonLocation`,
`ColorScheme`, or `TextTheme` as a parameter or callback return value).
Because Dart enforces static typing across distinct package imports,
values from `package:flutter/material.dart` cannot be assigned to parameters
expecting types from `package:material_ui`.
Dependencies with API-signature coupling must be migrated to the standalone
package before your application can pass modern types to them.

##### Missing ancestor widgets

The bridge also doesn't provide the ancestor widgets that
some unmigrated widgets look up in the tree.
After you migrate, your app's `Material`, `Scaffold`, and `ScaffoldMessenger`
come from `package:material_ui`, not `package:flutter/material.dart`.
Because Dart treats them as distinct classes, unmigrated widgets can't look up
these ancestors:

* `Material`: required by unmigrated widgets such as `InkWell`,
  `InkResponse`, `ListTile`, and `TextField`.
* `Scaffold`: required by unmigrated code that calls `Scaffold.of`.
* `ScaffoldMessenger`: required by unmigrated code that calls
  `ScaffoldMessenger.of`.

For example, a dependency that builds an `InkWell` from
`package:flutter/material.dart` fails in debug mode with a
"No Material widget found" error, even with the bridge in place.

To work around a missing `Material` ancestor, wrap the unmigrated widget
in a transparent `Material` from `package:flutter/material.dart`:

```dart
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:material_ui/material_ui.dart';
import 'package:some_legacy_package/some_legacy_package.dart';

// ...
legacy.Material(
  type: legacy.MaterialType.transparency,
  child: LegacyPackageWidget(),
)
```

Wrap each unmigrated widget individually, rather than wrapping your whole app.
Unmigrated widgets draw their ink effects on the nearest
`Material` from `package:flutter/material.dart`.
If that `Material` sits above your app, opaque surfaces between it and
the widget, such as a `Scaffold` background, cover those effects.

There isn't a drop-in workaround for `Scaffold.of` or `ScaffoldMessenger.of`.
Wrapping the widget in a legacy `Scaffold` creates a separate scaffold
instead of connecting to your app's `Scaffold`.
It also doesn't provide a `ScaffoldMessenger`,
so `ScaffoldMessenger.of` still fails.
Wrapping the widget in a legacy `ScaffoldMessenger` doesn't help either,
because it can only show snack bars and banners on
legacy `Scaffold` widgets, not on your app's `material_ui` `Scaffold`.
Instead, upgrade to a version of the dependency that
uses `package:material_ui`.

:::warning
Test your migrated screens in debug mode.
Most missing-ancestor checks, such as "No Material widget found" and
"No ScaffoldMessenger widget found", are debug assertions that release builds
skip.
In release builds, an affected widget often doesn't fail until a user
interacts with it, throwing a generic
"Null check operator used on a null value" error on tap.
:::

### Decoupled localizations

As part of this transition, `flutter_localizations` is unbundled
for design components.
Localization delegates and translated strings for Material and Cupertino
widgets now reside directly in `package:material_ui` and
`package:cupertino_ui`.

Code before migration:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

// ...
MaterialApp(
  localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
    GlobalCupertinoLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ],
  // ...
);
```

Code after migration:

```dart
import 'package:material_ui/material_ui.dart';

// ...
MaterialApp(
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  // ...
);
```

Setting `localizationsDelegates` to `GlobalMaterialLocalizations.delegates`
automatically includes the Cupertino and Widgets delegates as well,
simplifying localization setup.

#### Localizations for CupertinoApp

If your app is built on `CupertinoApp` and only uses Cupertino widgets,
use `GlobalCupertinoLocalizations.delegates` from `package:cupertino_ui`,
which includes the Cupertino and Widgets delegates.

If your `CupertinoApp` also uses Material widgets from
`package:material_ui`, use `GlobalMaterialLocalizations.delegates` instead.
`GlobalCupertinoLocalizations.delegates` doesn't include a
`MaterialLocalizations` delegate, and unlike `MaterialApp`,
`CupertinoApp` doesn't add a default one.
Without it, Material widgets fail with a
"No MaterialLocalizations found" error.

```dart
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

// ...
CupertinoApp(
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  // ...
);
```

#### Apps that use gen-l10n

Starting in Flutter 3.50.2 ([PR 194500][]), `flutter gen-l10n` checks
your `pubspec.yaml` dependencies and generates
`AppLocalizations.localizationsDelegates` using `material_ui` or
`cupertino_ui` automatically.
After migrating your dependencies, re-run `flutter gen-l10n` (or
`flutter pub get`) to regenerate `app_localizations.dart`.

In Flutter 3.50.0 and 3.50.1, `flutter gen-l10n` still imports
`package:flutter_localizations/flutter_localizations.dart` and builds
`AppLocalizations.localizationsDelegates` with the deprecated delegates
([Issue 191072][]).
In apps using `material_ui` or `cupertino_ui`, this causes
`deprecated_member_use` warnings on the generated file.
Non-English locales also fail at runtime if you use
`AppLocalizations.localizationsDelegates`, because `MaterialApp` and
`CupertinoApp` fall back to English-only default delegates.

Upgrade to Flutter 3.50.2 or later to resolve both issues.
If you can't upgrade right away, you can work around them in
Flutter 3.50.0 and 3.50.1:

1.  Instead of `AppLocalizations.localizationsDelegates`,
    build the delegate list from `AppLocalizations.delegate` and
    `GlobalMaterialLocalizations.delegates` (or
    `GlobalCupertinoLocalizations.delegates` for a Cupertino-only app):

    ```dart
    import 'package:material_ui/material_ui.dart';

    import 'l10n/app_localizations.dart';

    // ...
    MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      // ...
    );
    ```

1.  Add a `header` to `l10n.yaml` and re-run `flutter gen-l10n` to
    ignore the deprecation warnings in the generated files:

    ```yaml title="l10n.yaml"
    header: '// ignore_for_file: deprecated_member_use'
    ```

    Remove this header once you upgrade to Flutter 3.50.2 or later.

### Guidance for package authors

If you maintain an open source package or plugin in the Flutter ecosystem,
migrating to `package:material_ui` or `package:cupertino_ui` introduces
a breaking change for consumers who haven't updated their dependencies.
While the symbols and class names remain the same,
they are technically referenced from an entirely new library.
Treat this migration as a major version bump for your package.

In your changelog, point developers who haven't migrated yet to
[Using migrated dependencies in an unmigrated app][].

### Using migrated dependencies in an unmigrated app

If your app still uses `package:flutter/material.dart` and you upgrade a
dependency to a version that uses `package:material_ui`,
the dependency's widgets can't find the `MaterialLocalizations`, `Theme`,
or ancestor widgets your app provides.
The two libraries define separate Dart classes, and
`MaterialUiCompatibilityBridge` only works in a migrated app,
so it doesn't help in this direction.

You might run into the following issues:

* **Missing localizations**:
  any `material_ui` widget or function (such as `showDialog`) that calls
  `MaterialLocalizations.of` fails.
  Debug builds report a "No MaterialLocalizations found" error.
  Release builds skip that check and throw a generic
  "Null check operator used on a null value" error instead.
* **Default theme**:
  `material_ui` widgets ignore your app's theme and fall back to the
  default light Material 3 theme instead.
  No error is reported, so colors, shapes, and text styles can quietly
  clash with your app (especially in dark mode).
* **Missing ancestor widgets**:
  inline `material_ui` widgets such as `InkWell`, `ListTile`, and `TextField`
  can't find a `Material` ancestor, and calls to `Scaffold.of` or
  `ScaffoldMessenger.of` can't find the legacy `Scaffold` or
  `ScaffoldMessenger` in your app.

If a dependency only shows its UI conditionally
(such as an update prompt or error dialog),
these failures are easy to miss during testing.

To fix this completely, [migrate your app](#migration-guide),
or stay on the dependency's previous major version until you're ready.
If you need to upgrade the dependency before migrating your app,
you can prevent the localization crash by adding `material_ui`'s
localization delegates to your `MaterialApp`.
Add `material_ui` with `flutter pub add material_ui`,
then import it with a prefix to avoid conflicts with
`package:flutter/material.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:material_ui/material_ui.dart' as material_ui;

// ...
MaterialApp(
  localizationsDelegates: [
    // List the delegates your app already uses first.
    ...material_ui.GlobalMaterialLocalizations.delegates,
  ],
  // ...
);
```

This workaround only prevents the localization crash.
Widgets from the migrated dependency still use the default `material_ui` theme,
and widgets that look up a `Material`, `Scaffold`, or `ScaffoldMessenger`
ancestor still fail until you migrate your app.

If your app uses `CupertinoApp` from `package:flutter/cupertino.dart`
and a dependency migrates to `package:cupertino_ui`,
the same mismatch applies to `CupertinoLocalizations` and `CupertinoTheme`.
Use `GlobalCupertinoLocalizations.delegates` from `package:cupertino_ui`
as the equivalent localization workaround.

## Timeline

Landed in version: 3.49.0-1.0.pre-295<br>
In stable release: 3.50

## References

Package documentation:

* [`package:material_ui`][]
* [`package:cupertino_ui`][]

Relevant issues:

* [Issue 191448][]
* [Issue 191072][]

Relevant PRs:

* [PR 192957][]
* [PR 194500][]

Relevant blog posts and announcements:

* [What's new in Flutter 3.47][]
* [Flutter's Material and Cupertino code freeze][]

Related changes in `package:material_ui`:

* [Added enabled to DropdownButtonFormField and made onChanged optional][]

[Added enabled to DropdownButtonFormField and made onChanged optional]: /release/breaking-changes/dropdownbuttonformfield-enabled-parameter
[`flutter/packages`]: {{site.repo.packages}}
[Issue 191448]: {{site.repo.flutter}}/issues/191448
[Issue 191072]: {{site.repo.flutter}}/issues/191072
[PR 192957]: {{site.repo.flutter}}/pull/192957
[PR 194500]: {{site.repo.flutter}}/pull/194500
[`package:cupertino_ui`]: {{site.pub-pkg}}/cupertino_ui
[`package:material_ui`]: {{site.pub-pkg}}/material_ui
[Using migrated dependencies in an unmigrated app]: #using-migrated-dependencies-in-an-unmigrated-app
[Flutter's Material and Cupertino code freeze]: {{site.main-url}}/blog/flutters-material-and-cupertino-code-freeze
[What's new in Flutter 3.47]: {{site.main-url}}/blog/whats-new-in-flutter-3-47
