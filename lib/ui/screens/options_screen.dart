import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../app/options.dart';
import '../../content/rotulos.dart';
import '../bakery.dart';
import '../buttons.dart';
import '../controls.dart';
import '../core_space.dart';
import '../icons.dart';
import '../lettering.dart';
import '../motion.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';
import '../worked.dart';
import 'lamp_wick.dart';
import 'shared.dart';

/// The switchboard behind the bar: every plank is one setting, burnt into the
/// wood, with an iron bolt beside it. Transparent over the room.
class OptionsScreen extends StatelessWidget {
  final OptionsData value;
  final ValueChanged<OptionsData> onChanged;
  final VoidCallback onBack;

  /// Shows the advice of the first match again; the plank is missing when null.
  final VoidCallback? onResetHints;

  /// Whether some letter is still sealed. With all of them open, there is
  /// nothing left to set free and the plank goes away.
  final bool drawer;

  /// The table under the light of [value], for the window over the lamp. Without it
  /// there is only the lamp.
  final Widget? proof;
  const OptionsScreen({super.key, required this.value, required this.onChanged, required this.onBack, this.onResetHints, this.drawer = true, this.proof});

  @override
  Widget build(BuildContext context) => CoreFit(
    builder: (context, core) {
      final v = value, top = core.safe.top + 30 + ScreenHead.height;
      void left(int p, bool on) => onChanged(v.copyWith(leftHanded: [for (var i = 0; i < 2; i++) i == p ? on : v.leftHanded[i]]));
      final planks = <Widget>[
        _Plank(Rotulo.efeitos, glyph: v.sound ? Glyph.sound : Glyph.soundOff, on: v.sound, onChanged: (b) => onChanged(v.copyWith(sound: b))),
        _Plank(Rotulo.musica, glyph: v.music ? Glyph.music : Glyph.musicOff, on: v.music, onChanged: (b) => onChanged(v.copyWith(music: b))),
        _Plank(Rotulo.falasDaMesa, glyph: Glyph.pencil, on: v.voice, onChanged: (b) => onChanged(v.copyWith(voice: b))),
        _Plank(Rotulo.vibracao, glyph: v.haptics ? Glyph.vibration : Glyph.vibrationOff, on: v.haptics, onChanged: (b) => onChanged(v.copyWith(haptics: b))),
        const SizedBox(height: 22),
        _Plank(
          Rotulo.luzDaMesa,
          detail: Rotulo.luzDaMesaDetalhe(v.light),
          height: 270 + (proof == null ? 0 : 306),
          below: Column(
            spacing: 14,
            children: [
              if (proof case final table?) SizedBox(height: 292, child: BoardWindow(child: table)),
              LampWick(value: v.light, label: Rotulo.luzDaMesa, means: Rotulo.luzDaMesaDetalhe, onChanged: (n) => onChanged(v.copyWith(light: n))),
            ],
          ),
        ),
        _Plank(
          Rotulo.disputas,
          detail: v.byLuck ? Rotulo.naSorteDetalhe : Rotulo.naMaoDetalhe,
          height: 290,
          below: SortPicker<bool>(
            label: Rotulo.disputas,
            value: v.byLuck,
            height: 126,
            sorts: const [Sort(false, Rotulo.naMao, glyph: Glyph.quickDraw), Sort(true, Rotulo.naSorte, glyph: Glyph.chance)],
            onChanged: (b) => onChanged(v.copyWith(byLuck: b)),
          ),
        ),
        _Plank(Rotulo.contagemSempre, glyph: Glyph.shellLive, on: v.alwaysCount, onChanged: (b) => onChanged(v.copyWith(alwaysCount: b))),
        _Plank(Rotulo.tocarParaAtirar, detail: Rotulo.tocarParaAtirarDetalhe, glyph: Glyph.hand, on: v.tapToArm, onChanged: (b) => onChanged(v.copyWith(tapToArm: b))),
        _Plank(
          Rotulo.maoEsquerda,
          height: 222,
          below: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final (p, side) in const [Rotulo.desteLado, Rotulo.doOutroLado].indexed)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 18,
                  children: [
                    WorkedText(side, style: Face.body(38, weight: 700, height: 1.06), craft: Craft.burnt, maxWidth: 176, maxLines: 2),
                    BoltSwitch(value: v.leftHanded[p], label: '${Rotulo.maoEsquerda}, $side', onChanged: (on) => left(p, on)),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _Plank(Rotulo.tremor, glyph: Glyph.spin, on: v.shake, onChanged: (b) => onChanged(v.copyWith(shake: b))),
        _Plank(Rotulo.clarao, detail: Rotulo.claraoDetalhe, glyph: Glyph.flash, on: v.flashes, onChanged: (b) => onChanged(v.copyWith(flashes: b))),
        if (drawer) ...[
          const SizedBox(height: 22),
          _Plank(Rotulo.abrirGaveta, detail: v.openDrawer ? Rotulo.gavetaAberta : Rotulo.abrirGavetaDetalhe, glyph: Glyph.key, on: v.openDrawer, onChanged: (b) => onChanged(v.copyWith(openDrawer: b))),
        ],
        if (onResetHints != null) ...[
          const SizedBox(height: 34),
          _Again(onResetHints!),
        ],
      ];
      return Stack(
        children: [
          Positioned.fill(
            child: _Rack(
              top: top,
              padding: EdgeInsets.fromLTRB(core.left + 44, top + 34, core.left + 44, core.safe.bottom + 90),
              children: [
                for (final (i, p) in planks.indexed) Entrance(order: i > 9 ? 9 : i, distance: 120, lean: i.isEven ? .012 : -.012, child: p),
              ],
            ),
          ),
          Positioned(left: core.left, width: 1000, top: core.safe.top + 30, child: ScreenHead(title: Rotulo.opcoes, onBack: onBack)),
        ],
      );
    },
  );
}

/// The boards go up behind the title, into the dark.
class _Rack extends StatefulWidget {
  /// Where the title ends.
  final double top;
  final EdgeInsets padding;
  final List<Widget> children;
  const _Rack({required this.top, required this.padding, required this.children});

  @override
  State<_Rack> createState() => _RackState();
}

class _RackState extends State<_Rack> {
  final _at = ScrollController();

  @override
  void dispose() {
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: ScrollConfiguration(
          behavior: const _Heavy(),
          child: SingleChildScrollView(controller: _at, padding: widget.padding, child: Column(children: widget.children)),
        ),
      ),
      Positioned(left: 0, right: 0, top: 0, height: widget.top + 60, child: const Dusk()),
      Positioned(left: 0, right: 0, top: 0, height: widget.top + 40, child: IgnorePointer(child: CustomPaint(painter: _Shade(_at)))),
      Positioned(left: 0, right: 0, bottom: 0, height: 120, child: const Dusk(up: true)),
    ],
  );
}

/// Nothing while the boards are at rest; a few steps up, and none of them can be
/// read behind the title any more.
class _Shade extends CustomPainter {
  final ScrollController at;
  _Shade(this.at) : super(repaint: at);

  @override
  void paint(Canvas canvas, Size size) {
    final k = at.hasClients ? (at.offset / 60).clamp(0.0, 1.0) : 0.0;
    if (k == 0) return;
    canvas.drawRect(Offset.zero & size, Paint()
      ..color = Color.fromRGBO(0, 0, 0, k)
      ..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height), const [Color(0xFC070302), Color(0xF5070302), Color(0x00070302)], [0, 1 - 62 / size.height, 1]));
  }

  @override
  bool shouldRepaint(_Shade old) => old.at != at;
}

/// Drags like a board on a rope, without glow at the ends.
class _Heavy extends ScrollBehavior {
  const _Heavy();

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;

  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) => child;

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => const BouncingScrollPhysics();
}

/// One board of 912 with its setting burnt in. The whole board is the switch.
class _Plank extends StatelessWidget {
  final String label;
  final String? detail;
  final Glyph? glyph;
  final bool? on;
  final ValueChanged<bool>? onChanged;

  /// Controls that need the full width, under the label.
  final Widget? below;
  final double? height;
  const _Plank(this.label, {this.detail, this.glyph, this.on, this.onChanged, this.below, this.height});

  @override
  Widget build(BuildContext context) {
    final h = height ?? (detail == null ? 124.0 : 166.0), seed = label.codeUnits.fold(7, (a, b) => (a * 31 + b) & 0xffff), wide = on == null ? 830.0 : 560.0;
    void flip() {
      UiSounds.play(on! ? UiCue.boltOff : UiCue.boltOn);
      onChanged!(!on!);
    }

    final words = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WorkedText(label, style: Face.body(43, weight: 760, height: 1.1), craft: Craft.burnt, maxWidth: wide),
        if (detail != null) WorkedText(detail!, style: Face.body(34.5, weight: 640, height: 1.12), craft: Craft.burnt, maxWidth: wide, maxHeight: 80, maxLines: 2),
      ],
    );
    // One switch for the ear too, not a board, a word and a bolt.
    Widget heard(Widget board) => on == null ? board : Semantics(toggled: on, label: [label, ?detail].join('. '), onTap: flip, excludeSemantics: true, child: board);
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: RepaintBoundary(
        child: heard(GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: on == null ? null : flip,
          child: SizedBox(
            height: h,
            child: Baked(
              bakeKey: ('plank', seed),
              bleed: const EdgeInsets.fromLTRB(26, 10, 26, 36),
              paint: (c, s) {
                final shape = PlateShape(Offset.zero & s, corner: 7, cut: Cut.chamfer);
                paintShadow(c, shape.at(), lift: 9);
                paintWood(c, shape, seed: seed, planks: 1, depth: 9, pale: 1);
                for (final (x, y) in [(17.0, 17.0), (s.width - 17, 17.0), (17.0, s.height - 17), (s.width - 17, s.height - 17)]) {
                  paintScrew(c, Offset(x, y), 6.5, turn: seed + x + y, metal: Metal.iron);
                }
              },
              child: below != null
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(40, 14, 40, 20),
                      child: Column(children: [Expanded(child: Align(alignment: Alignment.centerLeft, child: words)), below!]),
                    )
                  : Row(
                      children: [
                        const SizedBox(width: 40),
                        if (glyph != null) GlyphIcon(glyph!, size: 58, color: const Color(0xFF2A1004), craft: Craft.burnt),
                        const SizedBox(width: 26),
                        Expanded(child: words),
                        if (on != null) BoltSwitch(value: on!, label: label, onChanged: onChanged!),
                        const SizedBox(width: 36),
                      ],
                    ),
            ),
          ),
        )),
      ),
    );
  }
}

/// Lead plate that brings the advice back, and says that it did.
class _Again extends StatefulWidget {
  final VoidCallback onTap;
  const _Again(this.onTap);

  @override
  State<_Again> createState() => _AgainState();
}

class _AgainState extends State<_Again> {
  bool _done = false;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 18,
    children: [
      SizedBox(
        width: 760,
        child: PlateButton(
          label: Rotulo.reverDicas,
          kind: PlateKind.secondary,
          height: 124,
          letter: 54,
          onTap: _done
              ? null
              : () {
                  widget.onTap();
                  setState(() => _done = true);
                },
        ),
      ),
      SizedBox(
        height: 46,
        child: _done ? Entrance(distance: 20, child: WorkedText(Rotulo.dicasDeVolta, style: Face.body(36, weight: 640, italic: true), craft: Craft.night, maxWidth: 800)) : null,
      ),
    ],
  );
}
