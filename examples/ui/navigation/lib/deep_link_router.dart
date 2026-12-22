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
