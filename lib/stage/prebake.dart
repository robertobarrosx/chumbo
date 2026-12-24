import 'package:flutter/widgets.dart';

import '../content/roteiro.dart';
import '../game/rules.dart';
import '../ui/core_space.dart';
import '../ui/hud/bet.dart';
import '../ui/hud/blind_cloth.dart';
import '../ui/hud/item_card.dart';
import '../ui/hud/law_card.dart';
import '../ui/hud/moon_pads.dart';
import '../ui/hud/pause.dart';
import '../ui/hud/peek_pad.dart';
import '../ui/hud/seat_plate.dart';
import '../ui/hud/shell_count.dart';
import '../ui/hud/slate.dart';
import '../ui/hud/thumb_mark.dart';
import '../ui/letters/owners_plate.dart' show OwnersPlate;
import 'hud.dart' show Choices;
import 'layout.dart';

/// Paints the plates, cards and pads a mode will need, a few per frame, behind
/// the closed curtain: every surface is baked on its first paint, and that
/// must not happen the moment somebody lifts a card.
class Prebake extends StatefulWidget {
  final GameMode mode;
  final List<String> names;

  /// The count stays in sight, on the side that suits each person.
  final bool count;
  final List<bool> leftHanded;

  /// What the plate on the ring says, if there is one.
  final String? plate;
  final VoidCallback onDone;
  const Prebake({super.key, required this.mode, required this.names, this.count = false, this.leftHanded = const [false, false], this.plate, required this.onDone});

  @override
  State<Prebake> createState() => _PrebakeState();
}

class _PrebakeState extends State<Prebake> {
  late final _pieces = _list();
  int _at = 0;
  static const _batch = 3;

  @override
  void initState() {
    super.initState();
    _next();
  }

  void _next() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    if ((_at += _batch) >= _pieces.length) return widget.onDone();
    setState(() {});
    _next();
  });

  List<(Offset, Size, Widget)> _list() {
    final m = widget.mode, items = m.rounds.any((r) => r.itemsPerLoad > 0);
    void none([Object? _]) {}
    return [
      for (final (i, n) in widget.names.indexed)
        for (final (state, mood) in [(Rotulo.suaVez, SeatMood.active), (Rotulo.vezDe(widget.names[1 - i]), SeatMood.waiting)])
          (const Offset(60, 2080), SeatPlate.size, SeatPlate(name: n, mood: mood, state: state)),
      for (final (left, right) in Choices.of(m)) (MoonPads.origin, MoonPads.size, MoonPads(left: left, right: right, onStart: none, onCancel: none)),
      (PauseNail.origin, PauseNail.size, PauseNail(onStart: none, onCancel: none)),
      // The word on the ring changes on the very frame of the flash.
      for (final (at, r) in [(bigMark, bigMarkRadius), if (items) (midMark, midMarkRadius)])
        for (final w in const [Rotulo.segure, Rotulo.solte]) (at - Offset(r, r), Size.square(r * 2), ThumbMark(radius: r, label: w)),
      (PeekPad.origin, PeekPad.size, PeekPad(known: const [], open: false, canSwap: m == GameMode.bluff, onHold: none)),
      if (items) ...[
        (const Offset(170, 1238), ShellCount.size, const ShellCount(live: 2, blank: 3)),
        for (final it in Item.values)
          (const Offset(40, 1240), ItemCard.size, ItemCard(name: it.texto.nome, effect: it.texto.efeito, flavour: it.texto.sabor, onUse: none, onClose: none)),
        for (final t in const [Rotulo.parEhSeu, Rotulo.imparEhSeu]) (BetPlaque.origin, BetPlaque.size, BetPlaque(text: t, seal: Rotulo.pronto)),
        (GoStamp.origin, GoStamp.size, const GoStamp(text: Rotulo.ja)),
        (SlateBoard.origin, SlateBoard.size, const SlateBoard(line: Rotulo.mostreDedos, fingers: true)),
        for (final (w, lit) in const [(Rotulo.segureCorda, false), (Rotulo.bataDedo, true)])
          (SlateBoard.origin, SlateBoard.size, SlateBoard(left: w.$1, right: w.$2, line: Rotulo.ritmo, lit: lit)),
        _ahead((ratio) => BlindCloth.prepare(ratio, words: const [Rotulo.fecheOsOlhos, Rotulo.olhosFechados, Rotulo.podeOlhar], note: Rotulo.dedoAteOSino)),
        if (widget.count)
          for (final lefty in widget.leftHanded.toSet()) _ahead((ratio) => CountTag.prepare(ratio, leftHanded: lefty)),
      ],
      if (widget.plate case final text?) _ahead((ratio) => OwnersPlate.image(text, ratio)),
      if (m.laws)
        for (final law in Law.values) (const Offset(0, 1122), LawSeal.size, LawSeal(emblem: law.index, nome: law.texto.nome, onTap: none)),
    ];
  }

  /// Something that bakes itself without being shown.
  (Offset, Size, Widget) _ahead(void Function(double ratio) bake) => (
    Offset.zero,
    Size.zero,
    Builder(
      builder: (context) {
        bake(CoreSpace.ratioOf(context));
        return const SizedBox();
      },
    ),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final k = (box.maxWidth / coreSize.width) < (box.maxHeight / coreSize.height) ? box.maxWidth / coreSize.width : box.maxHeight / coreSize.height;
      return IgnorePointer(
        child: FittedBox(
          child: SizedBox.fromSize(
            size: coreSize,
            child: CoreSpace(
              pixelRatio: MediaQuery.devicePixelRatioOf(context) * k,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final (i, (at, size, w)) in _pieces.indexed)
                    if (i >= _at && i < _at + _batch) Positioned(key: ValueKey(i), left: at.dx, top: at.dy, width: size.width, height: size.height, child: w),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
