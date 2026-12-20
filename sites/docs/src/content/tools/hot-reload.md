---
title: Hot reload
description: Speed up development using Flutter's hot reload feature.
---

<?code-excerpt path-base="tools"?>

Flutter's hot reload feature helps you quickly and
easily experiment, build UIs, add features, and fix bugs.
Hot reload works by injecting updated source code files
into the [Dart runtime][].
After the Dart runtime updates classes with the new versions of fields and functions,
the Flutter framework automatically rebuilds the widget tree,
allowing you to quickly view the effects of your changes.

![Hot reload GIF](/assets/images/docs/tools/hot-reload.gif){:width="100%"}<br>
A demo of hot reload in DartPad

## How to perform a hot reload

If you are using an AI coding assistant like Google Antigravity,
the assistant can automatically hot reload your running application after
making changes, or when asked to "Reload the app".
To learn more, check out [Get started with AI](/ai/get-started).

To hot reload a Flutter app manually:

 1. Run the app from a supported [Flutter editor][] or a terminal window.
    Either a physical or virtual device can be the target.
    **Only Flutter apps in debug mode can be hot reloaded or hot restarted.**
 1. Modify one of the Dart files in your project.
    If hot reload doesn't apply your changes,
    refer to [Special cases](#special-cases).
 1. If you're working in an IDE/editor that supports Flutter's IDE tools
    and hot reload on save is enabled,
    select **Save All** (`cmd-s`/`ctrl-s`),
    or click the hot reload button on the toolbar.

    <FragmentTarget id="hot-reload-on-save" />

    :::tip To enable hot reload on save
    From your preferred IDE,
    enable autosave and hot reloads on save.

    **VS Code**

    Add the following to your `.vscode/settings.json` file:

    ```json
    "files.autoSave": "afterDelay",
    "dart.flutterHotReloadOnSave": "all",
    ```

    **Android Studio and IntelliJ**

    * Open `Settings > Tools > Actions on Save` and select
      `Configure autosave options`.
        - Check the option to `Save files if the IDE is idle for X seconds`.
        - **Recommended:** Set a small delay duration. For example, 2 seconds.

    * Open `Settings > Languages & Frameworks > Flutter`.
        - Check the option to `Perform hot reload on save`.
    :::

    If you're running the app at the command line using `flutter run`,
    enter `r` in the terminal window.

After a successful hot reload operation,
you'll see a message in the console similar to:

```console
Performing hot reload...
Reloaded 1 of 448 libraries in 978ms.
```

Hot reload preserves the current state of your app.
If the UI doesn't reflect your changes,
check whether the app runs the updated code after the reload.

<FragmentTarget id="hot-restart" />

:::secondary
**What is the difference between hot reload, hot restart,
and full restart?**

* **Hot reload** loads code changes into the VM or the browser,
  and re-builds the widget tree, preserving the app state;
  it doesn't rerun `main()` or `initState()`.
  (`⌘\` in IntelliJ and Android Studio, `⌃F5` in VSCode)
* **Hot restart** loads code changes into the VM or the browser,
  and restarts the Flutter app, losing the app state.
  On the web, this can restart the app without a full page refresh.
  (`⇧⌘\` in IntelliJ and Android Studio, `⇧⌘F5` in VSCode)
* **Full restart** restarts the iOS, Android, or web app.
  This takes longer because it also recompiles the
  Java / Kotlin / Objective-C / Swift / JavaScript code.
  On the web, it also restarts the Dart Development Compiler.
  There is no specific keyboard shortcut for this;
  you need to stop and start the run configuration.

Flutter web supports hot restart and [hot reload][] by default.
:::

[hot reload]: /platform-integration/web/building#hot-reload-web

![Android Studio UI](/assets/images/docs/development/tools/android-studio-run-controls.png){:width="100%"}<br>
Controls for run, run debug, hot reload, and hot restart in Android Studio

A code change has a visible effect only if the modified
Dart code is run again after the change. Specifically,
a hot reload causes all the existing widgets to rebuild.
Only code involved in the rebuilding of the widgets
is automatically re-executed. The `main()` and `initState()`
functions, for example, are not run again.

## Special cases

### Hot reload is unavailable

If `flutter run` doesn't list `r` as a hot reload command,
check that your target supports hot reload.
Run the app in debug mode without `--no-hot` or `--trace-startup`.
If Flutter reports that the app can't reload yet,
wait for startup or the previous reload to finish and try again.

### Web apps

When you run a web app with `--wasm`,
Flutter rebuilds the app instead of performing a stateful hot reload.
To use hot reload during development, run `flutter run -d chrome`
without `--wasm`.

If Flutter reports `No client connected`, reopen the app in the browser.

If the web compiler reports that a package doesn't support hot reload,
perform a hot restart to load changes to that package.
If you edit a shader, stop and start the app again.
The web engine can't reload shaders while the app runs.

### The debugger pauses the app

If the debugger pauses the app at a breakpoint or after an exception,
Flutter can load your changes without rebuilding the UI.
Resume the app in the debugger and hot reload again.

### An app is killed

If the operating system stops your app while it's in the background,
start the app again before you try to hot reload.

### You move or rename the entrypoint file

If you move or rename the file that contains `main()` while the app is running,
`flutter run` can report that it can't find the entrypoint file.
When this happens, neither hot reload nor hot restart picks up
changes to the file at its new path.

To keep the new path, stop the app and run it again with the new target.
For example, if you renamed `lib/main.dart` to `lib/app.dart`,
run `flutter run -t lib/app.dart`.

To keep the current session, restore the file to its original path,
save your changes there, and hot reload.
If you changed `main()` itself, perform a hot restart instead.

### Compilation errors

When a code change introduces a compilation error,
hot reload generates an error message similar to:

```plaintext
Hot reload was rejected:
'/path/to/project/lib/main.dart': warning: line 16 pos 38: unbalanced '{' opens here
  Widget build(BuildContext context) {
                                     ^
'/path/to/project/lib/main.dart': error: line 33 pos 5: unbalanced ')'
    );
    ^
```

Fix the compilation errors and hot reload again.
If an unhandled exception prevents further reloads,
Flutter can report an unrecoverable source code error.
Fix the error and perform a hot restart (`R` in the terminal).

### CupertinoTabView's builder

When you rebuild a `CupertinoTabView` with a different `builder`,
the existing tab keeps its navigation stack.
To apply the new builder, perform a hot restart.
To keep the tab's state while you edit its contents,
make your changes in the `build()` method of a widget inside the tab.
For details, refer to [Issue 43574][].

### Enumerated types

If you change an enum to a regular class or a regular class to an enum,
perform a hot restart.

For example:

Before the change:
<?code-excerpt "lib/hot-reload/before.dart (enum)"?>
```dart
enum Color { red, green, blue }
```

After the change:
<?code-excerpt "lib/hot-reload/after.dart (enum)"?>
```dart
class Color {
  Color(this.i, this.j);
  final int i;
  final int j;
}
```

### Generic types

If you change the number of type parameters in a class declaration,
perform a hot restart.
For example, the following change adds a second type parameter to `A`.

Before the change:
<?code-excerpt "lib/hot-reload/before.dart (class)"?>
```dart
class A<T> {
  T? i;
}
```

After the change:
<?code-excerpt "lib/hot-reload/after.dart (class)"?>
```dart
class A<T, V> {
  T? i;
  V? v;
}
```

The Dart VM can also reject a change to a class's superclass
if it changes the number of type arguments stored in each instance.
For example, changing `class C {}` to `class C extends Base<int> {}`
can require a hot restart even though `C` declares no type parameters.

### Constant constructors and fields

If your app has created constant instances of a class,
the Dart VM can reject changes that invalidate those instances.
For example, removing `const` from the class's only constant constructor
or removing, renaming, or reordering instance fields can cause a rejection.
On the web, the compiler can reject removing a field or the last
constant constructor even if you haven't created a constant instance.
Fix any compilation errors and perform a hot restart.

### Other class changes

If the Dart VM rejects a class change, check the reason in the console.
If the code compiles, perform a hot restart.
For example, the VM rejects changes to the number of native fields
or to the `@pragma('vm:deeply-immutable')` annotation on a class.

### Native code

If you've changed native code (such as Kotlin, Java, Swift,
or Objective-C), you must perform a full restart (stop and
restart the app) to see the changes take effect.

If you [add a plugin][add-plugin] that includes native code,
you might need a full restart to avoid a `MissingPluginException`.

[add-plugin]:
  /packages-and-plugins/using-packages#adding-a-package-dependency-to-an-app

### Previous state is combined with new code

Flutter's stateful hot reload preserves the state of your app.
This approach enables you to view the effect of the most
recent change only, without throwing away the current state.
For example, if your app requires a user to log in,
you can modify and hot reload a page several levels down in
the navigation hierarchy, without re-entering your login credentials.
State is kept, which is usually the desired behavior.

If code changes affect the state of your app (or its dependencies),
the data your app has to work with might not be fully consistent
with the data it would have if it executed from scratch.
The result might be different behavior after a hot reload
versus a hot restart.

<FragmentTarget id="recent-code-change-is-included-but-app-state-is-excluded" />

### Changes to global variables and static fields

Dart initializes non-constant global variables and
[static fields][static-variables] the first time you read them.
Hot reload preserves these values.
If you change an initializer after that first read,
perform a hot restart so the next read uses the new initializer.

For example, suppose your app displays the tables in `sampleTable`.

<?code-excerpt "lib/hot-reload/before.dart (sample-table)"?>
```dart
final sampleTable = [
  Table(
    children: const [
      TableRow(children: [Text('T1')]),
    ],
  ),
  Table(
    children: const [
      TableRow(children: [Text('T2')]),
    ],
  ),
  Table(
    children: const [
      TableRow(children: [Text('T3')]),
    ],
  ),
  Table(
    children: const [
      TableRow(children: [Text('T4')]),
    ],
  ),
];
```

After running the app, you make the following change:

<?code-excerpt "lib/hot-reload/after.dart (sample-table)"?>
```dart
final sampleTable = [
  Table(
    children: const [
      TableRow(children: [Text('T1')]),
    ],
  ),
  Table(
    children: const [
      TableRow(children: [Text('T2')]),
    ],
  ),
  Table(
    children: const [
      TableRow(children: [Text('T3')]),
    ],
  ),
  Table(
    children: const [
      TableRow(
        children: [Text('T10')], // modified
      ),
    ],
  ),
];
```

After a hot reload, the last table still displays `T4`
because the app reuses the existing list.
After a hot restart, the app creates a new list and displays `T10`.

A constant and a variable initialized from that constant
can also have different values after a hot reload.

<?code-excerpt "lib/hot-reload/before.dart (const)"?>
```dart
const foo = 1;
final bar = foo;
void onClick() {
  print(foo);
  print(bar);
}
```

The first call to `onClick()` prints `1` and `1`.
Now change `foo` to `2`.

<?code-excerpt "lib/hot-reload/after.dart (const)"?>
```dart
const foo = 2; // modified
final bar = foo;
void onClick() {
  print(foo);
  print(bar);
}
```

After a hot reload, call `onClick()` again.
It prints `2` and `1`.
The code uses the new value of `foo`,
but `bar` keeps the value it got on the first call.
After a hot restart, calling `onClick()` prints `2` and `2`.

To have `bar` reflect changes to `foo` after a hot reload,
declare `bar` as a constant or use a getter.

<?code-excerpt "lib/hot-reload/foo_const.dart (const)"?>
```dart
const foo = 1;
const bar = foo; // Convert bar to a const...
void onClick() {
  print(foo);
  print(bar);
}
```

<?code-excerpt "lib/hot-reload/getter.dart (const)"?>
```dart
const foo = 1;
int get bar => foo; // ...or provide a getter.
void onClick() {
  print(foo);
  print(bar);
}
```

For more information, read about the [differences
between the `const` and `final` keywords][const-new] in Dart.

### Recent UI change is excluded

Even when a hot reload operation appears successful and generates no
exceptions, some code changes might not be visible in the refreshed UI.
This behavior is common after changes to the app's `main()` or
`initState()` methods.

As a general rule, if the modified code is downstream of the root
widget's `build()` method, then hot reload behaves as expected.
However, if the modified code won't be re-executed as a result
of rebuilding the widget tree, then you won't
see its effects after hot reload.

For example, consider the following code:

<?code-excerpt "lib/hot-reload/before.dart (build)"?>
```dart
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(onTap: () => print('tapped'));
  }
}
```

After running this app, change the code as follows:

<?code-excerpt "lib/hot-reload/after.dart (main)"?>
```dart
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const Center(child: Text('Hello', textDirection: TextDirection.ltr)));
}
```

With a hot restart, the program starts from the beginning,
executes the new version of `main()`,
and builds a widget tree that displays the text `Hello`.

However, if you hot reload the app after this change,
`main()` and `initState()` are not re-executed,
and the widget tree is rebuilt with the unchanged instance
of `MyApp` as the root widget.
This results in no visible change after hot reload.

## How it works

When hot reload is invoked, the host machine looks
at the edited code since the last compilation.
The following libraries are recompiled:

* Any libraries with changed code
* The application's main library
* The libraries from the main library leading
  to affected libraries

The source code from those libraries is compiled into
[kernel files][] and sent to the mobile device's Dart VM.

The Dart VM re-loads all libraries from the new kernel file.
So far no code is re-executed.

The hot reload mechanism then causes the Flutter framework
to trigger a rebuild/re-layout/repaint of all existing
widgets and render objects.

[static-variables]: {{site.dart-site}}/language/classes#static-variables
[const-new]: {{site.dart-site}}/language/variables#final-and-const
[Dart runtime]: {{site.dart-site}}/overview#platform
[Flutter editor]: /tools/editors
[Issue 43574]: {{site.repo.flutter}}/issues/43574
[kernel files]: {{site.repo.dart-sdk}}/tree/main/pkg/kernel
