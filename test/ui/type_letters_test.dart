import 'package:chumbo/content/cartas.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/letters/arrived_tag.dart';
import 'package:chumbo/ui/letters/gift_card.dart';
import 'package:chumbo/ui/letters/letter_sheet.dart';
import 'package:chumbo/ui/letters/owed_strip.dart';
import 'package:chumbo/ui/letters/stake_sheet.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart';

/// What comes in the letters is read by two people at once, with the phone
/// between them: every one of its words, as small as it ever gets.
void main() {
  final type = TypeAudit()..listen();
  const nights = ['24 de dezembro', '30 de setembro', '1 de maio'];

  testWidgets('the seven letters, whole', (tester) async {
    await prepare(tester);
    for (final g in Gift.values) {
      for (final night in g == Gift.owners ? nights : const ['']) {
        final letter = LetterText.of(g, year: night), plan = LetterPlan.of(letter, LetterSheet.size);
        await type.table(tester, LetterSheet.size, LetterSheet(letter: letter), 50);
        String plain(String s) => s.replaceAll(RegExp(r'[\s\u00A0]+'), ' ').trim();
        // Not one word is lost on the way to the paper, the capital included.
        final said = '${letter.capital ? letter.body[0] : ''}${plan.lines.map((l) => l.$1.text).join(' ')}';
        expect(plain(said), plain(letter.body), reason: g.name);
        // The words keep off the edges and off the name at the foot.
        for (final (l, at) in plan.lines) {
          expect(at.dx + l.width, lessThanOrEqualTo(LetterSheet.size.width - LetterPlan.side + 4), reason: l.text);
        }
        final (last, at) = plan.lines.last;
        final (name, sign) = plan.signature;
        expect(at.dy + last.height * .86, lessThan(sign.dy + name.height * .42), reason: '${g.name}: the last line runs into the name');
      }
    }
    expect(type.under(onTable), isEmpty);
  });

  testWidgets('the seven gifts, whole', (tester) async {
    await prepare(tester);
    for (final g in Gift.values) {
      for (final note in {null, g.carta.agora}) {
        await type.table(tester, GiftCard.size, GiftCard(gift: g, note: note), 50);
      }
    }
    expect(type.under(onTable), isEmpty);
    // What it does is what they will act upon.
    for (final g in Gift.values) {
      await type.table(tester, GiftCard.size, GiftCard(gift: g), 50);
      expect([for (final t in type.under(toAct)) if (t.endsWith(g.carta.regra)) t], isEmpty);
    }
  });

  testWidgets('everything one can owe', (tester) async {
    await prepare(tester);
    StakeSheet sheet(int first, {int? both, String? badge}) => StakeSheet(
      heading: Rotulo.quemPerderDeve,
      options: [for (var i = 0; i < 3; i++) apostas[(first + i) % apostas.length], Rotulo.fiadoNada],
      mine: both,
      theirs: both,
      agreed: both == null ? 0 : 1,
      badge: badge,
      onPick: (_) {},
    );
    for (var i = 0; i < apostas.length; i += 3) {
      await type.table(tester, StakeSheet.size, sheet(i), 50);
    }
    // The stamp only comes down once they agree.
    await type.table(tester, StakeSheet.size, sheet(0, both: 0));
    expect(type.under(toAct), isEmpty);
    // What is already owed shares its line with a stamp that says so.
    for (var i = 0; i < apostas.length; i++) {
      await type.table(tester, StakeSheet.size, sheet(i, badge: Rotulo.dobroOuNada), 50);
    }
    final small = type.under(35);
    expect([for (final t in small) if (!t.contains('DOBRO')) t], isEmpty);
    expect(small.every((t) => double.parse(t.split(' ').first) >= onTable - .4), isTrue, reason: '$small');
  });

  testWidgets('what hangs from the bill', (tester) async {
    await prepare(tester);
    for (final bet in apostas) {
      for (final times in [1, 2, 12]) {
        await type.table(tester, OwedStrip.size, OwedStrip(text: Rotulo.deve(bet, times)), 50);
        await type.table(tester, OwedStrip.size, OwedStrip(text: Rotulo.quemDeve(longA, bet, times), gone: true), 50);
      }
    }
    for (final g in Gift.values) {
      await type.table(tester, ArrivedTag.size, ArrivedTag(title: g.carta.chegou, hint: Rotulo.abreNaProxima), 50);
    }
    expect(type.under(onTable), isEmpty);
  });

  testWidgets('ink and wood in a dim bar', (tester) async {
    final poor = <String>[];
    // As sharp as on the phone, one unit of the table per logical pixel.
    Future<Shot> lay(Size size, Widget piece, [int ms = 400]) async {
      await prepare(tester, physical: size * 1.22, dpr: 1.22);
      await show(tester, CoreSpace(pixelRatio: 1.22, child: SizedBox.fromSize(size: size, child: piece)));
      await settle(tester, ms);
      return pixels(tester);
    }

    void check(Shot shot, String what, Rect r, {bool pale = false}) {
      final v = shot.contrast(r, pale: pale);
      if (v < 4.5) poor.add('$what: ${v.toStringAsFixed(2)}');
    }

    for (final g in Gift.values) {
      final letter = LetterText.of(g, year: nights.first), plan = LetterPlan.of(letter, LetterSheet.size), shot = await lay(LetterSheet.size, LetterSheet(letter: letter));
      for (final (l, at) in [...plan.lines, plan.signature, ?plan.year]) {
        check(shot, '${g.name}, "${l.text}"', at & l.size);
      }
      final card = await lay(GiftCard.size, GiftCard(gift: g, note: g.carta.agora), 2000);
      check(card, '${g.name}, the rule', const Rect.fromLTRB(60, 274, 840, 420));
      check(card, '${g.name}, the joke', const Rect.fromLTRB(200, 424, 700, 466));
      check(card, '${g.name}, its name', const Rect.fromLTRB(420, 50, 800, 180), pale: true);
      if (g.carta.agora != null) check(card, '${g.name}, right now', const Rect.fromLTRB(490, 204, 714, 240));
    }
    final stake = await lay(StakeSheet.size, StakeSheet(heading: Rotulo.quemPerderDeve, options: [...apostas.take(3), Rotulo.fiadoNada], badge: Rotulo.dobroOuNada, mine: 1, theirs: 2, onPick: (_) {}), 700);
    for (var i = 0; i < 4; i++) {
      final r = StakeSheet.line(i);
      check(stake, 'line $i', Rect.fromLTRB(136, r.top + 18, 420, r.bottom - 18));
    }
    check(stake, 'twice or nothing', const Rect.fromLTRB(640, 128, 770, 192));
    final strip = await lay(OwedStrip.size, OwedStrip(text: Rotulo.quemDeve(longA, apostas[8])));
    check(strip, 'who owes', const Rect.fromLTRB(70, 14, 400, 72));
    check(strip, 'what', const Rect.fromLTRB(420, 14, 860, 72));
    final tag = await lay(ArrivedTag.size, const ArrivedTag(title: 'Chegou carta', hint: Rotulo.abreNaProxima));
    check(tag, 'a letter came', const Rect.fromLTRB(107, 40, 300, 110));
    check(tag, 'when it opens', const Rect.fromLTRB(590, 40, 850, 110));
    expect(poor, isEmpty);
  });
}
