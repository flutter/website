---
title: Navigation and routing
description: Overview of Flutter's navigation and routing features
---

Flutter lets users move between screens and open an app to a particular
screen from a link.

Navigation in Flutter uses the following terms:

* A [`Route`][] is an entry in the navigation stack. It can represent a
  screen or a dialog.
* A [`Page`][] describes the configuration of a route. The [`Navigator`][]
  creates a route from each page in its list of pages.
* A _deep link_ is a URL that takes the user to a specific screen or piece
  of content, such as an item in a shopping app.
  Refer to [Deep linking][] for setup instructions.

For a complete example of opening a screen and going back, start with
[Navigate to a new screen and back][].

Small apps without complex deep linking can use the [`Navigator`][] directly.
Apps with more complex navigation or deep linking needs should use the
[`Router`][] to handle links on Android and iOS and keep the app in sync with
the browser address bar on the web.

## Using the Navigator

The `Navigator` widget displays screens as a stack using the correct transition
animations for the target platform. To navigate to a new screen, access the
`Navigator` through the route's `BuildContext` and call imperative methods such
as `push()` `or pop()`:

<?code-excerpt "ui/navigation/lib/navigator_basic.dart (push-route)"?>
```dart
child: const Text('Open second screen'),
onPressed: () {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => const SecondScreen(),
    ),
  );
},
```

Because `Navigator` keeps a stack of `Route` objects (representing the history
stack), The `push()` method also takes a `Route` object. The `MaterialPageRoute`
object is a subclass of `Route` that specifies the transition animations for
Material Design. For more examples of how to use the `Navigator`, follow the
[navigation recipes][] from the Flutter Cookbook or
visit the [Navigator API documentation][`Navigator`].

## Using named routes

:::note
We don't recommend using named routes for most applications.
Instead, use [go_router][] (or another routing package) or
use `Navigator` with [`MaterialPageRoute`][].
For more information, see the [Limitations](#limitations) section.
:::

Applications with simple navigation and deep linking requirements can use the
`Navigator` for navigation and the [`MaterialApp.routes`][] parameter for deep
links:

<?code-excerpt "ui/navigation/lib/navigator_named_routes.dart (push-route)"?>
```dart
child: const Text('Open second screen'),
onPressed: () {
  Navigator.pushNamed(context, '/second');
},
```

`/second` represents a _named route_ that was declared in the
`MaterialApp.routes` list. For a complete example, follow the
[Navigate with named routes][] recipe from the Flutter Cookbook.


### Limitations {: #limitations}

Although named routes can handle deep links, the behavior is always the same and
can't be customized. When a new deep link is received by the platform, Flutter
pushes a new `Route` onto the Navigator regardless of where the user currently is.

Flutter also doesn't support the browser forward button for applications using
named routes. For these reasons, we don't recommend using named routes in most
applications. Instead, use a routing package like [go_router][] or
use `Navigator` with [`MaterialPageRoute`][].

## Using the Router

Flutter applications with advanced navigation and routing requirements (such as
a web app that uses direct links to each screen, or an app with multiple
`Navigator` widgets) should use a routing package such as [go_router][] that can
parse the route path and configure the `Navigator` whenever the app receives a
new deep link.

To use the Router, switch to the `router` constructor on `MaterialApp` or
`CupertinoApp` and provide it with a `Router` configuration. Routing packages,
such as [go_router][], typically provide route configuration and routes
can be used as follows:

<?code-excerpt "ui/navigation/lib/navigator_router.dart (push-route)"?>
```dart
child: const Text('Open second screen'),
onPressed: () => context.go('/second'),
```

Because packages like go_router are _declarative_, they will always display the
same screen(s) when a deep link is received.

:::note Note for advanced developers
If you prefer not to use a routing package
and would like full control over navigation and routing in your app, override
`RouteInformationParser` and `RouterDelegate`. When the state in your app
changes, you can precisely control the stack of screens by providing a list of
`Page` objects using the `Navigator.pages` parameter. For more details, see the
`Router` API documentation.
:::

## Using Router and Navigator together

The `Router` and `Navigator` are designed to work together. You can navigate
using the `Router` API through a declarative routing package, such as
`go_router`, or by calling imperative methods such as `push()` and `pop()` on
the `Navigator`.

When you navigate using the `Router` or a declarative routing package, each
route on the Navigator is _page-backed_, meaning it was created from a
[`Page`][] using the [`pages`][]
argument on the `Navigator` constructor. Conversely, any `Route`
created by calling `Navigator.push` or `showDialog` will add a _pageless_
route to the Navigator. If you are using a routing package, Routes that are
_page-backed_ are always deep-linkable, whereas _pageless_ routes
are not.

When a _page-backed_ `Route` is removed from the `Navigator`, all of the
_pageless_ routes after it are also removed. For example, if a deep link
navigates by removing a _page-backed_ route from the Navigator, all _pageless_
routes after (up until the next _page-backed_ route) are removed too.

:::note
You can't prevent navigation from page-backed screens using `PopScope`
or the deprecated `WillPopScope`.
Instead, you should consult your routing package's API documentation.

For guidelines on migrating to `PopScope`,
check out the [Android predictive back migration guide][].
:::

[Android predictive back migration guide]: /release/breaking-changes/android-predictive-back

## Web support

Apps using the `Router` class integrate with the browser History API to provide
a consistent experience when using the browser's back and forward buttons.
Whenever you navigate using the `Router`, a History API entry is added to the
browser's history stack. Pressing the **back** button uses _[reverse
chronological navigation][]_, meaning that the user is taken to the previously
visited location that was shown using the `Router`. This means that if the user
pops a page from the `Navigator` and then presses the browser **back** button
the previous page is pushed back onto the stack.

## More information

For more information on navigation and routing, check out the following
resources:

* The Flutter cookbook includes multiple [navigation recipes][] that show how to
  use the `Navigator`.
* The [`Navigator`][] and [`Router`][] API documentation contain details on how
  to set up declarative navigation without a routing package.
* [Understanding navigation][], a page from the Material Design documentation,
  outlines concepts for designing the navigation in your app, including
  explanations for forward, upward, and chronological navigation.
* [Learning Flutter's new navigation and routing system][], a Flutter blog
  post, describes how to use the `Router` widget directly, without
  a routing package.
* The [Router design document][] contains the motivation and design of the
  `Router` API.

[`Navigator`]: {{site.api}}/flutter/widgets/Navigator-class.html
[`Router`]: {{site.api}}/flutter/widgets/Router-class.html
[`Route`]: {{site.api}}/flutter/widgets/Route-class.html
[Navigate to a new screen and back]: /cookbook/navigation/navigation-basics
[Deep linking]: /ui/navigation/deep-linking
[navigation recipes]: /cookbook/navigation
[`MaterialApp.routes`]: {{site.material_ui}}/MaterialApp/routes.html
[Navigate with named routes]: /cookbook/navigation/named-routes
[go_router]: {{site.pub}}/packages/go_router
[`Page`]: {{site.api}}/flutter/widgets/Page-class.html
[`pages`]: {{site.api}}/flutter/widgets/Navigator/pages.html
[reverse chronological navigation]: https://material.io/design/navigation/understanding-navigation.html#reverse-navigation
[Understanding navigation]: https://material.io/design/navigation/understanding-navigation.html
[Learning Flutter's new navigation and routing system]: https://flutter.dev/blog/learning-flutters-new-navigation-and-routing-system
[Router design document]: {{site.main-url}}/go/navigator-with-router
[`MaterialPageRoute`]: {{site.material_ui}}/MaterialPageRoute-class.html
