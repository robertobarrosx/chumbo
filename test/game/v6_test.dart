import 'dart:convert';
import 'dart:math';

import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// The safety net of the letters: with none of them open, the same seed must
/// give the very match it gave in v6, load by load and shot by shot.
///
/// The player below is frozen on purpose. It shares nothing with `table.dart`,
/// so new rules can change that one without touching what is compared here.
/// If this test ever fails, the rules changed for people who opened no letter:
/// fix the rules, not the numbers.
void main() {
  for (final MapEntry(key: name, value: all) in _golden.entries) {
    test('$name sem cartas é a partida da v6', () {
      final mode = GameMode.values.byName(name);
      final now = [for (var seed = 0; seed < _matches; seed++) _play(mode, seed)];
      final then = all.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
      expect(then.length, _matches);
      for (var seed = 0; seed < _matches; seed++) {
        expect(now[seed], then[seed], reason: '$name, semente $seed');
      }
    });
  }

  test('o resumo de antes continua contando o que contava', () {
    // Only the fields v6 had: new ones may join them.
    const fields = [
      'shots', 'hits', 'selfHits', 'selfBlanks', 'damage', 'duelsWon', 'items', 'bestStreak', //
      'comebacks', 'widestComeback', 'closestCall', 'longestThought', 'timeouts', 'lies', 'stuckLies',
    ];
    final h = _Hash();
    for (final mode in [for (final name in _golden.keys) GameMode.values.byName(name)]) {
      for (var seed = 0; seed < 40; seed++) {
        final m = Match(mode, rng: Random(seed), lesson: seed % 10 == 9);
        _Driver(m, Random(seed + 5000), _Hash()).match();
        for (final p in m.summary().stats.toJson().cast<Map<String, Object?>>()) {
          for (final f in fields) {
            h.add(jsonEncode(p[f]));
          }
        }
      }
    }
    expect('$h', _stats);
  });
}

const _matches = 120;

String _play(GameMode mode, int seed) {
  final h = _Hash(), m = Match(mode, rng: Random(seed), lesson: seed % 10 == 9);
  _Driver(m, Random(seed + 5000), h).match();
  h.add(jsonEncode([for (final e in m.log) e.toJson()]));
  final s = m.summary();
  h.add('${s.winner} ${s.rounds} ${s.wins} ${s.blow.name} ${s.lies} ${s.stuckLies}');
  return '$h';
}

/// FNV-1a, 32 bits. One item has another name since v6, and only the name.
class _Hash {
  int _h = 0x811c9dc5;
  void add(String s) {
    for (final c in s.replaceAll(Item.aspirin.name, 'drink').codeUnits) {
      _h = (_h ^ c) * 0x01000193 & 0xffffffff;
    }
  }

  @override
  String toString() => _h.toRadixString(16).padLeft(8, '0');
}

/// Plays legal moves at random and writes down all it sees.
class _Driver {
  final Match m;
  final Random rng;
  final _Hash h;
  _Driver(this.m, this.rng, this.h);

  static String _dealt(List<Dealt> d) => [for (final (slot, item) in d) '$slot${item.name}'].join(',');
  static String _shells(Iterable<Shell> s) => s.map((s) => s.name[0]).join();
  static String _known(List<(int, Shell)> k) => [for (final (at, s) in k) '$at${s.name[0]}'].join(',');

  void _table() {
    h.add('${m.round} ${m.turn} ${m.lives} ${m.maxLives} ${m.wins} ${m.loads} ${m.phase.name} ${m.law?.name} ${m.spun} ');
    h.add('${m.sawed} ${m.flipped} ${m.late} ${m.doubled} ${m.cuffed} ${m.immune} ${m.drawPending} ${m.fuseSeconds} ');
    h.add('${_shells(m.chamber)} ${m.liveLeft} ${m.odds} ${m.nextStarter} ');
    for (var p = 0; p < 2; p++) {
      h.add('${[for (final it in m.items[p]) it?.name]} ${_known(m.knownBy(p))} ');
    }
  }

  void _load(LoadInfo l) {
    h.add('load ${_shells(l.shown)} ${_dealt(l.dealt[0])} ${_dealt(l.dealt[1])} ${l.law?.name} ${l.hidden} ${l.ordered} ');
    h.add('${l.relit} ${l.turned} ${l.mended} ${l.lateStarted} ${l.consoled} ${l.freed} ${l.draw} ');
    _table();
  }

  void _shot(ShotResult r) {
    h.add('shot ${r.shell.name} ${r.shooter} ${r.target} ${r.damage} ${r.wasSawed} ${r.killed} ${r.turnPassed} ');
    h.add('${r.cuffsBroke} ${r.forced} ${r.rope} ${_dealt(r.dealt)} ${r.draw} ${r.skipped} ');
  }

  void _turn() {
    final me = m.turn, reach = m.law == Law.trocada, from = reach ? 1 - me : me;
    final usable = <int>[];
    for (var i = 0; i < Match.slots; i++) {
      final it = m.items[from][i];
      if (it == null) continue;
      final why = m.blocked(it, stolen: reach);
      h.add('$why ');
      if (why == null) usable.add(i);
    }
    if (usable.isNotEmpty && rng.nextInt(5) < 3) {
      final r = m.use(from, usable[rng.nextInt(usable.length)]);
      h.add('use ${r.item.name} ${_known(r.seen)} ${r.shell?.name} ${r.delta} ${m.phase.name} ');
      if (m.phase == MatchPhase.sticks) {
        final s = m.settleSticks(rng.nextInt(3), rng.nextInt(3));
        h.add('${s.fingers} ${s.winner} ');
      }
      if (m.phase == MatchPhase.rope) {
        final s = m.settleRope([0, 1, null][rng.nextInt(3)]);
        s == null ? h.add('broke ') : _shot(s);
      }
      if (m.phase == MatchPhase.take) {
        final his = m.items[1 - me], full = [for (var i = 0; i < Match.slots; i++) if (his[i] != null) i];
        final t = m.take(rng.nextInt(3) == 0 ? null : full[rng.nextInt(full.length)]);
        h.add('${t.item.name} ${t.from} ${t.to} ');
      }
      return;
    }
    m.thought(Duration(milliseconds: rng.nextInt(9000)));
    final ShotResult r;
    if (rng.nextInt(16) == 0) {
      r = m.timeout();
    } else {
      r = m.shoot(m.law == Law.garrafa ? m.spin() : rng.nextInt(2));
      if (m.law == Law.firme) {
        for (var p = 0; p < 2; p++) {
          if (rng.nextInt(6) == 0) h.add('${m.flinch(p)} ');
        }
      }
    }
    _shot(r);
    if (r.draw && rng.nextInt(8) > 0) m.takeTurn(rng.nextInt(2));
  }

  void _exchange() {
    final b = m.bluffBegin();
    h.add('${b.loader} ${b.sawedByHouse} ');
    for (var n = rng.nextInt(3); n > 0; n--) {
      m.bluffToggle();
    }
    if (rng.nextInt(8) == 0 && m.items[m.turn][0] != null && m.blocked(Item.saw) == null) m.use(m.turn, 0);
    final BluffResult r;
    if (rng.nextInt(15) == 0) {
      r = m.bluffMute();
    } else {
      m.bluffSay(rng.nextBool() ? Shell.live : Shell.blank);
      if (rng.nextInt(8) == 0 && m.items[m.turn][0] != null && m.blocked(Item.saw) == null) m.use(m.turn, 0);
      r = m.bluffAnswer(face: rng.nextInt(3) > 0, forced: rng.nextInt(12) == 0);
    }
    h.add('${r.loader} ${r.secret.name} ${r.said?.name} ${r.faced} ${r.loser} ${r.damage} ${r.byFear} ${r.bySilence} ');
    h.add('${r.killed} ${r.lied} ${r.stuck} ${m.calm} ');
    if (r.shot case final s?) _shot(s);
  }

  void _auction() {
    _load(m.load());
    h.add('${m.spotFor(0)} ${m.spotFor(1)} ');
    m
      ..wagerOpen()
      ..raise(1 + rng.nextInt(m.maxBid));
    while (m.phase == MatchPhase.bid) {
      m.minBid > m.maxBid || rng.nextBool() ? m.doubt() : m.raise(m.minBid + rng.nextInt(m.maxBid - m.bid));
    }
    h.add('${m.bids} ${m.pullsLeft} ');
    while (m.phase == MatchPhase.pull) {
      _shot(m.pull());
    }
    if (m.phase == MatchPhase.payback) _shot(m.payback());
  }

  void match() {
    var steps = 0;
    while (!m.matchOver) {
      m.startRound(first: m.nextStarter ?? rng.nextInt(2));
      _table();
      while (!m.roundOver) {
        if (++steps > 5000) throw StateError('stuck in ${m.mode}');
        switch (m.mode) {
          case GameMode.bluff:
            _exchange();
          case GameMode.wager:
            _auction();
          default:
            if (m.chamber.isEmpty) {
              final l = m.load();
              _load(l);
              if (l.draw) m.takeTurn(rng.nextInt(2));
            }
            _turn();
        }
        _table();
      }
      h.add('${m.finishRound()} ');
    }
  }
}

const _stats = 'd9818bcf';

const _golden = {
  'quick': '''
    0d4e432c 5b53009e 91bd74bf 43ea6347 0e8cb9a4 88a46675 2629cbda 5ac76d55 ff9c2efd 16023195 a3c18ba1 80a538dc
    64abcdb0 d65e29c7 dca16101 dbd60bae c85e09cd 7ae01102 a2ad8f68 2a772f83 c79fffc5 6032e0ca 59413abc d9ec7b45
    d4d671e4 5a552230 842ed1b0 a8b92d89 18de9e9b 17cc2911 bcf6794f 4bbebfd3 7d76236c 67718504 5a4d721f 0e61db2a
    5eec8d6f 8aebc19f 8c5a32ad 3b87b3c4 76362d8e 650acb73 6cca1ba3 f3494cba adfe2f32 f35719a7 dfafb526 af859003
    e1d0b22b 60bf9f50 9fd50c8b 4609533b b3dfe694 c4619d92 4eadf20f 7e1b49f3 d31c0336 cbbf53fc e602ce77 a7fadb0f
    cdaa4a64 e2a40510 281a3309 98484cb1 443dd706 d7ce371c 0c98445a 9b4c1118 156ebab8 56abcc83 5b51e251 15e25fef
    2097f8bf 3267e491 2199fbab 344451b5 0bcb3ffe dc7d07e5 d8174c6e e12b4533 b5b001e2 9720de21 f5181ef1 c09c3459
    492c9259 589fec3d 70eed928 2ec2ccff 1cd682b2 a40ea0c1 a2b9a004 a34d0e6a e3d6603f 47e75e0e e7dac747 e4962681
    210ae566 f320d417 c1b2dfc4 4dce5771 6cb8705d 014d5817 a87b1a92 de77e241 7f829361 53b28b65 ed6344c7 4c456a87
    80bdb4f1 c3d4c05b 313d0e26 f0f32a28 88fc41d9 1160566f 33d716c3 d52b5e7c a2f6d1f1 0e896d81 aecda684 dc18def9
''',
  'classic': '''
    181651c8 41359c18 4c65ab56 c66e74cc 5f9a598b 7e3a699e 596f63d1 41be6128 7df4f06d 32a58243 c4b40baa 5dc1c0dd
    e0734fd0 69415ddc 248b210e 2b8242b1 f156d208 9bff1f9f d81df99c 63b9f2e1 191f36a0 a4dfe971 1449da9d 037a5266
    b400631d a039d4fd b0ee5fec a0bf550a a2b92738 fbc5048d b51e9db5 c8b0f5f1 053586c3 675fe91b f54c015e a3307179
    d53fc121 fc2b84f6 0abe800d 18462a2b 437f67c9 e3e7b7c2 be42a3bf 7de20c71 2f0f90f7 36704b18 a217001f f017c1de
    a4fec6f8 d605e263 5911c0bd 3f4158c3 9fb3023a f0e5ecb5 ea481098 c5a1dacb 6582493d 82cd221c c08d7b9d 70e6f6b3
    767b7e1a f853a8af 1f6f3ccc d2ee1794 ddf16459 7af33560 4f5a1423 b6ad11d1 524f7270 c013e3d5 8baf9c3c 2dab3d80
    0840f5ba c1c6785f d4670cc1 6c503131 7f14d3eb 01bfdb5f cc6021fc fbaf3cd7 2e366ea5 55fa0179 862915f0 0ce76158
    7e270130 896b122d 37782bbf eea7d777 0e36eec6 246a7a36 e09594b0 114af60a 35eaeb74 2cc398d2 6dd5c0cc 50ffd212
    e3f9b7b2 f3a84a18 700f7b52 e7c40d81 2d99f38e 635076ea 640d62e3 edbb3de8 3fc25115 01c23a17 669e93c9 78680223
    cb93be2b 860e23d5 746721e3 6dcd7fe3 3632e95a c87af7d8 974042c0 353f6072 79e90821 cbddc6e3 02541b24 9e962338
''',
  'chaos': '''
    8bcbff48 67c79457 58f17d88 3caa03f7 678aff28 f4e4ec2e dd5ac0a1 b19406ab 80ef450d a52c0bec aa99c4d2 b3ec2742
    d40a54fb 32f2f169 6f0bcf11 765e6e28 914abe38 78c41b1c d99b9609 a9f022e7 55fc5f8f 28f13d8a 3afaa63a c7af808f
    9e5e66e6 d8da15e4 a64e52e2 c24bd161 d36e48cd 1b4b8edf 134a307a 5f0ba289 2ad3ff54 e30ce10d a7f76cb1 83817163
    a6449e42 fe3e4923 0f7c3c0a 90ef126f 3e4db5b1 ac1d015d a1852866 55fdcbac 87ca7939 f019a050 29bdeb7e 213f64ec
    eed58251 4d28342e f1d5988f 0661c63b 24f1fff8 ce3c1da9 dad74b87 864e05a9 9c43e290 b9e2a186 c695d773 79fc61f3
    fbcb07e7 de16b667 9f80a11b b58aafb6 c8d63593 b627f639 141d76cc 457cacc4 a787b82c 9ce5c886 2610dadb 16c2fba9
    9d27efa0 aace31c6 0d8394c7 fb8b27c1 0402fa58 e8bc7d44 bb63d639 53cdb0ea 16c32b7a b5b2dcd0 95788d01 30ad3032
    589a47e5 f22b9a01 1e500372 8946f673 d330465f dc0a51a8 7726161f 345359aa ba8c74a6 c911bd84 00bc65e4 9fb15ded
    8a8ca117 6c39db99 fb72d7be 63e451c9 5ebb6a89 a0623056 33dbb574 65d5879f f850e89c ffab3301 31dbcd0b a98faf66
    cf306ff1 57b1d9ea dcbd8f70 73d66641 0772b63d e88f14d3 94f187ba fee06a5e 44ffa641 f602ee5c 571c1e12 6621e516
''',
  'bluff': '''
    da4bd1d5 5c34d6e0 498196e8 0d978a0c 2f0c293a 295109e8 3f26466c 95376eb8 ab72127f 17f967d5 8185fca2 a4bb0905
    b1104928 f912db7d 408a2267 423c61ef ef11d05d a4d5fb59 faf2cd2b 9899e767 a3de1fa4 ff4287c4 30a5159a 640f41c8
    f022695e fae6300b 8c814b04 12bfb9d7 b239a62e 61aba5b5 97c8b44d 021207d0 9c17b3a6 03a4de18 a2a9f40a e96970e9
    3c0338c0 6da74b72 0906b86d 26542444 3cf96eee 2281e791 cc5e1e4b 1169ea03 9dfd5624 2660daef 7a8743eb 51b39084
    51bba693 f5343eec 6cd4a35c b683fb39 99996d5f 6af7a00d 99ea89c5 1c29e5f2 52b2f21a 080806df 8e9a0dd5 16a77cbb
    6f1d9e7c 093a9caf 619d2b95 70403d8e 74da5a9e 2d521658 87db9864 b0d684fe 80483246 811256a1 618562d1 05cf06df
    a9108e3d f48c2b8f 27bc7500 b51fd8d5 a76cebb6 effdc57c 650bc895 73e9aa2a f33128e7 9ae343b9 2c3db93e 38f3fb46
    4f7409de 308514f4 ce43a60c 907ec3b4 fc5324fd a5ce21a9 42bb433a 1264fd1f 040fb4fa 16103c3f 7b635594 da4acba4
    0f7d1366 fa2b4448 dc1c4f7d 8850faca ac745feb ee70e66b df7ac56c b9d0343e 18c00994 507546c5 df655181 342ed5b5
    a2103c88 acb9d2dd ff2cb387 2e0c0f0a a4436244 79ece91e a5e29baa 9152461e 1b65aa41 a1588aad 8d173c2a 703c3d39
''',
  'wager': '''
    fe727b0d ffb5e6ba 3df6dfca 3da54fd2 d149ae54 a3b5c6f7 28bbe21d 76173b99 657c5c00 6823a3be 4ec37dda 7778819b
    e5f2df6f 8b2fd5b0 f97cbddc 4d78411c 7f4e76e4 b43ecb97 ada30103 6584c32d 8de7ed9c e5faf835 d1e19fc6 a16b7b52
    73916f68 cfa2ba83 289b8c7e 39479820 9aa3b65e 957eb64a 656ca6a6 571015c7 31b3c6e1 061a615a b160fe78 13b19cc7
    69bee3f3 69592610 f4285118 e4a1dfd2 80c0540d f6a3ae04 23943220 f2e5d935 3cb5e516 aff0d8ca 0dd3a97b a10e1933
    3e714a33 26a544d5 77ee8c20 96e316b8 5cc9e3d3 688a99fc de3e2fcd 3a187c86 7b310ea9 c59526cc f8def960 0b4f7d4f
    71db7ed7 29696e08 88c49024 cd4f2a8a dd9a4733 c50e8cd1 d00e8ef9 6e09cd76 5b0ea3df e65ff252 77d751f5 7ade421c
    d9b1f4e7 3c314a0f d19bf9fc 2a913cea 3a6e369f bacb40e6 1f308130 69a8a3e6 fd69e190 2cc6637d 4a8b3128 eb95aa36
    b5230efa f00872d6 5bb2d82b 012b89b3 2524b93c 536a52aa b9c1c3d4 8c2b3f1c 39dfabd7 1691d286 af2da2cf 939a40c1
    cfb113f6 324c36f5 f84c66bc 1c83905d 1c3b5224 8e331b93 9609f483 9ad079ab 806e802d 8bd13ff2 5d3ccdaf 81736845
    f26883f6 47729ebf 4d753b17 eb29aa2d 9707c76a 62acb467 7993fdc4 a3e077ef 5d8e6397 77ba41d4 f2b8bdf8 23f3150f
''',
};
