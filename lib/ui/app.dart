import 'package:flutter/material.dart';
import 'package:kees_ds/kees_ds.dart';

import '../app/scope.dart';
import '../app/services.dart';
import 'screens/home_screen.dart';
import 'theme.dart';

class ZhonkaApp extends StatefulWidget {
  const ZhonkaApp({super.key, required this.services});
  final AppServices services;

  @override
  State<ZhonkaApp> createState() => _ZhonkaAppState();
}

class _ZhonkaAppState extends State<ZhonkaApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.services.sync.syncNow());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Coming back to the app may be the next day, and other clients may have changed things.
  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (lifecycleState != AppLifecycleState.resumed) return;
    widget.services.checkForNewDay();
    widget.services.sync.syncNow();
  }

  @override
  Widget build(BuildContext context) => AppScope(
    services: widget.services,
    child: MaterialApp(
      title: 'Zhonka',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(HeroPalette.light),
      darkTheme: buildTheme(HeroPalette.dark),
      // kees-ds widgets follow the resolved Material brightness, so dialogs and sheets (in the navigator's
      // overlay, below this) match the rest of the app.
      builder: (context, child) => HeroTheme(
        palette: Theme.of(context).brightness == Brightness.dark ? HeroPalette.dark : HeroPalette.light,
        child: child!,
      ),
      home: const HomeScreen(),
    ),
  );
}
