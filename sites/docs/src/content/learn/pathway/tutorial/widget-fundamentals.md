---
title: Create widgets
description: Learn about stateless widgets and how to build your own.
layout: tutorial
---

Learn to create custom widgets and use the most common SDK widgets like
Container, Center, and Text.

<YouTubeEmbed id="gyBUnaojFDg" title="Anatomy of a widget" fullWidth="true"></YouTubeEmbed>

<SummaryCard>
title: What you'll accomplish
items:
  - title: Create a custom StatelessWidget
    icon: widgets
  - title: Make widgets reusable with constructor parameters
    icon: tune
  - title: Style widgets using Container and BoxDecoration
    icon: palette
</SummaryCard>

---

### Before you start

This app relies on a bit of game logic that isn't UI-related,
and thus is outside the scope of this tutorial.
Before you move on, you need to add this logic to your app.

1.  Download the following Dart file and save it
    as `lib/game.dart` in your project directory.

    <DownloadableSnippet src="tutorial/game-code.dart" name="game.dart" />

1.  To enable access to the types defined in the `game.dart` library,
    add an import to it from your `lib/main.dart` file:

    ```dart title="main.dart" highlightLines=3
    import 'package:material_ui/material_ui.dart';

    import 'game.dart';
    ```

:::note Game logic note

The `legalGuesses` and `legalWords` lists in `lib/game.dart` only contain a
small sample of five-letter words (such as `aback`, `abase`, and `abate`) for
brevity. The hidden word is always one of the `legalWords`,
but when testing your app later in this tutorial,
any five-letter guess is evaluated.
:::

### Anatomy of a stateless widget

A `Widget` is a Dart class that extends one of the Flutter widget classes,
in this case [`StatelessWidget`][].

Open your `main.dart` file and add this code below the `MainApp` class,
which defines a new widget called `Tile`.

<?code-excerpt "fwe/birdle/lib/step2a_main.dart (Tile)"?>
```dart
class Tile extends StatelessWidget {
  const Tile(this.letter, this.hitType, {super.key});

  final String letter;
  final HitType hitType;

  @override
  Widget build(BuildContext context) {
    return Container();
  }
}
```

[`StatelessWidget`]: {{site.api}}/flutter/widgets/StatelessWidget-class.html

#### Constructor

The `Tile` class has a [constructor][] that defines
what data needs to be passed into the widget to render the widget.
In this case, the constructor accepts two parameters:

- A `String` representing the guessed letter of the tile.
- A `HitType` [enum value][] that represents the guess result and
  is used to determine the color of the tile.
  For example, `HitType.hit` results in a green tile.

Passing data into widget constructors is at the core of making widgets reusable.

:::note Why widget constructors use `const`
Marking widget constructors and widget instances as `const` allows Dart
and Flutter to instantiate compile-time constant widgets once and reuse
them across UI rebuilds instead of creating new widget instances on
every rebuild, which improves performance.
:::

[constructor]: {{site.dart-site}}/language/constructors
[enum value]: {{site.dart-site}}/language/enums

#### Build method

Finally, there's the all important `build` method,
which must be defined on every widget,
and will always return another widget.

<?code-excerpt "fwe/birdle/lib/step2b_main.dart (Tile)"?>
```dart
class Tile extends StatelessWidget {
  const Tile(this.letter, this.hitType, {super.key});

  final String letter;
  final HitType hitType;

  @override
  Widget build(BuildContext context) {
    // TODO: Replace Container with widgets.
    return Container();
  }
}
```

### Use the custom widget

When the app is finished,
there will be 25 instances of this widget on the screen.
For now, display just a single tile in the center of the screen
so you can see styling updates as you make them.
In the `MainApp.build` method,
replace the `Text` widget with your `Tile` widget:

<?code-excerpt "fwe/birdle/lib/step2_main.dart (MainApp)"?>
```dart
class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(
        body: Center(
          child: Tile('A', HitType.hit), // NEW
        ),
      ),
    );
  }
}
```

At the moment, your app appears blank
because the `Tile` widget returns an empty `Container`,
which doesn't render anything by default.

### The `Container` widget

The `Tile` widget consists of three of the most common core widgets:
`Container`, `Center`, and `Text`.
[`Container`][] is a convenience widget that wraps several core styling widgets,
such as [`Padding`][], [`ColoredBox`][], [`SizedBox`][], and [`DecoratedBox`][].

Because the finished UI contains 25 `Tile` widgets in neat columns and rows,
it should have an explicit size.
Set the width and height properties on the `Container`.
(You could also do this with a `SizedBox` widget, but you'll use
more properties of the `Container` next.)

<?code-excerpt "fwe/birdle/lib/step2c_main.dart (Tile)"?>
```dart
class Tile extends StatelessWidget {
  const Tile(this.letter, this.hitType, {super.key});

  final String letter;
  final HitType hitType;

  @override
  Widget build(BuildContext context) {
    // NEW
    return Container(
      width: 60,
      height: 60,
      // TODO: Add needed widgets
    );
  }
}
```

[`Container`]: {{site.api}}/flutter/widgets/Container-class.html
[`Padding`]: {{site.api}}/flutter/widgets/Padding-class.html
[`ColoredBox`]: {{site.api}}/flutter/widgets/ColoredBox-class.html
[`SizedBox`]: {{site.api}}/flutter/widgets/SizedBox-class.html
[`DecoratedBox`]: {{site.api}}/flutter/widgets/DecoratedBox-class.html

### BoxDecoration

Next, add a [`Border`][] to the box with the following code:

<?code-excerpt "fwe/birdle/lib/step2d_main.dart (Tile)"?>
```dart
class Tile extends StatelessWidget {
  const Tile(this.letter, this.hitType, {super.key});

  final String letter;
  final HitType hitType;

  @override
  Widget build(BuildContext context) {
    // NEW
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        // TODO: add background color
      ),
    );
  }
}
```

`BoxDecoration` is an object that knows how to
add any number of decorations to a widget, from
background color to borders to box shadows and more.
In this case, you added a border.
When you hot reload,
a lightly colored border appears around the tile.

When this game is complete,
the color of the tile will depend on the user's guess.
The tile will be green when the user has guessed correctly,
yellow when the letter is correct but the position is incorrect, and
gray if the guess is wrong in both respects.

The following figure shows all three possibilities.

<img src='/assets/images/docs/tutorial/tiles.png' width="320px" alt="A screenshot of a green, yellow, and grey tile.">


To achieve this in UI, use a [switch expression][] to
set the `color` of the `BoxDecoration`.

<?code-excerpt "fwe/birdle/lib/step2e_main.dart (Tile)"?>
```dart
class Tile extends StatelessWidget {
  const Tile(this.letter, this.hitType, {super.key});

  final String letter;
  final HitType hitType;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        color: switch (hitType) {
          HitType.hit => Colors.green,
          HitType.partial => Colors.yellow,
          HitType.miss => Colors.grey,
          _ => Colors.white,
        },
        // TODO: add children
      ),
    );
  }
}
```

[`Border`]: {{site.api}}/flutter/widgets/Container-class.html
[switch expression]: {{site.dart-site}}/language/branches#switch-expressions

### Child widgets

Finally, add the `Center` and `Text` widgets to the `Container.child` property.

Most widgets in the Flutter SDK have a `child` or `children` property that's
meant to be passed a widget or a list of widgets, respectively.
It's the best practice to use the same naming convention in
your own custom widgets.

<?code-excerpt "fwe/birdle/lib/step2f_main.dart (Tile)"?>
```dart
class Tile extends StatelessWidget {
  const Tile(this.letter, this.hitType, {super.key});

  final String letter;
  final HitType hitType;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        color: switch (hitType) {
          HitType.hit => Colors.green,
          HitType.partial => Colors.yellow,
          HitType.miss => Colors.grey,
          _ => Colors.white,
        },
      ),
      child: Center(
        child: Text(
          letter.toUpperCase(),
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
    );
  }
}
```

Hot reload, and a single green tile containing the letter **A**
appears in the center of your app.
To test different colors,
try replacing the `Tile` widget in `MainApp`
with one of the following examples, then hot reload:

<?code-excerpt "fwe/birdle/lib/step2_main.dart (TileUsage)"?>
```dart
// main.dart line ~16
// green
Tile('A', HitType.hit);
// grey
Tile('A', HitType.miss);
// yellow
Tile('A', HitType.partial);
```

Soon, this small box will be one of many widgets on the screen.
In the next lesson,
you'll build the full 5x5 grid of tiles for the game board.

### Review


<SummaryCard>
title: What you accomplished
subtitle: Here's a summary of what you built and learned in this lesson.
completed: true
items:
  - title: Built a custom StatelessWidget
    icon: widgets
    details: >-
      You created a new `Tile` widget by extending `StatelessWidget`.
      Every widget has a constructor to accept data and
      a `build` method that returns other widgets.
      This pattern is fundamental to building user interfaces with Flutter.
  - title: Made widgets reusable with constructor parameters
    icon: tune
    details: >-
      By accepting `letter` and `hitType` as constructor parameters,
      your `Tile` widget can display different content and colors.
      Passing data through constructors is how you can
      create flexible, reusable components.
  - title: Styled widgets using Container and BoxDecoration
    icon: palette
    details: >-
      You used `Container` to set the widget's size and
      `BoxDecoration` to add borders and background colors.
      Then to conditionally style the tile's color,
      you used a switch expression on the `hitType` value.
</SummaryCard>

### Test yourself

<Quiz title="Widget Fundamentals Quiz">
- question: "What must every Flutter widget's `build` method return?"
  options:
    - text: A String describing the widget.
      correct: false
      explanation: "The `build` method returns a widget, not a String."
    - text: Another widget.
      correct: true
      explanation: "The `build` method always returns another widget, which forms part of the widget tree."
    - text: A boolean indicating success or failure.
      correct: false
      explanation: Widgets don't indicate success; they return other widgets to be rendered.
    - text: Null if there's nothing to display.
      correct: false
      explanation: "The `build` method cannot return null; it must return a valid widget."
- question: Which object is used to add decorations like borders, background colors, and shadows to a Container?
  options:
    - text: ThemeData
      correct: false
      explanation: ThemeData is for app-wide styling, not individual container decorations.
    - text: TextStyle
      correct: false
      explanation: TextStyle is for text formatting, not container decorations.
    - text: BoxDecoration
      correct: true
      explanation: BoxDecoration can add borders, background colors, gradients, shadows, and more to a Container.
    - text: EdgeInsets
      correct: false
      explanation: EdgeInsets is for specifying padding or margin, not visual decorations.
</Quiz>
