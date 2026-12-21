import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:loka/app/router.dart';
import 'package:loka/app/theme/loka_theme.dart';

class LokaApp extends StatefulWidget {
  const LokaApp({
    super.key,
    this.enableNetworkTiles = true,
    this.initialLocation = '/splash',
  });

  final bool enableNetworkTiles;
  final String initialLocation;

  @override
  State<LokaApp> createState() => _LokaAppState();
}

class _LokaAppState extends State<LokaApp> {
  late final GoRouter _router = createLokaRouter(
    enableNetworkTiles: widget.enableNetworkTiles,
    initialLocation: widget.initialLocation,
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Loka — WFC Finder',
      debugShowCheckedModeBanner: false,
      theme: LokaTheme.light(),
      darkTheme: LokaTheme.dark(),
      themeMode: ThemeMode.system,
      routerConfig: _router,
    );
  }
}
