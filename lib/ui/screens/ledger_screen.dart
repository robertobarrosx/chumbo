import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart' hide Page;

import '../../content/carta_de_voces.dart';
import '../../content/cartas.dart';
import '../../content/modos.dart';
import '../../content/rotulos.dart';
import '../../game/day.dart';
import '../../game/ledger.dart';
import '../../game/letters.dart';
import '../../game/rules.dart' show Cellar;
import '../bakery.dart';
import '../buttons.dart';
import '../core_space.dart';
import '../deck.dart';
import '../grit.dart';
import '../hold.dart';
import '../hud/thumb_mark.dart';
import '../leaf.dart';
import '../lettering.dart';
import '../letters/debt_slips.dart';
import '../letters/drawer.dart';
import '../letters/letter_sheet.dart';
import '../letters/own_reader.dart';
import '../letters/own_things.dart';
import '../letters/own_writer.dart';
import '../motion.dart';
import '../ornaments.dart';
import '../shells.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'calendar_card.dart';
import 'cold_stub.dart';
import 'house_account.dart';
import 'leaf_calendar.dart';
import 'overleaf.dart';
import 'pair_numbers.dart';
import 'shared.dart';

/// The ledger of the house, on a waiter's pad: one sheet for every pair, newest
/// first, scored like a card game on a paper bag. Holding a thumb on a sheet
/// tears it out, and on a debt strikes it out; that is all this screen writes.
///
/// Under the table there is the drawer with the letters. Pulling it out slides
/// the table away, and there they are to be read again.
class LedgerScreen extends StatefulWidget {
  final Ledger ledger;
  final VoidCallback onBack, onChanged;

  /// Somebody claims the rematch of a page. Without it there is no button.
  final void Function(String a, String b)? onRematch;

  /// Sprite of the spent shell on the table (lying, brass to the left, 9:4), so
  /// the trophy is the same thing here and there. Painted when null.
  final ui.Image? capsule;

  /// Sprite of what a letter brought, square, for the card that shows it.
  /// Painted where there is none.
  final ui.Image? Function(Gift gift)? picture;

  /// The way to the stock of the gun with its tacks, on a stud that has eight of
  /// them: [tack] is their picture.
  final VoidCallback? onStock;
  final ui.Image? tack;

  /// The candle of [ColdStub], for people who have won at the bottom of the cellar.
  final Widget Function(double flare)? flame;

  /// A tap strikes out a debt and seals a letter, instead of holding (`Option.tapToShoot`).
  final bool tapToPay;

  /// The day it is, for the calendar of a pair; without it, the one of the phone. And the
  /// pictures of its leaves.
  final Day? today;
  final LeafArt? leafArt;
  const LedgerScreen({super.key, required this.ledger, required this.onBack, required this.onChanged, this.onRematch, this.capsule, this.picture, this.onStock, this.tack, this.flame, this.tapToPay = false, this.today, this.leafArt});

  @override
  State<LedgerScreen> createState() => LedgerScreenState();
}

class LedgerScreenState extends State<LedgerScreen> with TickerProviderStateMixin {
  int _at = 0;

  /// How far the drawer is out, the jolt of one that does not give, and the
  /// letter on its way to somebody's hand.
  late final _pull = AnimationController(vsync: this, duration: const Duration(milliseconds: 620));
  late final _jolt = AnimationController(vsync: this, duration: const Duration(milliseconds: 460));
  late final _lift = AnimationController(vsync: this, duration: const Duration(milliseconds: 520), reverseDuration: const Duration(milliseconds: 380));

  /// Out, or on its way out. What is in it gets ready as soon as a finger is on
  /// the front, so that nothing stutters when it comes.
  bool _open = false, _ready = false;
  (Gift, LetterSpot)? _held;

  /// What the two of the open page have taken out: the blank sheet while they write, what they
  /// have sealed until it lies in its place, or the bundle while they read.
  Theirs? _out;
  final _writer = GlobalKey<OwnWriterState>(), _reader = GlobalKey<OwnReaderState>();
  bool get _writing => _out == Theirs.blank || _out == Theirs.parcel;

  /// When they sat down to write: one night for both sheets, even past midnight.
  DateTime _since = DateTime.now();

  /// For as long as it takes to read it, the front says how many matches of theirs are missing.
  Timer? _telling;

  /// It gives way after a tenth of a second and stops half a second later, which
  /// is when it is heard.
  static double _way(double t) => Curves.easeInOutCubic.transform(((t * 620 - 70) / 460).clamp(0, 1));

  /// Puts back whatever is out: the letter in the hand first, then the drawer.
  /// False when there was nothing, and only then is it time to leave.
  bool back() {
    if (_writer.currentState?.back() ?? _reader.currentState?.back() ?? false) return true;
    if (_held != null) {
      if (_lift.status == AnimationStatus.reverse) return true;
      UiSounds.sound('paper_turn', or: UiCue.cardSlide, strength: .6);
      _lift.reverse().then((_) {
        if (mounted) setState(() => _held = null);
      });
      return true;
    }
    if (!_open) return false;
    setState(() => _open = false);
    UiSounds.sound('drawer_shut', or: UiCue.boltOn);
    _pull.reverse().then((_) {
      if (mounted) setState(() => _ready = false);
    });
    return true;
  }

  /// Nobody has ever played here: there is nothing in it, and it does not open.
  bool get _stuck => widget.ledger.opened == 0 && widget.ledger.due == null;

  /// The drawer opens from inside the ledger: it is the one of the page in front.
  Ours? get _ours {
    final page = widget.ledger.recent.elementAtOrNull(_here);
    if (page == null) return null;
    final it = Ours(page, blank: widget.ledger.writes([for (final a in page.people) a.name]));
    return it.nothing ? null : it;
  }

  /// What the front says: now, or once these two have [sealed] theirs. Until they have read one
  /// it tells them that there is paper.
  String _foot({bool sealed = false}) {
    final paper = !sealed && (_ours?.blank ?? false);
    return switch (widget.ledger.matchesToNext) {
      null => paper ? CartaDeVoces.rodape : Rotulo.gavetaCompleta,
      _ when _stuck => Rotulo.gavetaVazia,
      final n when paper && _ours!.kept.isEmpty => CartaDeVoces.temPapel(n),
      0 => Rotulo.abreNaProxima,
      final n => Rotulo.faltamPartidas(n),
    };
  }

  /// Somebody comes for what [names] have in the drawer: their page goes in front, and what is in
  /// it gets ready.
  void turnTo(List<String> names) => setState(() {
    _at = math.max(0, widget.ledger.recent.indexWhere((p) => p == widget.ledger.page(names[0], names[1])));
    _ready = true;
  });

  /// The drawer comes out, if nobody has pulled it yet.
  void pull() => _open ? null : _drawer();

  void _refuse() {
    UiSounds.play(UiCue.blocked);
    _jolt.forward(from: 0);
  }

  void _drawer() {
    if (_open) {
      back();
      return;
    }
    if (_stuck) return _refuse();
    setState(() => _open = _ready = true);
    UiSounds.sound('drawer_open', or: UiCue.boltOff);
    _pull.forward().then((_) {
      if (mounted) setState(() {});
    });
  }

  void _take(Gift gift, LetterSpot from) {
    if (_held != null || _out != null || !_pull.isCompleted) return;
    UiSounds.sound('paper_open', or: UiCue.cardSlide, strength: .8);
    setState(() => _held = (gift, from));
    _lift.forward(from: 0);
  }

  /// Something of theirs. What is sealed stays where it is, and all it gives away is for how
  /// long.
  void _reach(Theirs it, LetterSpot from) {
    if (_held != null || _out != null || !_pull.isCompleted) return;
    if (it == Theirs.blank) widget.ledger.paperFound();
    if (it != Theirs.parcel) {
      return setState(() {
        _out = it;
        _since = DateTime.now();
      });
    }
    _refuse();
    _telling?.cancel();
    setState(() => _telling = Timer(const Duration(milliseconds: 3400), () => setState(() => _telling = null)));
  }

  /// Two thumbs have been on the wax: from here on it is in the drawer.
  void _sealed(List<String> names, List<String> lines) {
    widget.ledger.write(names, lines, _since);
    setState(() {
      _out = Theirs.parcel;
      _tied = true;
    });
    widget.onChanged();
  }

  void _put() => setState(() => _out = null);

  /// Their page says something else since they have a letter.
  bool _tied = false;

  @override
  void dispose() {
    _telling?.cancel();
    _pull.dispose();
    _jolt.dispose();
    _lift.dispose();
    super.dispose();
  }

  /// The page in the middle; tearing out the last one steps back.
  int get _here => math.max(0, math.min(_at, widget.ledger.recent.length - 1));

  void _go(int i) => setState(() => _at = i);

  void _erase(Page page) {
    widget.ledger.erase(page);
    setState(() => _at = _here);
    widget.onChanged();
  }

  void _pay(Page page, Debt debt) {
    widget.ledger.settle(page, debt);
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) => CoreFit(
    builder: (context, core) {
      final ledger = widget.ledger, pages = ledger.recent, i = _here, tab = ledger.gifts.contains(Gift.tab);
      final top = core.safe.top + 30, under = top + ScreenHead.height + 28;
      // The table ends where the front of the drawer begins; once it is out, just
      // under the head.
      final front = 166 + 24 * core.tall + core.safe.bottom, floor = core.height - front, lip = top + ScreenHead.height + 16 + TableEdge.height;
      final belt = floor - TableEdge.height - 8 - 14 * core.tall - Belt.height;
      final h = math.min(_Plan.tallest, belt - 26 - under), at = under + (belt - 26 - under - h) * .5;
      final stub = Offset(core.left + 847, floor - TableEdge.height - 4 - ColdStub.foot);
      double edge() => ui.lerpDouble(floor, lip, _way(_pull.value))!;

      final table = Stack(
        clipBehavior: Clip.none,
        children: [
          // Under the deck: a torn sheet falls in front of it.
          if (pages.length > 1)
            Positioned(
              left: 0,
              right: 0,
              top: belt,
              // It makes room for the candle beside it.
              child: Entrance(
                order: 3,
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.only(right: ledger.bottomed ? 90 : 0),
                    child: Belt(count: pages.length, index: i, onIndex: _go, step: ledger.bottomed ? 82 : 88),
                  ),
                ),
              ),
            ),
          Positioned(
            // Stays the same deck when the belt goes away.
            key: const ValueKey('deck'),
            left: 0,
            right: 0,
            top: at,
            height: h,
            child: Entrance(
              distance: 260,
              child: Deck(
                count: math.max(1, pages.length),
                index: i,
                card: Size(_Plan.width, h),
                pitch: 850,
                onIndex: _go,
                builder: (context, k) => pages.isEmpty
                    ? _Blank(tab)
                    : _Sheet(
                        key: ObjectKey(pages[k]),
                        page: pages[k],
                        capsule: widget.capsule,
                        current: k == i,
                        tab: tab,
                        tapToPay: widget.tapToPay,
                        cellar: ledger.cellar,
                        today: widget.today ?? Day.today(),
                        leafArt: widget.leafArt,
                        onRematch: widget.onRematch,
                        onPaid: (debt) => _pay(pages[k], debt),
                        onErase: () => _erase(pages[k]),
                      ),
              ),
            ),
          ),
          if (ledger.bottomed)
            Positioned(
              left: stub.dx,
              top: stub.dy,
              child: Entrance(order: 5, child: ColdStub(candle: widget.flame, page: Rect.fromLTWH((core.width - _Plan.width) / 2, at, _Plan.width, h).shift(-stub))),
            ),
        ],
      );

      final held = _held, ours = _ours, inside = Size(core.width, floor - lip), theirs = DrawerPlan(inside, ledger.opened, ours), still = _pull.isCompleted && held == null && _out == null;
      final falta = switch (ours?.sealed) {
        final it? => CartaDeVoces.falta(it.wait),
        null => null,
      };
      DrawerFront handle(String line) => DrawerFront(key: ValueKey(line), line: line, under: core.safe.bottom, onTap: _drawer, onTouch: () => _ready || _stuck ? null : setState(() => _ready = true));
      OwnWriter writer({bool ghost = false}) => OwnWriter(
        key: ghost ? null : _writer,
        core: core,
        top: top + ScreenHead.height,
        names: ours!.names,
        night: ghost ? DateTime.now() : _since,
        from: theirs.blank!.moved(Offset(0, lip)),
        pencil: theirs.pencil!.moved(Offset(0, lip)),
        home: theirs.parcel!.moved(Offset(0, lip)),
        tap: widget.tapToPay,
        ghost: ghost,
        onSealed: (lines) => _sealed(ours.names, lines),
        onDone: _put,
      );
      return Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _pull,
              // Out of reach and out of sight, but not forgotten.
              child: IgnorePointer(ignoring: _open, child: ExcludeSemantics(excluding: _open, child: table)),
              builder: (context, child) => Offstage(offstage: _pull.isCompleted, child: Transform.translate(offset: Offset(0, edge() - floor), child: child)),
            ),
          ),
          if (_ready)
            AnimatedBuilder(
              animation: _pull,
              child: DrawerInside(
                size: inside,
                opened: ledger.opened,
                waiting: ledger.due != null,
                night: _night,
                shown: _pull.isCompleted,
                held: held?.$1,
                onRead: _take,
                onSealed: _refuse,
                ours: ours,
                // The bundle stays there while they read what was in it.
                away: _writing ? _out : null,
                onOurs: _reach,
              ),
              // The drawer stays where it is: it is the table that uncovers it.
              builder: (context, child) => Positioned(
                left: 0,
                right: 0,
                top: edge(),
                height: floor - edge(),
                child: ClipRect(
                  child: OverflowBox(alignment: Alignment.bottomCenter, minHeight: floor - lip, maxHeight: floor - lip, child: child),
                ),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: front,
            child: AnimatedBuilder(
              animation: _jolt,
              // The next line comes in over the last one, on the same wood.
              child: AnimatedSwitcher(
                duration: Pace.exit,
                switchOutCurve: const Threshold(0),
                transitionBuilder: fades,
                layoutBuilder: (now, before) => Stack(fit: StackFit.expand, children: [...before, ?now]),
                child: handle(_telling != null && falta != null ? falta : _foot()),
              ),
              builder: (context, child) {
                final t = _jolt.value, k = t == 0 ? 0.0 : (1 - t) * math.sin(t * math.pi * 7);
                return Transform.translate(offset: Offset(7 * k, 5 * k.abs()), child: child);
              },
            ),
          ),
          AnimatedBuilder(
            animation: _pull,
            child: const TableEdge(),
            builder: (context, child) => Positioned(left: 0, right: 0, top: edge() - TableEdge.height, height: TableEdge.height, child: child!),
          ),
          // The sheets go up behind the title.
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: lip - TableEdge.height,
            child: AnimatedBuilder(
              animation: _pull,
              child: const Dusk(),
              builder: (context, child) => Opacity(opacity: _way(_pull.value), child: child),
            ),
          ),
          if (held != null)
            Positioned.fill(
              child: LetterReader(
                t: _lift,
                gift: held.$1,
                night: _night,
                picture: widget.picture?.call(held.$1),
                from: LetterSpot(held.$2.at.translate(0, lip), held.$2.scale, held.$2.turn),
                room: Rect.fromLTRB(0, lip, core.width, core.height - core.safe.bottom),
                onClose: back,
              ),
            ),
          if (_out == Theirs.bundle)
            Positioned.fill(
              child: OwnReader(key: _reader, page: ours!.page, from: theirs.bundle!.moved(Offset(0, lip)), room: Rect.fromLTRB(0, lip, core.width, core.height - core.safe.bottom), onDone: _put),
            ),
          if (_writing) Positioned.fill(child: writer()),
          // Whatever they may reach for is painted by then.
          if (still && ours != null) ...[
            if (ours.blank) Positioned.fill(child: Beforehand(key: const ValueKey('blank'), child: writer(ghost: true))),
            if (falta ?? _foot(sealed: true) case final next when next != _foot()) Positioned(left: 0, right: 0, bottom: 0, height: front, child: Beforehand(key: ValueKey(next), child: handle(next))),
            if (_tied) Positioned.fill(child: Beforehand(key: const ValueKey('page'), child: table)),
            if (ours.kept.firstOrNull case final last?) Soon([for (final sheet in OwnReader.sheets(ours.page, last)) (ratio) => LetterSheet.prepare(sheet, ratio)]),
          ],
          Positioned(
            left: core.left,
            width: 1000,
            top: top,
            child: ScreenHead(
              title: _writing ? CartaDeVoces.titulo : (_open ? Rotulo.gaveta : Rotulo.caderneta),
              onBack: () {
                if (!back()) widget.onBack();
              },
              trailing: switch (widget.onStock) {
                final go? when !_open => Entrance(order: 2, arrival: Arrival.drop, child: _StockStud(widget.tack, go)),
                _ => null,
              },
            ),
          ),
        ],
      );
    },
  );

  String get _night => switch (widget.ledger.night) {
    final at? => dataDaCarta(at),
    null => '',
  };
}

/// Wood with a sun of brass tacks, as on the stock of the gun.
class _StockStud extends StatelessWidget {
  final ui.Image? tack;
  final VoidCallback onTap;
  const _StockStud(this.tack, this.onTap);

  @override
  Widget build(BuildContext context) => StudButton(
    label: Rotulo.coronha,
    onTap: onTap,
    art: (
      ('tacks', tack != null),
      (c, r) {
        final brass = Paint()..filterQuality = FilterQuality.medium;
        for (var i = 0; i < 9; i++) {
          final at = r.center + (i == 0 ? Offset.zero : Offset.fromDirection(i * math.pi / 4, r.width * .43));
          if (tack case final t?) c.drawImageRect(t, Offset.zero & Size(t.width.toDouble(), t.height.toDouble()), Rect.fromCircle(center: at, radius: 14), brass);
        }
      },
    ),
  );
}

/// Where things go on a sheet, from top to bottom. What people came for always
/// has a place: the score, the claim and one debt. The rest comes in by order as
/// long as there is room, and most of what is left goes to the score.
class _Plan {
  static const width = 800.0, tallest = 1650.0, strip = 74.0, columns = [215.0, 585.0], column = 334.0;

  /// The least that each part takes.
  static const _head = 202.0, _score = 236.0, _won = 168.0, _emblems = 166.0, _row = 60.0, _button = 150.0, _calm = 74.0;
  final double height;

  /// These two have letters: whoever tears out the page has to read at its foot that they go
  /// along.
  final bool tied;
  double get _foot => tied ? 166 : 112;

  /// Debts in sight at a time, and lines of the small table.
  int slips = 0, lines = 0;

  /// The five modes; "nobody owes a thing"; what the house won and lost, and the calendar,
  /// which take the whole page when these two never played against each other.
  bool emblems = false, calm = false;
  final HouseAccount? house;
  final LeafCalendar? leaves;
  final bool alone;

  /// The house has a line of its own, but there is no room to say all of it.
  bool brief = false;

  /// Whatever takes the whole page has a picture, unless both of them are there and would not
  /// go under each other.
  late final bool picture;

  /// Weeks of the calendar in sight, and where; or the one line that is left of it.
  int weeks = 0;
  Rect? calendar;
  double? days;

  /// It is a paper on a paper, and lies clear of everything else. The one line goes right
  /// under what the house says, which leaves [_under] below it.
  static const _air = 26.0, _under = 16.0;
  late final double names, bar, trophy, trophyEnd, debts, against, modes, rows, button, foot;

  /// [claim] keeps room for the rematch, [won] for the capsule of whoever won
  /// the last one; [due] are the debts there are, null before there was such a
  /// thing.
  _Plan(this.height, {required bool claim, bool won = true, int? due, this.house, this.leaves, this.tied = false}) : alone = !won && (house != null || leaves != null) {
    picture = alone && (house == null || leaves == null || height - _head - _foot >= 560 + LeafCalendar.heightOf(4));
    // The tally makes room for the days they came.
    final score = picture ? 560.0 : (alone ? 0.0 : _score - (leaves == null ? 0 : 12));
    var room = height - _head - score - _foot - (won ? _won : 0) - (claim ? _button : 0);
    bool take(double h) {
      if (h > room) return false;
      room -= h;
      return true;
    }

    final owed = due ?? 0;
    bool another() => slips < math.min(owed, 3) && take(DebtSlips.step);
    if (owed > 0 && take(DebtSlips.heightOf(1) + 12)) slips = 1;
    final bill = picture ? null : house, whole = bill?.height() ?? 0, least = bill?.height(brief: true) ?? 0;
    final tears = leaves != null && !(alone && house == null), most = tears ? LeafCalendar.fit(room - _air - (alone ? whole : 0)) : 0;
    // What they did yesterday comes before what the house has to say about it.
    for (var n = math.min(most, alone && tears ? leaves!.since.clamp(3, 9) : 3); n >= 2 && weeks == 0; n--) {
      if (n > 2 && LeafCalendar.heightOf(n) + _air + least > room) continue;
      if (take(LeafCalendar.heightOf(n) + _air)) weeks = n;
    }
    var line = 0.0;
    if (bill != null && take(whole)) {
      line = whole;
    } else if (bill != null && take(least)) {
      line = least;
      brief = true;
    }
    final close = line > 0 ? _under : 0.0, single = tears && weeks == 0 && take(LeafCalendar.line - close);
    emblems = !alone && take(_emblems);
    if (!alone && take(_row)) lines = 1;
    if (another()) slips = 2;
    if (lines == 1 && take(_row)) lines = 2;
    if (another()) slips = 3;
    calm = due == 0 && take(_calm);

    // From top to bottom, each with its share of what is left.
    final leaf = weeks > 0 ? LeafCalendar.heightOf(weeks) + _air : (single ? LeafCalendar.line - close : 0.0);
    final parts = [(_head, .07), (score, score > 0 ? .5 : 0.0), (won ? _won : 0.0, won ? .1 : 0.0), (slips > 0 ? DebtSlips.heightOf(slips) + 12 : 0.0, slips > 0 ? .04 : 0.0), (calm ? _calm : 0.0, calm ? .02 : 0.0), (line, line > 0 ? .05 : 0.0), (leaf, weeks > 0 ? .3 : (single ? .04 : 0.0)), (emblems ? _emblems : 0.0, emblems ? .09 : 0.0), (_row * lines, lines > 0 ? .07 : 0.0), (claim ? _button : 0.0, .06), (_foot, .03)];
    final all = parts.fold(0.0, (a, p) => a + p.$2), tops = <double>[0];
    for (final (least, share) in parts) {
      tops.add(tops.last + least + room * share / all);
    }
    double middle(int i) => (tops[i] + tops[i + 1]) / 2;
    names = strip + (tops[1] - strip) * .5;
    bar = tops[1];
    trophy = tops[2];
    trophyEnd = tops[3];
    debts = slips > 0 ? tops[3] + (tops[4] - tops[3] - DebtSlips.heightOf(slips)) * .6 : middle(4);
    against = line > 0 ? tops[5] + (tops[6] - tops[5] - line) / 2 : -1;
    if (weeks > 0) calendar = Rect.fromCenter(center: Offset(width / 2, middle(6)), width: 732, height: math.min(tops[7] - tops[6] - _air, LeafCalendar.heightOf(weeks, LeafCalendar.most)));
    if (single) days = middle(6) - (LeafCalendar.line + close) / 2;
    modes = middle(7) - 20;
    rows = middle(8) - _row * (lines - 1) / 2;
    button = middle(9);
    foot = tops[10] + (tops[11] - tops[10]) * (tied ? .5 : .42);
  }

  /// Where a picture goes when it has the page for itself.
  Rect get whole => Rect.fromLTRB(60, bar + 24, width - 60, trophyEnd - 16);

  Rect score(int side) => Rect.fromCenter(center: Offset(columns[side], (bar + trophy) / 2 + 6), width: column, height: trophy - bar - 56);
}

class _Sheet extends StatefulWidget {
  static const hold = Duration(milliseconds: 900);
  final Page page;
  final ui.Image? capsule;
  final bool current;

  /// There is such a thing as a debt by now.
  final bool tab;
  final bool tapToPay;

  /// The deepest step of the cellar that is open here.
  final Cellar cellar;
  final Day today;
  final LeafArt? leafArt;
  final void Function(String a, String b)? onRematch;
  final void Function(Debt debt) onPaid;
  final VoidCallback onErase;
  const _Sheet({super.key, required this.page, required this.capsule, required this.current, required this.tab, required this.tapToPay, required this.cellar, required this.today, required this.leafArt, required this.onRematch, required this.onPaid, required this.onErase});

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> with TickerProviderStateMixin {
  late final _rip = AnimationController(vsync: this, duration: _Sheet.hold, reverseDuration: Pace.exit)..addListener(_sound);
  late final _fall = AnimationController(vsync: this, duration: const Duration(milliseconds: 430));
  int _heard = 0;

  /// Debts when the page came up: striking one out leaves its place empty
  /// instead of moving everything else about.
  late final int _due = widget.page.debts.length;

  /// Everything else on the page is in its own save, so that is its name.
  late final String _name = jsonEncode({...widget.page.toJson()}..remove('debts'));

  /// The paper gives way in three goes.
  void _sound() {
    final n = (_rip.value * 4).floor();
    if (n > _heard && _rip.status == AnimationStatus.forward) UiSounds.play(UiCue.cardSlide, .3 + .15 * n);
    _heard = n;
  }

  bool get _gone => _fall.value > 0 || _rip.isCompleted;

  void _start() {
    if (_gone) return;
    // The whole time every time, even when the paper was still springing back.
    _rip.animateTo(1, duration: _Sheet.hold).then((_) => _tear());
  }

  void _tear() {
    if (!mounted || _fall.isAnimating) return;
    UiSounds.play(UiCue.cardLand);
    _fall.forward().then((_) => widget.onErase());
  }

  void _stop() {
    if (mounted && !_gone) _rip.reverse();
  }

  @override
  void dispose() {
    _rip.dispose();
    _fall.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final page = widget.page, owed = page.pending != null && widget.onRematch != null;
    final [a, b] = page.people;
    return LayoutBuilder(
      builder: (context, box) {
        final leaves = LeafCalendar.of(page, widget.today);
        final plan = _Plan(box.maxHeight, claim: owed, won: page.streak > 0, due: widget.tab || _due > 0 ? _due : null, house: HouseAccount.of(page, widget.cellar), leaves: leaves, tied: page.own != null || page.kept.isNotEmpty);
        final days = plan.calendar ?? (plan.days != null ? Rect.fromLTWH(60, plan.days!, 684, LeafCalendar.line) : (plan.picture && plan.house == null ? plan.whole : null));
        // What the calendar pushed off the page goes on the back of it. Where that is too small,
        // or where all there is of it is a line, it is the page that turns over.
        final rest = leaves == null || plan.alone ? null : Rest(page, modes: !plan.emblems, rows: rowsOf(page).skip(plan.lines).toList(), house: plan.against < 0 || plan.brief ? plan.house : null, phrase: plan.against >= 0);
        final more = rest != null && !rest.none, card = more && plan.calendar != null && rest.least <= plan.calendar!.height, turns = more && !card;
        final name = ('ledger', _name, _due, widget.tab, owed, widget.capsule != null, page.houseBest == null ? null : widget.cellar, leaves == null ? null : (widget.today, widget.leafArt), plan.tied);
        void art(Canvas c, Size s) => _paint(c, s, plan, page, widget.capsule, widget.leafArt, card: card, turns: turns);

        Widget front([OverleafState? it]) {
          final things = Stack(
            clipBehavior: Clip.none,
            children: [
              if (leaves != null && days != null) Positioned.fromRect(rect: days, child: Semantics(label: leaves.spoken(plan.calendar == null && plan.days == null ? leaves.weeksAlone(days) : plan.weeks))),
              if (card)
                Positioned.fromRect(
                  rect: days!,
                  child: Overleaf(
                    current: widget.current,
                    builder: (context, it) => Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(child: CalendarCard(it, leaves: leaves!, weeks: plan.weeks, rest: rest, on: days, name: name)),
                        Positioned.fill(child: OverleafTouch(it)),
                        Positioned(left: it.over ? 0 : null, right: it.over ? null : 0, top: 0, width: 150, height: 120, child: _TurnButton(it, Rotulo.virarFolhinha)),
                      ],
                    ),
                  ),
                ),
              if (it != null) ...[
                Positioned(left: 0, bottom: 0, width: 190, height: 150, child: OverleafTouch(it)),
                if (days != null) Positioned.fromRect(rect: Rect.fromCenter(center: days.center, width: days.width, height: math.max(88, days.height)), child: OverleafTouch(it)),
              ],
              if (owed)
                Positioned(
                  left: 150,
                  width: 500,
                  top: plan.button - 71,
                  child: PlateButton(label: Rotulo.revanche, onTap: () => widget.onRematch!(a.name, b.name), sweep: widget.current),
                ),
              Positioned(
                right: 44,
                width: 440,
                top: plan.foot - 58,
                height: 116,
                child: Semantics(
                  button: true,
                  label: plan.tied ? '${Rotulo.apagarPagina}. ${CartaDeVoces.vaiJunto}' : Rotulo.apagarPagina,
                  onLongPress: _start,
                  child: HoldArea(
                    slip: 44,
                    onStart: (_) => _start(),
                    onCancel: _stop,
                    builder: (_, _) => Align(
                      alignment: Alignment.centerRight,
                      child: AnimatedBuilder(
                        animation: _rip,
                        builder: (context, _) => ThumbMark(radius: 48, state: _rip.value > 0 ? ThumbState.held : ThumbState.off, progress: _rip.value),
                      ),
                    ),
                  ),
                ),
              ),
              // Last: a slip that has been paid falls over everything else.
              if (plan.slips > 0)
                Positioned(
                  left: 28,
                  top: plan.debts,
                  child: DebtSlips(page: page, slots: plan.slips, tap: widget.tapToPay, current: widget.current, onPaid: widget.onPaid),
                ),
            ],
          );
          return it == null ? Baked(bakeKey: name, bleed: _bleed, paint: art, child: things) : _Dogeared(it, bakeKey: name, paint: art, child: things);
        }

        // It comes out of the pad with everything on it, and leaves the strip behind.
        Widget torn(Widget sheet) => AnimatedBuilder(
          animation: Listenable.merge([_rip, _fall]),
          child: sheet,
          builder: (context, child) {
            final t = _rip.value, f = Curves.easeIn.transform(_fall.value);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: Transform(
                    // Hangs from the last stitch on the left as it gives way.
                    alignment: const Alignment(-.94, -.94),
                    transform: Matrix4.identity()
                      ..translateByDouble(60 * f, 2600 * f, 0, 1)
                      ..rotateZ(t * t * .052 + math.sin(t * 70) * .0016 * t * (1 - t) + .36 * f),
                    child: child,
                  ),
                ),
                Positioned(
                  left: -14,
                  right: -14,
                  top: -_Strip.over - 130 * f,
                  height: _Plan.strip + _Strip.over,
                  child: IgnorePointer(child: Opacity(opacity: 1 - f, child: _Strip(widget.tab))),
                ),
              ],
            );
          },
        );
        Widget heard(Widget child) => Semantics(container: true, explicitChildNodes: true, label: _spoken(page, plan.house), child: child);
        if (!turns) return torn(heard(front()));

        final back = _Back(plan, page, rest, leaves!), behind = (name, 'back'), size = box.biggest;
        return heard(
          Overleaf(
            current: widget.current,
            time: const Duration(milliseconds: 500),
            // Not out of the hand that is tearing it out.
            free: () => _rip.value == 0 && !_rip.isAnimating && !_gone,
            builder: (context, it) {
              const cloth = _Strip(false, back: true);
              Widget strip(Widget child) => Positioned(left: -14, right: -14, top: -_Strip.over, height: _Plan.strip + _Strip.over, child: child);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  strip(const Beforehand(child: cloth)),
                  Soon([for (var i = 0; i < 3; i++) (ratio) => _DogearPainter(it, behind, back.paint, ratio, CoreSpace.lightOf(context), back: true).part(i, size), (ratio) => arrowOf(false, ratio)]),
                  Positioned.fill(
                    child: _TwoSides(
                      it,
                      front: torn(front(it)),
                      back: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(child: _Dogeared(it, bakeKey: behind, paint: back.paint, back: true)),
                          strip(cloth),
                          if (back.calendar case final r?) Positioned.fromRect(rect: r, child: Semantics(label: leaves.spoken(back.weeks))),
                          Positioned.fill(child: OverleafTouch(it)),
                        ],
                      ),
                    ),
                  ),
                  Positioned(left: it.over ? null : 0, right: it.over ? 0 : null, bottom: 0, width: 190, height: 150, child: _TurnButton(it, Rotulo.virarPagina)),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

/// How far a page spills out of its box: that is where its shadow falls.
const _bleed = EdgeInsets.fromLTRB(56, 0, 56, 84);

/// The corner of something that turns, for whoever listens to it.
class _TurnButton extends StatelessWidget {
  final OverleafState it;
  final String label;
  const _TurnButton(this.it, this.label);

  @override
  Widget build(BuildContext context) => Semantics(button: true, label: label, onTap: it.turn, child: const SizedBox.expand());
}

/// A page that turns over: like any other, but for the corner at its foot that will not lie
/// flat, and the next one of the pad under that. It is the same corner on both sides, so on the
/// [back] it is on the right.
class _Dogeared extends StatelessWidget {
  final OverleafState it;
  final Object bakeKey;
  final void Function(Canvas c, Size s) paint;
  final bool back;
  final Widget? child;
  const _Dogeared(this.it, {required this.bakeKey, required this.paint, this.back = false, this.child});

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _DogearPainter(it, bakeKey, paint, CoreSpace.ratioOf(context), CoreSpace.lightOf(context), back: back), child: child);
}

class _DogearPainter extends CustomPainter {
  final OverleafState it;
  final Object bakeKey;
  final void Function(Canvas c, Size s) art;
  final double ratio;
  final Color light;
  final bool back;
  _DogearPainter(this.it, this.bakeKey, this.art, this.ratio, this.light, {required this.back}) : super(repaint: Listenable.merge([it.moves, Grit.epoch]));

  static Rect _sheet(Size s) => Rect.fromLTRB(0, 34, s.width, s.height);

  /// All it is made of: the page, the next one as far as it shows under the corner, and the
  /// other side of the corner as one would see it from there, which is the wrong way round.
  Side part(int i, Size s) {
    final all = _bleed.inflateRect(Offset.zero & s), high = s.height - 200;
    final on = [
      all,
      back ? Rect.fromLTRB(s.width - 200, high, all.right, all.bottom) : Rect.fromLTRB(all.left, high, 200, all.bottom),
      back ? Rect.fromLTRB(-6, high, 200, s.height + 6) : Rect.fromLTRB(s.width - 200, high, s.width + 6, s.height + 6),
    ][i];
    return (
      on: on,
      picture: Bakery.get(i == 0 ? bakeKey : ('ledger corner', i, back, s.height.round()), on, ratio, (c) => i == 0 ? art(c, s) : (i == 1 ? _paper(c, s, 11, shadow: false) : paintPaper(c, _sheet(s), seed: 531, age: .5, thickness: 0, shadow: false))),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final page = part(0, size), sheet = _sheet(size);
    Bakery.draw(canvas, Bakery.get(('ledger shade', size.height.round()), page.on, ratio * .5, (c) => paintShadow(c, _nextSheet(sheet, 11), lift: 22)), page.on, light: light);
    if (it.corner <= .02) return Bakery.draw(canvas, page.picture, page.on, light: light);
    final curl = Curl(sheet, back ? sheet.bottomRight : sheet.bottomLeft, it.corner), next = part(1, size);
    canvas
      ..save()
      ..clipPath(curl.gap(page.on));
    Bakery.draw(canvas, next.picture, next.on, light: light);
    canvas
      ..restore()
      ..save()
      ..clipPath(curl.flat(page.on));
    Bakery.draw(canvas, page.picture, page.on, light: light);
    canvas.restore();
    curl.paint(canvas, part(2, size), light: light);
    drawArrow(canvas, curl, ratio, light);
  }

  @override
  bool shouldRepaint(_DogearPainter old) => old.bakeKey != bakeKey || old.ratio != ratio || old.light != light || old.it != it;
}

/// The whole pad turned over in the hand, strip and all. The side that is away keeps what it
/// was doing, out of sight.
class _TwoSides extends StatelessWidget {
  final OverleafState it;
  final Widget front, back;
  const _TwoSides(this.it, {required this.front, required this.back});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => AnimatedBuilder(
      animation: it.going,
      builder: (context, _) {
        final fading = it.turning && it.faint, t = it.turning && !fading ? overWay(it.way) : 0.0, angle = math.pi * t, light = CoreSpace.lightOf(context), up = it.over != t >= .5;
        final (old, young) = it.fade;
        Widget side(bool which) {
          final other = which != it.over;
          return Positioned.fill(
            key: ValueKey(which),
            child: Offstage(
              offstage: !fading && up != which,
              child: Opacity(
                opacity: fading ? (other ? young : old) : 1,
                child: Transform(
                  transform: t == 0 ? Matrix4.identity() : turned(box.biggest.center(Offset.zero), angle, other: other),
                  child: CoreSpace(pixelRatio: CoreSpace.ratioOf(context), light: t == 0 ? light : turnLight(angle, light), child: which ? back : front),
                ),
              ),
            ),
          );
        }

        return IgnorePointer(
          ignoring: it.turning,
          child: Stack(clipBehavior: Clip.none, children: [side(it.over), side(!it.over)]),
        );
      },
    ),
  );
}

/// What is on the other side of a page: the names once more, and under them, as large as they
/// go, the numbers that had no room. With them the calendar, where the page had to make do
/// with a line of it.
class _Back {
  static const _gap = 26.0, _foot = 100.0, _modes = 152.0, _row = 60.0;
  final _Plan plan;
  final Page page;
  final Rest rest;
  final LeafCalendar leaves;
  _Back(this.plan, this.page, this.rest, this.leaves);

  late final double _room = plan.height - _foot - plan.bar - _gap - (rest.modes ? _modes + _gap : 0) - (rest.rows.isEmpty ? 0 : _row * rest.rows.length + _gap);
  late final double _house = rest.house == null ? 0 : rest.house!.height() + _gap;
  late final int weeks = plan.weeks > 0 ? 0 : math.min(LeafCalendar.fit(_room - _house - _gap), leaves.since.clamp(3, 6));

  /// The house gets its picture where there is no calendar beside it.
  late final bool _picture = weeks == 0 && rest.house != null && _room - _gap >= 520;
  late final double _spare = _picture ? 0 : math.max(0, _room - _house - (weeks > 0 ? LeafCalendar.heightOf(weeks) + _gap : 0));
  late final double _air = _spare / ((rest.house == null ? 0 : 1) + (weeks > 0 ? 1 : 0) + (rest.modes ? 1 : 0) + (rest.rows.isEmpty ? 0 : 1) + 1);
  late final double _top = plan.bar + _gap + _air + (_picture ? _room - _gap : _house) + (_picture ? _gap : (rest.house == null ? 0 : _air));
  late final Rect? calendar = weeks == 0 ? null : Rect.fromLTWH(34, _top, 732, LeafCalendar.heightOf(weeks));

  void paint(Canvas c, Size s) {
    _paper(c, s, 11, shadow: false);
    _rules(c, s, plan, plan.bar);
    for (final (i, who) in page.people.indexed) {
      final name = Label(who.name, Face.title(98), maxWidth: _Plan.column - 6);
      name.paint(c, name.centredOn(Offset(_Plan.columns[i], plan.names)), Craft.letterpress);
    }
    final from = plan.bar + _gap + _air;
    if (rest.house case final h?) _picture ? h.paintAlone(c, Rect.fromLTWH(60, from, 680, _room - _gap)) : h.paint(c, from);
    var y = _top;
    if (calendar case final r?) {
      leaves.paint(c, r, weeks);
      y = r.bottom + _gap + _air;
    }
    if (rest.modes) {
      paintModes(c, y + 68, page);
      y += _modes + _gap + _air;
    }
    paintRows(c, y + _row / 2, rest.rows);
  }
}

/// What is left of a pad with every sheet torn out, or not started yet.
class _Blank extends StatelessWidget {
  final bool tab;
  const _Blank(this.tab);

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '${Rotulo.cadernetaVazia} ${Rotulo.visitaDetalhe}.',
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Baked(
            bakeKey: 'ledger blank',
            bleed: const EdgeInsets.fromLTRB(56, 0, 56, 84),
            paint: (c, s) {
              _paper(c, s, 5, ring: Offset(196, s.height - 230));
              final plan = _Plan(s.height, claim: true), mid = plan.trophy - 40;
              _rules(c, s, plan, mid - 210);
              // Two lines waiting for two names.
              for (final x in _Plan.columns) {
                final l = Rect.fromCenter(center: Offset(x, plan.names + 26), width: 280, height: 4);
                work(c, l, (cv, p) => cv.drawRect(l, p), Craft.letterpress, color: Tone.inkSoft, size: 30);
              }
              final say = Label(Rotulo.cadernetaVazia, Face.title(84), maxWidth: 620, maxLines: 3, align: TextAlign.center);
              say.paint(c, Offset(400 - say.width / 2, mid - say.height * .42), Craft.pencil);
              final y = mid + say.height * .58 + 44, rule = rulePath(Offset(400, y), 420);
              work(c, Rect.fromLTWH(180, y - 12, 440, 24), (cv, p) => cv.drawPath(rule, p), Craft.letterpress, color: Tone.redInk, size: 30);
              final how = Label(Rotulo.visitaDetalhe, Face.body(39, weight: 640, italic: true), maxWidth: 560, maxLines: 2, align: TextAlign.center);
              how.paint(c, Offset(400 - how.width / 2, y + 42), Craft.letterpress);
              _pencil(c, Offset(292, s.height - 128), -.34, 470);
            },
          ),
        ),
        Positioned(left: -14, right: -14, top: -_Strip.over, height: _Plan.strip + _Strip.over, child: _Strip(tab)),
      ],
    ),
  );
}

/// Book cloth sewn over the top of the pad, with a tack at each end and the
/// one sign no bar in Brazil goes without: "tomorrow we give credit". After the
/// second letter, tomorrow is here.
class _Strip extends StatelessWidget {
  static const over = 20.0;
  final bool tab;

  /// From behind it is only cloth.
  final bool back;
  const _Strip(this.tab, {this.back = false});

  @override
  Widget build(BuildContext context) => Baked(
    bakeKey: back ? 'ledger strip back' : ('ledger strip', tab),
    bleed: const EdgeInsets.fromLTRB(26, 14, 26, 40),
    paint: (c, s) {
      final r = Offset.zero & s, shape = Path()..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(9)));
      paintShadow(c, shape, lift: 12);
      c.drawPath(shape.shift(const Offset(0, 4)), Paint()..color = const Color(0xFF17060A));
      c.save();
      c.clipPath(shape);
      c.drawRect(r, Paint()..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFF7C2420), Color(0xFF551413), Color(0xFF330A0C)], const [0, .5, 1]));
      c.drawRect(r, grit(Grit.grain, BlendMode.overlay, .8, sx: 1.1));
      c.drawRect(r, grit(Grit.brushed, BlendMode.softLight, .4, sx: 1.2, sy: 1.2, turn: 1.57));
      c.drawRect(r, grit(Grit.cloud, BlendMode.multiply, .5, sx: 2.4, sy: 1.2, tint: const Color(0xFF1C0506)));
      c.drawRect(Rect.fromLTWH(0, 0, s.width, 2.5), Paint()..color = const Color(0x59FFC9A8));
      c.restore();
      final seam = Path();
      for (var x = 66.0; x < s.width - 78; x += 25) {
        seam.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, s.height - 21, 16, 5), const Radius.circular(2.5)));
      }
      work(c, Rect.fromLTWH(50, s.height - 27, s.width - 100, 18), (cv, p) => cv.drawPath(seam, p), Craft.stitched, size: 30);
      if (!back) {
        final say = Label(tab ? Rotulo.fiadoHoje : Rotulo.fiado, Face.title(50, spacing: 3), maxWidth: s.width - 140);
        say.paint(c, say.centredOn(Offset(s.width / 2, s.height / 2 - 8)), Craft.stitched);
      }
      for (final x in [34.0, s.width - 34]) {
        paintScrew(c, Offset(x, s.height / 2 + 1), 13, turn: x);
      }
    },
  );
}

/// One that turns has its [shadow] apart, or its corner would cut it in two.
void _paper(Canvas c, Size s, int seed, {Offset? ring, bool shadow = true}) {
  final r = Rect.fromLTRB(0, 34, s.width, s.height), under = _nextSheet(r, seed);
  // The next sheet of the pad shows at the edges.
  if (shadow) paintShadow(c, under, lift: 22);
  c.drawPath(under, Paint()..color = const Color(0xFFA98A57));
  paintPaper(c, r, seed: 520 + seed, torn: const {AxisDirection.up}, age: .7, thickness: 3, shadow: false, ring: ring);
}

Path _nextSheet(Rect r, int seed) => sheetPath(r.translate(5, 5), 700 + seed, wear: 1.8, torn: const {AxisDirection.up});

/// Pale printed lines, and the red T where the score goes. [end] is the foot of
/// the T.
void _rules(Canvas c, Size s, _Plan plan, double end) {
  final blue = Path(), red = Path(), page = Offset.zero & s;
  for (var y = plan.bar + 58; y < s.height - 30; y += 58) {
    blue.addRect(Rect.fromLTRB(26, y, s.width - 26, y + 1.8));
  }
  work(c, page, (cv, p) => cv.drawPath(blue, p), Craft.letterpress, color: const Color(0x6B5C7C8C), size: 30);
  for (final (o, w) in const [(-4.5, 4.0), (3.0, 1.8)]) {
    red
      ..addRect(Rect.fromLTRB(40, plan.bar + o, s.width - 40, plan.bar + o + w))
      ..addRect(Rect.fromLTRB(s.width / 2 + o, plan.bar, s.width / 2 + o + w, end));
  }
  work(c, page, (cv, p) => cv.drawPath(red, p), Craft.letterpress, color: Tone.redInk, size: 40);
}

/// [card] is a page whose calendar is a paper of its own, and [turns] one that turns over: its
/// date makes room for the corner.
void _paint(Canvas c, Size s, _Plan plan, Page page, ui.Image? capsule, LeafArt? leafArt, {bool card = false, bool turns = false}) {
  final seed = page.people.fold(7, (a, p) => p.name.codeUnits.fold(a, (a, b) => (a * 31 + b) & 0xffff));
  _paper(c, s, seed % 97, ring: seed % 3 == 0 ? Offset(170 + seed % 5 * 110, s.height - 220) : null, shadow: !turns);
  _rules(c, s, plan, plan.alone ? plan.bar : plan.trophyEnd - 20);
  final holder = page.streak > 0 ? page[page.holder] : null;
  for (final (i, who) in page.people.indexed) {
    final x = _Plan.columns[i], name = Label(who.name, Face.title(98), maxWidth: _Plan.column - 6);
    name.paint(c, name.centredOn(Offset(x, plan.names)), Craft.letterpress);
    if (plan.alone) continue;
    _score(c, plan.score(i), who.wins, seed + i * 13);

    final at = Offset(x, (plan.trophy + plan.trophyEnd) / 2 - 14);
    if (identical(who, holder)) {
      _capsule(c, at.translate(0, -26), 272, page.streak - 1, capsule, i == 0 ? -.07 : .06);
      final run = Label(Rotulo.seguidas(page.streak), Face.body(36, weight: 760), maxWidth: _Plan.column);
      run.paint(c, Offset(x - run.width / 2, at.dy + 40), Craft.letterpress);
    } else if (page.pending != null) {
      _claim(c, at.translate(0, 4), Rotulo.revanchePendente(who.name), i == 0 ? -.035 : .03, seed);
    }
  }
  if (plan.calm) {
    final say = Label(Rotulo.nadaEmAberto, Face.body(38, weight: 640, italic: true), maxWidth: 640), beads = Path();
    say.paint(c, Offset(400 - say.width / 2, plan.debts - say.height / 2), Craft.letterpress, color: Tone.inkSoft);
    for (final side in const [-1.0, 1.0]) {
      beads.addPath(lozenge(Offset(400 + side * (say.width / 2 + 36), plan.debts + 1), 9, 16), Offset.zero);
    }
    work(c, Rect.fromLTRB(40, plan.debts - 20, 760, plan.debts + 20), (cv, p) => cv.drawPath(beads, p), Craft.letterpress, color: Tone.redInk, size: 30);
  }
  if (plan.picture) plan.house == null ? plan.leaves!.paintAlone(c, plan.whole, leafArt) : plan.house!.paintAlone(c, plan.whole);
  if (plan.against > 0) plan.house!.paint(c, plan.against, brief: plan.brief);
  if (plan.calendar case final r? when !card) plan.leaves!.paint(c, r, plan.weeks);
  if (plan.days case final y?) plan.leaves!.paintLine(c, y);
  if (plan.emblems) paintModes(c, plan.modes, page);
  paintRows(c, plan.rows, rowsOf(page).take(plan.lines).toList());

  // When it was last settled, with the date stamp of the house.
  if (page.last case final l?) {
    const months = ['JAN', 'FEV', 'MAR', 'ABR', 'MAI', 'JUN', 'JUL', 'AGO', 'SET', 'OUT', 'NOV', 'DEZ'];
    final day = Label('${l.at.day.toString().padLeft(2, '0')} ${months[l.at.month - 1]} ${(l.at.year % 100).toString().padLeft(2, '0')}', Face.body(36, weight: 820, spacing: turns ? 0 : 2)), box = Rect.fromCenter(center: Offset.zero, width: day.width + (turns ? 28 : 40), height: 58);
    c.save();
    c.translate((turns && !plan.tied ? 82 : 48) + box.width / 2, plan.foot - (plan.tied ? 50 : 0));
    c.rotate(-.04);
    work(c, box, (cv, p) {
      day.stampAt(Offset(-day.width / 2, -day.height / 2))(cv, p);
      cv.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(7)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5
          ..color = p.color
          ..maskFilter = p.maskFilter
          ..blendMode = p.blendMode,
      );
    }, Craft.rubber, color: const Color(0xFF27406B), size: 34);
    c.restore();
  }
  final by = s.width - 44 - 96 - 18, style = Face.body(34.5, weight: 660, italic: true), tear = Label(Rotulo.apagarPagina, style, maxWidth: 344), along = plan.tied ? Label(CartaDeVoces.vaiJunto, style, maxWidth: by - 96, maxLines: 2, align: TextAlign.right) : null;
  final top = plan.foot + (along == null ? 0 : 4) - (tear.height + (along?.height ?? 0)) / 2;
  tear.paint(c, Offset(by - tear.width, top), Craft.letterpress, color: Tone.inkSoft);
  // The paper is at its darkest here, and so is the red ink.
  along?.paint(c, Offset(by - along.width, top + tear.height), Craft.letterpress, color: const Color(0xFF620D0C));
}

/// Wins as pencil strokes tied five by five; past twenty-five, a number.
void _score(Canvas c, Rect z, int n, int seed) {
  if (n > 25) {
    final l = Label('$n', Face.title(math.min(z.height * .8, 260)), maxWidth: z.width * .86);
    return l.paint(c, l.centredOn(z.center), Craft.pencil);
  }
  final rnd = math.Random(seed), groups = (n + 4) ~/ 5;
  // Nothing yet: one flat stroke.
  if (n == 0) return work(c, z, (cv, p) => cv.drawPath(_stroke(z.center + const Offset(-58, 5), z.center + const Offset(58, -5), 15, math.Random(seed)), p), Craft.pencil, size: 58);
  // A group is 1.2 times as wide as tall: find the biggest that fits.
  const wide = 1.2, gap = .26;
  var cols = 1, size = 0.0;
  for (var k = 1; k <= math.min(2, groups); k++) {
    final lines = (groups / k).ceil(), fit = math.min(z.width / (k * wide + (k - 1) * gap), z.height / (lines + (lines - 1) * gap));
    if (fit > size) (cols, size) = (k, fit);
  }
  size = math.min(size, 200);
  final lines = (groups / cols).ceil(), high = size * (lines + (lines - 1) * gap), marks = Path(), ties = Path();
  for (var g = 0; g < groups; g++) {
    final here = math.min(5, n - g * 5), alone = groups == 1 ? math.min(here, 4) : 4, inLine = g ~/ cols == lines - 1 && groups % cols != 0 && cols == 2 ? cols : math.min(cols, groups);
    final row = size * (inLine * wide + (inLine - 1) * gap);
    final x = z.center.dx - row / 2 + (g % cols) * size * (wide + gap) + size * (wide - .28 * (alone - 1)) / 2, y = z.center.dy - high / 2 + (g ~/ cols) * size * (1 + gap);
    double w(double k) => (rnd.nextDouble() - .5) * size * k;
    for (var i = 0; i < math.min(here, 4); i++) {
      final at = x + i * size * .28, lean = w(.09);
      marks.addPath(_stroke(Offset(at + lean, y + w(.08)), Offset(at - lean, y + size + w(.08)), size * .078, rnd), Offset.zero);
    }
    if (here == 5) ties.addPath(_stroke(Offset(x - size * .16, y + size * .8 + w(.06)), Offset(x + size * 1.0, y + size * .2 + w(.06)), size * .084, rnd), Offset.zero);
  }
  work(c, z, (cv, p) => cv.drawPath(marks, p), Craft.pencil, size: 58);
  work(c, z, (cv, p) => cv.drawPath(ties, p), Craft.pencil, color: const Color(0xFF8E1713), size: 58);
}

/// One stroke of a soft pencil: starts heavy, wavers, lifts at the end.
Path _stroke(Offset a, Offset b, double w, math.Random rnd) {
  final d = (b - a) / (b - a).distance, e = Offset(-d.dy, d.dx), bow = (rnd.nextDouble() - .5) * w * 1.3, left = <Offset>[], right = <Offset>[];
  const n = 14;
  for (var i = 0; i <= n; i++) {
    final t = i / n, at = Offset.lerp(a, b, t)! + e * (bow * math.sin(math.pi * t) + (rnd.nextDouble() - .5) * w * .1);
    final half = w / 2 * (.62 + .5 * math.sin(math.pi * math.min(1, t * 1.25 + .12)) - .22 * t);
    left.add(at + e * half);
    right.add(at - e * half);
  }
  return Path()..addPolygon([...left, ...right.reversed], true);
}

/// The trophy lying on the page, with a cut for every other win in a row, made
/// where the table makes them.
void _capsule(Canvas c, Offset at, double w, int notches, ui.Image? sprite, double turn) {
  final k = w / 180;
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(turn);
  c.scale(k);
  paintShadow(c, Path()..addRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-78, -24, 74, 25), const Radius.circular(8))), lift: 8);
  if (sprite != null) {
    c.drawImageRect(sprite, Offset.zero & Size(sprite.width.toDouble(), sprite.height.toDouble()), const Rect.fromLTWH(-90, -40, 180, 80), Paint()..filterQuality = FilterQuality.medium);
  } else {
    c.save();
    c.rotate(math.pi / 2);
    paintShell(c, const Rect.fromLTRB(-30, -70, 30, 82), live: true, shadow: false);
    c.restore();
    // Burnt petals where it opened.
    final mouth = Path();
    for (final (y, dy) in const [(-24.0, -4.0), (-9.0, 1.0), (7.0, 0.0), (18.0, 5.0)]) {
      mouth.addPolygon([Offset(58, y - 4), Offset(80, y + dy + 2), Offset(82, y + dy + 5), Offset(58, y + 11)], true);
    }
    c.drawPath(mouth, Paint()..color = const Color(0xFF140A09));
  }
  final n = math.min(notches, 9);
  for (var i = 0; i < n; i++) {
    final x = 34 - i * 11.0;
    for (final (dx, width, color) in const [(0.0, 3.8, Color(0xF00C0503)), (2.7, 1.3, Color(0xCCFFD6A0))]) {
      c.drawLine(
        Offset(x - 2 + dx, -24),
        Offset(x + 3 + dx, -2),
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width
          ..color = color,
      );
    }
  }
  c.restore();
}

/// A slip torn off another bill and tacked over the loser's column.
void _claim(Canvas c, Offset at, String text, double turn, int seed) {
  final say = Label(text, Face.body(36, weight: 700, height: 1.14, italic: true), maxWidth: 304, maxHeight: 126, maxLines: 3, align: TextAlign.center);
  final slip = Rect.fromCenter(center: Offset.zero, width: 340, height: math.max(118, say.height + 44));
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(turn);
  paintPaper(c, slip, seed: seed % 50 + 20, age: .35, thickness: 2, torn: const {AxisDirection.left, AxisDirection.right});
  say.paint(c, Offset(-say.width / 2, 6 - say.height / 2), Craft.letterpress, color: Tone.redInk);
  final tack = Offset(0, slip.top + 9);
  c.drawCircle(tack.translate(0, 5), 11, Paint()..color = const Color(0x99140702)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
  c.drawCircle(tack, 11, Paint()..shader = ui.Gradient.radial(tack.translate(-2, -5), 17, const [Color(0xFFFFF3C8), Color(0xFFDDA446), Color(0xFF6A3F12)], const [0, .4, 1]));
  c.restore();
}

/// The pencil on a string that every bar has, minus the string. [at] is the
/// point; it runs away at [turn].
void _pencil(Canvas c, Offset at, double turn, double long) {
  const half = 17.0, cone = 62.0;
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(turn);
  final body = Rect.fromLTRB(cone, -half, long, half);
  paintShadow(c, Path()..addPolygon([Offset.zero, const Offset(cone, -half), Offset(long, -half), Offset(long, half), const Offset(cone, half)], true), lift: 11);
  c.drawPath(
    Path()..addPolygon(const [Offset.zero, Offset(cone + 9, -half), Offset(cone + 9, half)], true),
    Paint()..shader = ui.Gradient.linear(const Offset(0, -half), const Offset(0, half), const [Color(0xFFF0CD98), Color(0xFFD9A868), Color(0xFF93652F)], const [0, .45, 1]),
  );
  c.drawPath(Path()..addPolygon(const [Offset(-1, 0), Offset(20, -5.6), Offset(22, 0), Offset(20, 5.6)], true), Paint()..color = const Color(0xFF1C1716));
  // Three faces of the hexagon, each biting into the wood its own way.
  for (final (y0, y1, color) in const [(-half, -6.5, Color(0xFFC23A2C)), (-6.5, 7.0, Color(0xFF9C2119)), (7.0, half, Color(0xFF5B0F0E))]) {
    final mid = (y0 + y1) / 2;
    c.drawPath(
      Path()
        ..moveTo(long, y0)
        ..lineTo(cone + 2, y0)
        ..quadraticBezierTo(cone + 16, mid, cone + 2, y1)
        ..lineTo(long, y1)
        ..close(),
      Paint()..color = color,
    );
  }
  c.drawRect(Rect.fromLTRB(cone + 14, -half + 2, long, -half + 4.5), Paint()..color = const Color(0x66FFD9C4));
  c.drawRect(body, grit(Grit.wear, BlendMode.multiply, .3, sx: 1.2, sy: .3, tint: const Color(0xFF2A0705)));
  final mark = Label(Rotulo.jogo, Face.title(15, spacing: 3));
  mark.stampAt(Offset(long - 210, .2 - mark.capMiddle))(c, Paint()..color = const Color(0xFFE9BF6E));
  // Ferrule and what is left of the rubber.
  final ring = Rect.fromLTRB(long - 58, -half - 1.5, long - 18, half + 1.5);
  c.drawRRect(
    RRect.fromRectAndRadius(Rect.fromLTRB(long - 20, -half + .5, long + 13, half - .5), const Radius.circular(9)),
    Paint()..shader = ui.Gradient.linear(const Offset(0, -half), const Offset(0, half), const [Color(0xFFE7A08E), Color(0xFFB9604F), Color(0xFF6B2C25)], const [0, .5, 1]),
  );
  c.drawRect(ring, Paint()..shader = ui.Gradient.linear(ring.topCenter, ring.bottomCenter, const [Color(0xFF8F5F26), Color(0xFFFFE9AE), Color(0xFFB9812F), Color(0xFF3F260A)], const [0, .25, .6, 1]));
  for (final x in const [50.0, 42.0, 28.0]) {
    c.drawRect(Rect.fromLTRB(long - x, ring.top, long - x + 2.4, ring.bottom), Paint()..color = const Color(0x80301B06));
  }
  c.restore();
}

String _spoken(Page page, HouseAccount? house) {
  final [a, b] = page.people;
  String time(Account p) => p.fastestDraw == null ? '' : ' ${Rotulo.saqueMaisRapido}, ${p.name}: ${p.fastestDraw} ms.';
  String run(Account p) => p.bestStreak == 0 ? '' : ' ${Rotulo.melhorSequencia}, ${p.name}: ${p.bestStreak}.';
  return '${a.name} ${a.wins}, ${b.name} ${b.wins}.${page.streak == 0 ? '' : ' ${page.holder}: ${Rotulo.seguidas(page.streak)}.'}'
      '${page.pending == null ? '' : ' ${Rotulo.revanchePendente(page.pending!)}.'}'
      '${house == null ? '' : ' ${house.spoken}'}'
      '${[for (final m in duels) if (page.wins(a.name, m) + page.wins(b.name, m) > 0) ' ${m.texto.nome}: ${page.wins(a.name, m)} a ${page.wins(b.name, m)}.'].join()}'
      '${time(a)}${time(b)}${run(a)}${run(b)}';
}
