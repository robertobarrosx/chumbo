import 'package:flutter/widgets.dart';

import '../content/roteiro.dart';
import '../game/rules.dart';
import '../ui/bakery.dart';
import '../ui/core_space.dart';
import '../ui/hud/bet.dart';
import '../ui/hud/blind_cloth.dart';
import '../ui/hud/bluff.dart';
import '../ui/hud/end_bill.dart';
import '../ui/hud/first_bill.dart' show HouseStamp;
import '../ui/hud/cord_tag.dart';
import '../ui/hud/front_panel.dart';
import '../ui/hud/ghost_thumb.dart';
import '../ui/hud/item_card.dart';
import '../ui/hud/law_card.dart';
import '../ui/hud/leaf_result.dart';
import '../ui/hud/leaf_tag.dart';
import '../ui/hud/moon_pads.dart';
import '../ui/hud/pair_result.dart';
import '../ui/hud/pause.dart';
import '../ui/hud/peek_pad.dart';
import '../ui/hud/seat_plate.dart';
import '../ui/hud/seat_result.dart';
import '../ui/hud/shell_count.dart';
import '../ui/hud/slate.dart';
import '../ui/hud/step_card.dart';
import '../ui/hud/thumb_mark.dart';
import '../ui/hud/wager.dart';
import '../ui/leaf.dart' show LeafArt;
import '../ui/letters/owners_plate.dart' show OwnersPlate;
import 'hud.dart' show Choices, Hud;
import 'layout.dart';

/// Paints the plates, cards and pads a mode will need, a few per frame, behind
/// the closed curtain: every surface is baked on its first paint, and that
/// must not happen the moment somebody lifts a card. Each piece is here for one
/// frame, so it has to paint all it will ever show on the very first; its clocks stand
/// still, because on a slow phone it would also have the time to land, and be heard. What
/// is painted here stays until the next match.
class Prebake extends StatefulWidget {
  final GameMode mode;
  final List<String> names;

  /// The switches that lie on the cloth of the pause.
  final List<PauseTool> tools;

  /// The count stays in sight, on the side that suits each person.
  final bool count;
  final List<bool> leftHanded;

  /// What the plate on the ring says, if there is one.
  final String? plate;

  /// How far down the cellar they sit, in [GameMode.house].
  final Cellar depth;

  /// There are letters still to be opened: one may come in any match of the night.
  final bool letters;

  /// `house`: the leaf of the day, which goes down every step there is.
  final Day? leaf;
  final LeafArt? leafArt;

  /// The question of the house may come before the bill of this match: `Treat`. The calendar
  /// is [hanging] on the wall after that, and on a bill that was painted without it.
  final bool treat;
  final Hanging? hanging;

  /// How much of it is ready, up to 1.
  final ValueChanged<double>? onProgress;
  final VoidCallback onDone;
  const Prebake({super.key, required this.mode, required this.names, this.tools = const [], this.count = false, this.leftHanded = const [false, false], this.plate, this.depth = Cellar.door, this.letters = false, this.leaf, this.leafArt, this.treat = false, this.hanging, this.onProgress, required this.onDone});

  @override
  State<Prebake> createState() => _PrebakeState();
}

class _PrebakeState extends State<Prebake> {
  late final _pieces = _list();
  int _at = 0;
  static const _batch = 2;

  @override
  void initState() {
    super.initState();
    Bakery.keep();
    _next();
  }

  @override
  void dispose() {
    Bakery.kept();
    super.dispose();
  }

  void _next() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    if ((_at += _batch) >= _pieces.length) {
      Bakery.kept();
      return widget.onDone();
    }
    widget.onProgress?.call(_at / _pieces.length);
    setState(() {});
    _next();
  });

  List<(Offset, Size, Widget)> _list() {
    final m = widget.mode, leaf = widget.leaf, step = leaf != null ? Cellar.bottom : widget.depth, asks = m == GameMode.house || widget.treat, items = m.rounds.any((r) => r.itemsPerLoad > 0);
    void none([Object? _]) {}
    (Offset, Size, Widget) card(Item it) =>
        (const Offset(40, 1240), ItemCard.size, ItemCard(name: it.texto.nome, effect: it.texto.efeito, flavour: it.texto.sabor, onUse: none, onClose: none));
    return [
      (Offset.zero, coreSize, Hud.cloth(shown: true, short: const [true, false], tools: widget.tools)),
      for (final (i, n) in widget.names.indexed)
        for (final (state, mood) in [(Rotulo.suaVez, SeatMood.active), (Rotulo.vezDe(widget.names[1 - i]), SeatMood.waiting)])
          (const Offset(60, 2080), SeatPlate.size, SeatPlate(name: n, mood: mood, state: state)),
      // How it ends, on the frame after the last shot. A plate that is being polished, or goes
      // dull, shows the word in both of its colours.
      for (final state in [Hud.ends.won, Hud.ends.lost, if (asks) Rotulo.vezDaCasa, if (widget.treat) Hud.ends.paid, if (m == GameMode.house && step == Cellar.bottom) Hud.ends.day])
        for (final mood in const [SeatMood.active, SeatMood.waiting]) (const Offset(60, 2080), SeatPlate.size, SeatPlate(name: widget.names.first, mood: mood, state: state)),
      for (final (left, right) in Choices.of(m)) (MoonPads.origin, MoonPads.size, MoonPads(left: left, right: right, onStart: none, onCancel: none)),
      (PauseNail.origin, PauseNail.size, PauseNail(onStart: none, onCancel: none)),
      // The word on the ring changes on the very frame of the flash.
      for (final (at, r) in [(bigMark, bigMarkRadius), if (items) (midMark, midMarkRadius)])
        for (final w in [Rotulo.segure, Rotulo.solte, if (items && r == bigMarkRadius) null]) (at - Offset(r, r), Size.square(r * 2), ThumbMark(radius: r, label: w)),
      _ahead(GhostThumb.prepare),
      // Lit, as when there is something behind it.
      (PeekPad.origin, PeekPad.size, PeekPad(known: const [(1, Shell.live)], open: false, canSwap: m == GameMode.bluff, boxed: true, onHold: none)),
      if (m != GameMode.bluff) (const Offset(170, 1238), ShellCount.size, const ShellCount(live: 2, blank: 3)),
      if (items) ...[
        for (final it in Item.values) card(it),
        for (final t in const [Rotulo.parEhSeu, Rotulo.imparEhSeu]) (BetPlaque.origin, BetPlaque.size, BetPlaque(text: t, seal: Rotulo.pronto)),
        (GoStamp.origin, GoStamp.size, const GoStamp(text: Rotulo.ja)),
        (SlateBoard.origin, SlateBoard.size, const SlateBoard(line: Rotulo.mostreDedos, fingers: true)),
        for (final (w, lit) in const [(Rotulo.segureCorda, false), (Rotulo.bataDedo, true), (Rotulo.bataDedo, false)])
          (SlateBoard.origin, SlateBoard.size, SlateBoard(left: w.$1, right: w.$2, line: Rotulo.ritmo, lit: lit)),
        _ahead((ratio) => BlindCloth.prepare(ratio, words: const [Rotulo.fecheOsOlhos, Rotulo.olhosFechados, Rotulo.podeOlhar], note: Rotulo.dedoAteOSino)),
        if (widget.count)
          for (final lefty in widget.leftHanded.toSet()) _ahead((ratio) => CountTag.prepare(ratio, leftHanded: lefty)),
      ],
      if (widget.plate case final text?) _ahead((ratio) => OwnersPlate.image(text, ratio)),
      if (widget.letters) _ahead((ratio) => ThumbMark.prepare(ratio, radius: bigMarkRadius, label: Rotulo.quebrem)),
      if (m.laws) ...[
        _ahead(LawCard.prepare),
        for (final law in Law.values) (const Offset(0, 1122), LawSeal.size, LawSeal(emblem: law.index, nome: law.texto.nome, onTap: none)),
      ],
      if (m == GameMode.bluff) ...[
        card(Item.saw),
        (handMark - const Offset(handMarkRadius, handMarkRadius), const Size.square(handMarkRadius * 2), const ThumbMark(radius: handMarkRadius, label: Rotulo.segure)),
        for (final n in widget.names)
          for (final live in const [true, false])
            (const Offset(100, 976), WordPlaque.size, WordPlaque(word: live, by: Rotulo.palavraDe(n), full: Rotulo.ehCheio, empty: Rotulo.ehVazio)),
        for (final lied in const [true, false]) (const Offset(140, 1210), TruthStamp.size, TruthStamp(lied: lied, twoWays: false, lie: Rotulo.mentiu, truth: Rotulo.verdade)),
      ],
      if (m == GameMode.wager) ...[
        (BidGrid.origin, BidGrid.size, const BidGrid(count: 8, chosen: 2, committed: 1)),
        for (final n in widget.names)
          for (final bid in Choices.bids) (const Offset(190, 930), BidPlaque.size, BidPlaque(n: bid, by: Rotulo.aguenta(n), unit: bid == 1 ? 'clique' : 'cliques')),
        for (final left in const [1, 2]) (const Offset(265, 1250), PullCounter.size, PullCounter(left: left)),
      ],
      if (asks) ...[
        for (final (inFront, text) in [(true, Rotulo.entrou), (false, Rotulo.ficou), (null, '${Rotulo.soltaramCedo.$1} ${Rotulo.soltaramCedo.$2}')])
          (FrontPlate.origin, FrontPlate.size, FrontPlate(inFront: inFront, text: text)),
        (BeatMarks.origin, BeatMarks.size, const BeatMarks(beat: 0)),
        // All that the lid of either window ever says.
        for (final (whose, hint) in [
          for (final n in widget.names) (n, Rotulo.esteEhDe(n)),
          for (final whose in [widget.names[0], if (m == GameMode.house && step.under(Cellar.mirror)) Rotulo.esteEhSeu]) ...[
            if (whose == Rotulo.esteEhSeu) (whose, whose),
            (whose, Rotulo.volte),
            if (step.under(Cellar.blink)) (whose, Rotulo.quemEntra),
          ],
        ])
          (PeekPad.origin, PeekPad.size, PeekPad(known: const [], open: false, boxed: true, mirror: whose == Rotulo.esteEhSeu, whose: whose, hint: hint, onHold: none)),
        if (leaf != null) (StepCard.origin, StepCard.size, LeafCard(day: leaf, art: widget.leafArt)),
        if (m == GameMode.house && step != Cellar.door)
          for (final c in leaf != null ? Cellar.values.skip(1) : [step]) ...[
            (StepCard.origin, StepCard.size, StepCard(step: c)),
            (StepSeal.origin, StepSeal.size, StepSeal(step: c)),
            (StepNote.origin, StepNote.sizeOf(c), StepNote(depth: c)),
          ],
      ],
      // And the cord of the blind, for whoever may get to see it.
      if (m == GameMode.house && step == Cellar.bottom) ...[
        for (final lefty in widget.leftHanded.toSet()) (Offset.zero, CordTag.size, CordTag(leftHanded: lefty)),
        for (final prompt in [null, Rotulo.cartaFaltaVoce, for (final n in widget.names) Rotulo.falta(n)])
          (const Offset(60, 2080), SeatPlate.size, SeatPlate(name: widget.names.first, mood: SeatMood.active, state: Rotulo.puxemCorda, prompt: prompt)),
      ],
      // Last of all, what the last candle leaves in front of people. After the leaf of the day
      // comes a match like any other, and no curtain between the two.
      if (leaf != null) ...[
        _ahead((ratio) => LeafResult.prepare(ratio, day: leaf, art: widget.leafArt)),
        for (final dawn in const [false, true]) (EndBill.origin, EndBill.sheet, LeafResult.blank(dawn)),
      ],
      if (widget.treat) _ahead((ratio) => HouseStamp.prepare(ratio, Rotulo.perdeu)),
      if (widget.hanging case (:final day, :final wait)?) (EndBill.origin + const Offset(60, 468), LeafTag.size, LeafTag(day: day, wait: wait, beside: wait != null)),
      ...EndBill.buttons(change: Rotulo.trocarModo, leave: Rotulo.sair),
      for (final won in const [true, false]) (EndBill.origin, EndBill.sheet, m == GameMode.house ? PairResult.blank(won) : SeatResult.blank(won)),
      for (final w in [Rotulo.revanche, if (m == GameMode.house && step.next != null) Rotulo.descer])
        (bigMark - const Offset(bigMarkRadius, bigMarkRadius), const Size.square(bigMarkRadius * 2), ThumbMark(radius: bigMarkRadius, label: w)),
      if (m == GameMode.house)
        for (final beside in const [false, true]) (EndBill.origin + const Offset(60, 468), StepTag.size, StepTag(opened: step.next, beside: beside)),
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
              child: TickerMode(
                enabled: false,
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
        ),
      );
    },
  );
}
