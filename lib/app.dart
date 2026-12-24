import 'package:flutter/widgets.dart';

import 'app/probe.dart';
import 'app/shell.dart';
import 'stage/assets.dart';
import 'stage/lab.dart';

class ChumboApp extends StatelessWidget {
  const ChumboApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Test entries: the address bar on the web, `--dart-define=ENTRY=` elsewhere.
    // A probe build made with `--profile` also takes them from whoever opens it,
    // so one build shows everything: `am start … --es route demo-chaos`. Flutter
    // refuses that in a release build, and so it should.
    const given = String.fromEnvironment('ENTRY');
    final sent = probing ? WidgetsBinding.instance.platformDispatcher.defaultRouteName.replaceFirst('/', '') : '';
    final entry = [given, sent, Uri.base.fragment].firstWhere((e) => e.isNotEmpty, orElse: () => '');
    return WidgetsApp(
      title: 'CHUMBO',
      color: const Color(0xFF000000),
      debugShowCheckedModeBanner: false,
      builder: (context, _) => ColoredBox(
        color: const Color(0xFF000000),
        child: entry.startsWith('lab') ? const _Lab() : Shell(entry: entry),
      ),
    );
  }
}

/// The table alone, with nobody at it.
class _Lab extends StatefulWidget {
  const _Lab();
  @override
  State<_Lab> createState() => _LabState();
}

class _LabState extends State<_Lab> {
  GameAssets? _assets;
  @override
  void initState() {
    super.initState();
    GameAssets.load().then((a) => setState(() => _assets = a));
  }

  @override
  Widget build(BuildContext context) => _assets == null ? const SizedBox.expand() : Lab(_assets!);
}
