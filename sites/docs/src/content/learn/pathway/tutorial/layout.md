---
title: Layout
description: Learn about common layout widgets in Flutter.
layout: tutorial
---

Learn how to build layouts with common widgets like Scaffold, AppBar, Column, and Row.

<YouTubeEmbed id="z8bY3XVAzgI" title="Flutter layout and constraints" fullWidth="true"></YouTubeEmbed>

<SummaryCard>
title: What you'll accomplish
items:
  - title: Structure an app with Scaffold and AppBar
    icon: web_asset
  - title: Arrange widgets using Column and Row
    icon: view_column
  - title: Generate widgets dynamically from data
    icon: repeat
  - title: Build a grid layout for the game board
    icon: grid_view
</SummaryCard>

---

### Introduction

Given that Flutter is a UI toolkit,
you'll spend a lot of time creating layouts with Flutter widgets.

In this section, you'll learn how to build layouts with
some of the most common layout widgets.
This includes high-level widgets like
[`Scaffold`][] and [`AppBar`][], which lay out the structure of a screen,
as well as lower-level widgets like [`Column`][] or [`Row`][] that
lay out widgets vertically or horizontally.

[`Scaffold`]: {{site.material_ui}}/Scaffold-class.html
[`AppBar`]: {{site.material_ui}}/AppBar-class.html
[`Column`]:  {{site.api}}/flutter/widgets/Column-class.html
[`Row`]: {{site.api}}/flutter/widgets/Row-class.html

### `Scaffold` and `AppBar`

Mobile applications often have a bar at the top called an "app bar" that can
display a title, navigation controls, and/or actions.

<img src='/assets/images/docs/tutorial/appbar.png' width="320px" alt="A screenshot of a simple application with a bar across the top that has a title and settings button.">

The simplest way to add an app bar to your app is by using two widgets:
`Scaffold` and `AppBar`.

`Scaffold` is a convenience widget that provides a Material-style page layout,
making it simple to add an app bar, drawer, navigation bar,
and more to a page of your app.
`AppBar` is, of course, the app bar.

Add an `AppBar` to the `Scaffold` widget
within your `MainApp` widget's `build` method.
The following code uses an additional layout widget: [`Align`][].
This positions the title to the left, which would be centered by default.
The `Text` widget contains the title itself.

Passing an enum or static property directly (like `Alignment.centerLeft`)
can also be shortened using [Dart's dot shorthands][] syntax,
which you can read more about on both the official Dart documentation
and the [Flutter shorthands overview][].

> [!NOTE]
> With the addition of the `AppBar` widget, the `MaterialApp` we
> are building is no longer built entirely of `const` constructed
> widgets. Even though the `title` within `appBar` is `const`, the
> `AppBar` itself is not. This breaks `const` propogation, so we
> must remove the `const` keyword from the `return MaterialApp` line.
>
> See [Dart's Constant constructors docs][] to learn more, but for now,
> simply remove `const` from the `return const MaterialApp (` line.

[Dart's dot shorthands]: https://dart.dev/language/dot-shorthands
[Flutter shorthands overview]: /ui/dot-shorthands
[Dart's Constant constructors docs]: https://dart.dev/language/constructors#constant-constructors

```dart
class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Remove "const" from the returned MaterialApp's declaration 
    return MaterialApp(
      home: Scaffold(
        // Add new "AppBar" to the Scaffold 
        appBar: AppBar(
          title: const Align(
            alignment: Alignment.centerLeft,
            child: Text('Birdle'),
          ),
        ),
        body: const Center(
          child: Tile('A', HitType.hit),
        ),
      ),
    );
  }
}
```

[`Align`]: {{site.api}}/flutter/widgets/Align-class.html

#### An updated widget tree

Considering your app's widget tree gets more important as your app grows.
At this point, there's a "branch" in the widget tree for the first time,
and it now looks like the following figure:

<img src='/assets/images/docs/tutorial/widget_tree_with_app_bar.png' width="320px" alt="A widget tree diagram: MainApp → MaterialApp → Scaffold, branching to AppBar → Align → Text and Center → Tile.">


### Create a widget for the game page layout

Add the following code for a new widget,
called `GamePage`, to your `main.dart` file.
This widget will eventually display the UI elements needed for the game itself.

<?code-excerpt "fwe/birdle/lib/step3a_main.dart (GamePage)"?>
```dart title="lib/main.dart"
class GamePage extends StatelessWidget {
  GamePage({super.key});
  // This object is part of the game.dart file.
  // It manages wordle logic, and is outside the scope of this tutorial.
  final Game _game = Game();

  @override
  Widget build(BuildContext context) {
    // TODO: Replace with screen contents
    return Container();
  }
}
```

Then update your `MainApp` widget to create and
display a `GamePage` widget instead of the `Tile` widget.

<?code-excerpt "fwe/birdle/lib/step3_main.dart (MainApp)"?>
```dart highlightLines=14
class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Align(
            alignment: Alignment.centerLeft,
            child: Text('Birdle'),
          ),
        ),
        body: Center(child: GamePage()),
      ),
    );
  }
}
```

:::note Resolving `const` constructor errors

Because `GamePage` initializes a non-constant field
(`final Game _game = Game();`),
its constructor cannot be `const`.
If you previously had const Center(...) or const MaterialApp(...),
Dart reports an error:
"The constructor being called isn't a const constructor."
To resolve this, remove the const keyword from Center (or MaterialApp)
(or the enclosing parent widget)
and only use `const` on widgets with constant arguments,
like `const Align(...)`.
:::

### Arrange widgets with `Column` and `Row`

The `GamePage` layout contains the grid of tiles that display a user's guesses.

<img src='/assets/images/docs/tutorial/birdle.png' width="320px" alt="A screenshot that resembles the popular game Wordle.">

There are a number of ways you can build this layout.
The simplest is with the `Column` and `Row` widgets.
Each row contains five tiles that represent the five letters in a guess,
with five rows total.
So you'll need a single `Column` with five `Row` widgets as children,
where each row contains five children.

To get started, replace the `Container` in `GamePage.build` with a
`Padding` widget with a `Column` widget as its child:

<?code-excerpt "fwe/birdle/lib/step3b_main.dart (GamePage)"?>
```dart
class GamePage extends StatelessWidget {
  GamePage({super.key});
  // This manages game logic, and is out of scope for this lesson.
  final Game _game = Game();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        spacing: 5.0,
        children: [
          // Add children next.
        ],
      ),
    );
  }
}
```

The `spacing` property puts five pixels between each element on the main axis.

Within `Column.children`, for each element in the `_game.guesses` list,
add a `Row` widget as a child.

:::note
This `guesses` list is a **fixed-size** list, starting with five
elements, one for each *potential* guess.
The list will always contain exactly five elements,
and therefore will always render five rows.
:::

<?code-excerpt "fwe/birdle/lib/step3c_main.dart (GamePage)"?>
```dart
class GamePage extends StatelessWidget {
  GamePage({super.key});
  // This manages game logic, and is out of scope for this lesson.
  final Game _game = Game();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        spacing: 5.0,
        children: [
          for (final guess in _game.guesses)
            Row(
              spacing: 5.0,
              children: [
                // We'll add the tiles here later.
              ],
            ),
        ],
      ),
    );
  }
}
```

The `for` loop in the `children` list is called a [collection for element][],
a Dart syntax that allows you to iteratively add items to a collection
when it is built at runtime.
This syntactic sugar makes it easier for you to work
with collections of widgets,
providing a declarative alternative to the following:

```dart
[..._game.guesses.map((guess) => Row(/* ... */))],
```

In this case, it adds five `Row` widgets to the column,
one for each guess on the `Game` object.

[collection for element]: {{site.dart-site}}/language/collections#for-element

#### An updated widget tree

The widget tree for this app has expanded significantly in this lesson.
Now, it looks more like the following (abridged) figure:

<img src='/assets/images/docs/tutorial/widget_tree_rows_columns.png' width="320px" alt="A diagram showing a tree like structure with a node for each widget in the app.">

:::note Challenge

Add a `Tile` to each row for each letter allowed in the guess.
Each element in `guess` is a [record][] with the type
`({String char, HitType type})`.

Use a nested loop to iterate over the letters in each guess.

**Solution:**

<?code-excerpt "fwe/birdle/lib/step3_main.dart (GamePage)"?>
```dart title="lib/main.dart" collapsed
class GamePage extends StatelessWidget {
  GamePage({super.key});

  // This manages game logic, and is out of scope for this lesson.
  final Game _game = Game();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        spacing: 5.0,
        children: [
          for (final guess in _game.guesses)
            Row(
              spacing: 5.0,
              children: [
                for (final letter in guess) Tile(letter.char, letter.type),
              ],
            ),
        ],
      ),
    );
  }
}
```

:::

When you reload your app, you should see a 5x5 grid of white squares.

<img src='/assets/images/docs/tutorial/grid_of_tiles.png' width="320px" alt="A screenshot that resembles the popular game Wordle.">

[record]: {{site.dart-site}}/language/records

### Review

<SummaryCard>
title: What you accomplished
subtitle: Here's a summary of what you built and learned in this lesson.
completed: true
items:
  - title: Structured your app with Scaffold and AppBar
    icon: web_asset
    details: >-
      You used `Scaffold` to provide a Material-style page layout and
      `AppBar` to add a title bar at the top of your app.
      These high-level widgets give your app a standard, yet polished structure.
  - title: Arranged widgets using Column and Row
    icon: view_column
    details: >-
      `Column` arranges widgets vertically and `Row` arranges them horizontally.
      These are fundamental layout widgets you'll use constantly in Flutter.
      The `spacing` property adds consistent gaps between children.
  - title: Generated widgets dynamically from data
    icon: repeat
    details: >-
      You used a collection for element to build widgets from a list.
      This declarative approach lets you build user interfaces that
      automatically and visually reflect your data,
      a pattern central to Flutter development.
  - title: Built the game board grid
    icon: grid_view
    details: >-
      By nesting `Row` widgets inside a `Column` and using nested loops,
      you created a 5x5 grid of `Tile` widgets.
      Your app now displays the complete game board layout!
</SummaryCard>

### Test yourself

<Quiz title="Layout Quiz">
- question: What is the primary difference between a Column and a Row widget?
  options:
    - text: Column is for scrolling content; Row is for static content.
      correct: false
      explanation: Both Column and Row are for layout, not scrolling. Use ListView or SingleChildScrollView for scrolling.
    - text: Column arranges children vertically; Row arranges children horizontally.
      correct: true
      explanation: Column lays out its children along the vertical axis, while Row uses the horizontal axis.
    - text: Column can have unlimited children; Row is limited to two.
      correct: false
      explanation: Both widgets can have any number of children.
    - text: Column requires a Scaffold parent; Row does not.
      correct: false
      explanation: Neither widget requires a Scaffold as a parent.
- question: What does the Scaffold widget provide in a Flutter app?
  options:
    - text: Only a background color for the page.
      correct: false
      explanation: Scaffold provides much more, including structure for app bars, drawers, and more.
    - text: A Material-style page layout with slots for app bar, body, drawer, and more.
      correct: true
      explanation: Scaffold is a convenience widget that provides a standard Material page structure.
    - text: A way to navigate between different pages.
      correct: false
      explanation: Navigation is handled by Navigator, not Scaffold.
    - text: Automatic state management for the page.
      correct: false
      explanation: Scaffold doesn't manage state; you use StatefulWidget or state management solutions for that.
</Quiz>
