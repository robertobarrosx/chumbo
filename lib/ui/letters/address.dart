import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../content/carta_de_voces.dart';
import '../../content/cartas.dart';
import '../../game/letters.dart';
import '../bakery.dart';
import '../lettering.dart';
import '../theme.dart';
import 'pencil.dart';

/// Whom the house writes to, in ink, at the foot of an envelope of 780 x 510.
void paintAddress(Canvas c, Gift gift) {
  final to = Label(gift.carta.envelope, Face.hand(62), maxWidth: 640);
  to.stampAt(Offset(390 - to.width / 2, 510 * .853 - to.height / 2))(c, Paint()..color = const Color(0xFF17101A));
}

/// What stands at the foot of an envelope that comes to the table. There it is read from both
/// of its ends: whoever lays it down does it twice.
class Address {
  /// The envelope as it lies in the drawer, and on the table.
  static const _box = Rect.fromLTWH(0, 0, 780, 510), onTable = Size(520, 340);

  final Object _to;
  final void Function(Canvas c) _write;

  /// From the house.
  Address.of(Gift gift) : _to = gift, _write = ((c) => paintAddress(c, gift));

  /// From two people to themselves: in pencil, as they sealed it. Here it takes one line,
  /// whatever they are called: the other end has its own.
  Address.ours(String a, String b) : _to = (a, b), _write = ((c) => _pencil(c, a, b));

  static void _pencil(Canvas c, String a, String b) {
    final text = CartaDeVoces.envelope(a, b), hand = Hand.of(a, b), wide = PencilWord.measure(text, hand), size = math.min(88.0, 660 / wide);
    graphite(c, _box, (c) => PencilWord(text, Offset(390 - wide * size / 2, 440), size, hand, lean: hand.climb).paint(c));
  }

  /// Sharp at [ratio] physical pixels per unit of the table.
  ui.Image image(double ratio) => Bakery.get(('address', _to), _box, ratio * onTable.width / _box.width, _write);
}
