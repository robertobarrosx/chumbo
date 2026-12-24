import 'dart:io';
import 'dart:math';

import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../game/table.dart' show C, V, randomMatch, table;

/// O pior caso de largura: nomes com [Limite.nome] letras.
const longos = ['Wanderleia', 'Montenegro'];
const gente = {
  'vez': 'Wanderleia', 'rival': 'Montenegro', 'alvo': 'Montenegro', //
  'vencedor': 'Wanderleia', 'perdedor': 'Montenegro', 'cheios': '4', 'vazios': '4',
};

/// Momentos que se repetem na mesma partida.
const frequentes = {
  Fala.abertura, Fala.inicioPartida, Fala.passaVez, Fala.vazioNoRival, Fala.vazioEmSi, Fala.vazioEmSiSeguido, //
  Fala.cheioNoRival, Fala.cheioEmSi, Fala.troco, Fala.ultimaVela, Fala.ultimoCartucho, Fala.cargaCheia,
  Fala.cargaVazia, Fala.cargaEquilibrada, Fala.cargaUmCheio, Fala.serra, Fala.algema, Fala.algemaQuebrada,
  Fala.moeda, Fala.lupa, Fala.bebida, Fala.hesitacao, Fala.carregar, Fala.pergunta,
  Fala.sustente, Fala.mentiraEncarada, Fala.confianca, Fala.espiaDupla, Fala.lanceBaixo, Fala.lanceAlto, Fala.duvido,
  Fala.fimRodada, Fala.fimPartida, Fala.revanche, Fala.saqueDemora,
};

/// Ditas no meio de Palitinho, Corda e Venda, para ler em segundo e meio.
const deCena = {
  Fala.palitinhoAbre, Fala.palitinhoPar, Fala.palitinhoImpar, Fala.palitinhoFaltou, Fala.palitinhoLevou, //
  Fala.cordaAbre, Fala.cordaEmRival, Fala.cordaEmSi, Fala.cordaVazio, Fala.cordaArrebentou, Fala.cordaSoUm,
  Fala.cordaNinguem, Fala.vendaCai, Fala.vendaSai,
};

/// Tudo o que divide a tela com outra coisa: as cenas, a carta da lei, o saque.
const deRelance = {...deCena, Fala.lei, Fala.saqueDemora};

/// Tudo o que a Mesa pode dizer em [f], pelo caminho que a tela usa.
Set<String> ditosDe(Fala f) {
  final n = Narrador(Random(7));
  final casos = switch (f) {
    Fala.inicioModo => [for (final m in GameMode.values) {'modo': m.name}, <String, String>{}],
    Fala.lei => [for (final l in Law.values) {'lei': l.name}, <String, String>{}],
    Fala.clique => [for (var i = 1; i < 9; i++) {'n': '$i'}],
    Fala.saqueGanho => const [{'caso': 'lento'}, <String, String>{}],
    Fala.pavioFalou => const [{'caso': 'lance'}, {'caso': 'duvido'}, <String, String>{}],
    Fala.sustente => const [{'palavra': 'cheio'}, {'palavra': 'vazio'}, <String, String>{}],
    Fala.palitinhoLevou => const [{'item': 'palitinho'}],
    Fala.palitinhoFaltou => const [{'caso': 'ninguem'}, <String, String>{}],
    Fala.cordaSoUm => const [{'caso': 'cheio'}, {'caso': 'vazio'}, <String, String>{}],
    Fala.vendaSai => const [{'n': '3'}],
    _ => [{'n': '17'}],
  };
  return {
    for (final v in casos)
      for (var i = 0; i < falas[f]!.length * 3; i++) n.falar(f, vars: {...gente, ...v}),
  };
}

/// Joga uma partida ao acaso, conta tudo à voz e entrega cada fala a [ouve].
void narra(GameMode modo, int semente, void Function(Match m, Dito d) ouve, {VozDaMesa? voz}) {
  final rng = Random(semente), m = Match(modo, rng: rng), v = voz ?? VozDaMesa(longos, rng: rng);
  bool as(int umEm) => rng.nextInt(umEm) == 0;
  void diz(Dito? d) {
    if (d != null) ouve(m, d);
  }

  void turno() {
    if (m.chamber.isEmpty) {
      final c = m.load();
      if (c.law case final l?) diz(v.lei(l));
      diz(v.carga(c));
      diz(v.itens(c));
      if (c.draw) m.takeTurn(rng.nextInt(2));
    }
    final me = m.turn, dono = m.law == Law.trocada ? 1 - me : me;
    List<int> podem(int d) => [
      for (var i = 0; i < Match.slots; i++)
        if (m.items[d][i] case final it? when m.blocked(it, stolen: d != me) == null) i,
    ];
    final meus = podem(dono);
    if (meus.isNotEmpty && as(2)) {
      final r = m.use(dono, meus[rng.nextInt(meus.length)]);
      diz(v.item(m, r));
      switch (m.phase) {
        case MatchPhase.sticks:
          diz(v.palitinho(m, m.settleSticks(rng.nextInt(3), rng.nextInt(3))));
          if (m.phase == MatchPhase.take) diz(v.levou(m, m.take(null)));
        case MatchPhase.rope:
          final vence = [0, 1, null][rng.nextInt(3)], como = rng.nextInt(4);
          diz(
            vence == null
                ? v.corda(m, m.settleRope(null), arrebentou: como > 0)
                : v.corda(m, m.settleRope(vence), sozinho: como == 1, sorte: como == 2),
          );
        default:
          if (r.item == Item.blindfold) diz(v.venda(m, r));
      }
      return;
    }
    final r = as(15) ? m.timeout() : m.shoot(m.law == Law.garrafa ? m.spin() : rng.nextInt(2));
    diz(v.tiro(m, r));
    if (m.law == Law.firme && as(3)) m.flinch(rng.nextInt(2));
    if (r.draw) m.takeTurn(rng.nextInt(2));
    if (!m.roundOver && m.chamber.isNotEmpty) diz(v.vez(m));
  }

  void troca() {
    m.bluffBegin();
    diz(v.carregar(m));
    if (as(2)) m.bluffToggle();
    if (as(6) && m.items[m.turn][0] != null && m.blocked(Item.saw) == null) diz(v.item(m, m.use(m.turn, 0)));
    if (as(12)) return diz(v.troca(m, m.bluffMute()));
    m.bluffSay(as(2) ? Shell.live : Shell.blank);
    diz(v.palavra(m));
    diz(v.troca(m, m.bluffAnswer(face: !as(3))));
  }

  void leilao() {
    m
      ..load()
      ..wagerOpen();
    while (m.phase == MatchPhase.bid) {
      final estourou = as(8);
      if (m.bid > 0 && (estourou || m.minBid > m.maxBid || as(2))) {
        m.doubt();
        diz(v.duvido(m, estourou: estourou));
      } else {
        final n = estourou ? 1 : m.minBid + rng.nextInt(m.maxBid - m.bid);
        m.raise(n);
        diz(v.lance(m, n, estourou: estourou));
      }
    }
    while (m.phase == MatchPhase.pull) {
      diz(v.gatilho(m, m.pull()));
    }
    if (m.phase == MatchPhase.payback) diz(v.gatilho(m, m.payback()));
  }

  diz(v.inicio(m));
  diz(v.saque(0, [231, 231 + rng.nextInt(60)]));
  while (!m.matchOver) {
    m.startRound(first: m.nextStarter ?? 0);
    diz(v.rodada(m));
    while (!m.roundOver) {
      switch (modo) {
        case GameMode.bluff:
          troca();
        case GameMode.wager:
          leilao();
        case GameMode.quick || GameMode.classic || GameMode.chaos:
          turno();
      }
    }
    diz(v.fimRodada(m.finishRound()));
  }
  diz(v.fimPartida(m.matchWinner));
}

int palavras(String s) => s.split(' ').length;

/// [s] se parte em até duas linhas de [largura] letras, como na placa do nome.
bool cabeNaPlaca(String s, [int largura = 20]) {
  final w = s.split(' ');
  return [
    for (var i = 1; i <= w.length; i++) [w.take(i).join(' '), w.skip(i).join(' ')],
  ].any((linhas) => linhas.every((l) => l.length <= largura));
}

void main() {
  group('linhas', () {
    test('todo momento tem o que dizer, e os frequentes têm variedade', () {
      for (final f in Fala.values) {
        expect(falas[f], isNotNull, reason: f.name);
        expect(falas[f]!.length, greaterThanOrEqualTo(frequentes.contains(f) ? 6 : 3), reason: f.name);
        expect(() => Narrador(Random(1)).falar(f), returnsNormally, reason: '${f.name} sem variável nenhuma');
      }
      for (final m in GameMode.values) {
        expect(falas[Fala.inicioModo]!.where((l) => l.startsWith('modo=${m.name}|')), hasLength(greaterThan(1)), reason: m.name);
      }
      for (final l in Law.values) {
        expect(falas[Fala.lei]!.where((s) => s.startsWith('lei=${l.name}|')), hasLength(greaterThan(1)), reason: l.name);
      }
    });

    test('cabem na faixa com os nomes mais longos, e nada sai com chaves', () {
      var compridas = 0, total = 0;
      for (final f in Fala.values) {
        final saem = ditosDe(f);
        expect(saem, hasLength(falas[f]!.length), reason: 'linha inalcançável ou repetida em ${f.name}');
        for (final d in saem) {
          expect(d.length, lessThanOrEqualTo(Limite.fala), reason: d);
          expect(d, isNot(matches(RegExp(r'[{}|=]'))), reason: d);
          expect(d, matches(RegExp(r'^[A-ZÀ-Ú\d].*[.?]$')), reason: d);
          total++;
          if (d.length > 50) compridas++;
        }
      }
      expect(compridas / total, lessThan(.05), reason: 'fala comprida é exceção');
    });

    test('no meio de uma disputa, de três a cinco jeitos, todos curtos', () {
      for (final f in deCena) {
        final jeitos = <String?, int>{};
        for (final l in falas[f]!) {
          final caso = RegExp(r'^caso=(\w+)\|').firstMatch(l)?[1];
          jeitos[caso] = (jeitos[caso] ?? 0) + 1;
        }
        for (final MapEntry(key: caso, value: n) in jeitos.entries) {
          expect(n, inInclusiveRange(3, 5), reason: '${f.name} $caso');
        }
      }
    });

    test('o que divide a tela com outra coisa se lê num relance', () {
      for (final f in deRelance) {
        for (final d in ditosDe(f)) {
          expect(d.length, lessThanOrEqualTo(Limite.falaCena), reason: '${f.name}: $d');
        }
      }
    });

    test('a lei não repete a carta que está na tela', () {
      for (final l in Law.values) {
        final carta = '${l.texto.nome}. ${l.texto.frase}'.toLowerCase();
        for (final s in falas[Fala.lei]!.where((s) => s.startsWith('lei=${l.name}|'))) {
          final frases = s.split('|').last.toLowerCase().split(RegExp(r'[.?] ?')).where((f) => f.isNotEmpty);
          for (final f in frases) {
            expect(carta, isNot(contains(f)), reason: s);
          }
        }
      }
    });

    test('quem demora no saque ouve cobrança, nunca que o clarão não valeu', () {
      for (final l in falas[Fala.saqueDemora]!) {
        expect(l, isNot(matches(RegExp(r'\bnão (era|valeu|foi)|de novo|\boutr[ao]|pressa|queim', caseSensitive: false))), reason: l);
      }
    });

    test('nenhuma linha se repete em lugar nenhum', () {
      final vistas = <String, Object>{};
      void registra(String s, Object onde) {
        final chave = s.toLowerCase().replaceAll(RegExp(r'[^\wà-ú{}=]+'), ' ').trim();
        expect(vistas[chave], isNull, reason: '"$s" em $onde e ${vistas[chave]}');
        vistas[chave] = onde;
      }

      for (final MapEntry(:key, :value) in falas.entries) {
        for (final l in value) {
          registra(l, key);
        }
      }
      for (final i in Item.values) {
        registra(i.texto.sabor, i);
      }
    });

    test('perguntas: curtas, muitas e sem repetição na partida', () {
      expect(perguntas.length, greaterThanOrEqualTo(40));
      for (final p in perguntas) {
        expect(p.length, lessThanOrEqualTo(60), reason: p);
        expect(palavras(p), lessThanOrEqualTo(8), reason: p);
      }
      final n = Narrador(Random(2));
      expect({for (final _ in perguntas) n.falar(Fala.pergunta)}, hasLength(perguntas.length));
    });
  });

  test('todo texto respeita as regras de voz', () {
    final proibido = RegExp(
      r'!|\.\.\.|…|—|–|  |jogador|morr[aeiu]|\bmort[aeo]|\bmat(a|ar|ou)\b|\balma\b|boa sorte|parabéns|roleta russa|bem-vind|suic[ií]d|'
      r'enforc|\bforca\b|pescoço',
      caseSensitive: false,
    );
    // Só coisas podem ser "ele" ou "ela": quem joga nunca.
    final genero = RegExp(r'\b[dn]?el[ea]s?\b', caseSensitive: false);
    const coisas = {
      'Reclamem com ela', // a escopeta
      'Depois dela, a conta', // a saideira
      'Ele não prometeu nada', // o cano
      'E ela tremia', // a vela
      'Ela testou de volta', // a sorte
      'Uma delas', // as mãos
      'pensando nele', // o cheio
      'pagou por ela', // a verdade
      'a parte dela', // a luz
      'Ela se vira', // a escopeta
    };
    final aspas = RegExp(r"""'((?:[^'\\]|\\.)*)'|"([^"]*)" """.trim());
    var textos = 0;
    for (final arquivo in Directory('lib/content').listSync().whereType<File>()) {
      for (final linha in arquivo.readAsLinesSync()) {
        if (RegExp(r'^\s*(import|export|///?)').hasMatch(linha)) continue;
        for (final a in aspas.allMatches(linha)) {
          var s = a[1] ?? a[2]!;
          textos++;
          // A largada da Corda é a única ordem gritada do jogo.
          if (s != Rotulo.ja) expect(s, isNot(matches(proibido)), reason: '${arquivo.path}: $s');
          for (final c in coisas) {
            s = s.replaceAll(c, '');
          }
          expect(s, isNot(matches(genero)), reason: '${arquivo.path}: $s');
        }
      }
    }
    expect(textos, greaterThan(900));
  });

  group('Narrador', () {
    test('com semente, a noite é sempre a mesma', () {
      List<String> noite() {
        final n = Narrador(Random(42));
        return [for (var i = 0; i < 200; i++) n.falar(Fala.values[i * 7 % Fala.values.length], vars: gente)];
      }

      expect(noite(), noite());
    });

    test('não repete antes de o baralho acabar, nem logo depois', () {
      final n = Narrador(Random(3)), total = falas[Fala.hesitacao]!.length;
      final saem = [for (var i = 0; i < total * 4; i++) n.falar(Fala.hesitacao, vars: gente)];
      expect(saem.take(total).toSet(), hasLength(total));
      for (var i = 0; i + 4 < saem.length; i++) {
        expect(saem.sublist(i, i + 4).toSet(), hasLength(4), reason: 'em $i');
      }
    });

    test('na voz baixa as curtas saem primeiro, e o momento forte não encolhe', () {
      final n = Narrador(Random(4))..baixo = true, todas = falas[Fala.espiaDupla]!;
      final saem = [for (final _ in todas) n.falar(Fala.espiaDupla)];
      expect(saem.toSet(), hasLength(todas.length), reason: 'encurtar não é repetir');
      final curtas = todas.where((l) => l.length <= Narrador.curta).length;
      expect(curtas, greaterThan(1));
      expect(saem.take(curtas).every((s) => s.length <= Narrador.curta), isTrue);
      final fortes = {for (var i = 0; i < 40; i++) Narrador(Random(i)).falar(Fala.ultimaVela, vars: gente)};
      expect(fortes, hasLength(falas[Fala.ultimaVela]!.length));
    });

    test('números por extenso, com maiúscula e plural no lugar', () {
      expect([porExtenso(0), porExtenso(3), porExtenso(20), porExtenso(21)], ['zero', 'três', 'vinte', '21']);
      final n = Narrador(Random(5));
      final cargas = {for (var i = 0; i < 40; i++) n.falar(Fala.cargaVazia, vars: {'cheios': '1', 'vazios': '3'})};
      expect(cargas, contains('Um cheio, três vazios. Hoje a coragem está barata.'));
      expect(n.falar(Fala.clique, vars: {'n': '9'}), anyOf('Nove.', 'Mais um.'));
      for (final f in [Fala.lanceBaixo, Fala.duvido, Fala.quaseNoFim, Fala.clique]) {
        for (final _ in falas[f]!) {
          expect(n.falar(f, vars: {...gente, 'n': '1'}), isNot(matches(RegExp(r'\bum,? (um|\w+s)\b', caseSensitive: false))), reason: f.name);
        }
      }
    });

    test('a condição certa passa na frente, e a errada não sai', () {
      final n = Narrador(Random(6));
      for (var i = 0; i < 6; i++) {
        expect(n.falar(Fala.clique, vars: {'n': '2', 'vez': 'Tião'}), startsWith('Dois.'));
        expect(n.falar(Fala.inicioModo, vars: {'modo': 'quick'}), isNot('Sentem. A noite já começou.'));
      }
    });
  });

  group('qual fala', () {
    test('carga', () {
      LoadInfo c(int cheios, int vazios, {bool hidden = false}) => LoadInfo(
        [for (var i = 0; i < cheios + vazios; i++) i < cheios ? Shell.live : Shell.blank],
        const [[], []],
        hidden: hidden,
      );
      expect(falaDaCarga(c(2, 2)), Fala.cargaEquilibrada);
      expect(falaDaCarga(c(1, 1)), Fala.cargaEquilibrada);
      expect(falaDaCarga(c(1, 3)), Fala.cargaUmCheio);
      expect(falaDaCarga(c(2, 3)), Fala.cargaVazia);
      expect(falaDaCarga(c(3, 1)), Fala.cargaCheia);
      expect(falaDaCarga(c(3, 1, hidden: true)), isNull, reason: 'no Apagão qualquer comentário entrega');
    });

    test('troca de Olho no Olho: as oito casas e o silêncio', () {
      Fala? de(Shell segredo, Shell palavra, bool encara) {
        final m = Match(GameMode.bluff, rng: Random(1))..startRound(first: 0);
        m.bluffBegin();
        if (m.secretFor(0) != segredo) m.bluffToggle();
        m.bluffSay(palavra);
        return falaDaTroca(m.bluffAnswer(face: encara));
      }

      const cheio = Shell.live, vazio = Shell.blank;
      expect(
        [
          de(cheio, vazio, true), de(cheio, vazio, false), de(cheio, cheio, true), de(cheio, cheio, false), //
          de(vazio, cheio, true), de(vazio, cheio, false), de(vazio, vazio, true), de(vazio, vazio, false),
        ],
        [
          Fala.mentiraColou, Fala.mentiraPega, Fala.avisoIgnorado, Fala.verdadePaga, //
          Fala.mentiraEncarada, Fala.medoApagou, Fala.confianca, Fala.verdadeDesacreditada,
        ],
      );
      final m = Match(GameMode.bluff)..startRound(first: 0);
      m.bluffBegin();
      expect(falaDaTroca(m.bluffMute()), Fala.silencio);
    });

    test('lance', () {
      expect([for (var n = 1; n < 6; n++) falaDoLance(n, 6)], [
        Fala.lanceBaixo, Fala.lanceBaixo, Fala.lanceBaixo, Fala.lanceAlto, Fala.lanceMaximo, //
      ]);
    });
  });

  group('VozDaMesa', () {
    test('acompanha partidas inteiras dos cinco modos sem mentir', () {
      final ouvidas = <Fala>{};
      for (final modo in GameMode.values) {
        for (var i = 0; i < 60; i++) {
          narra(modo, i, (m, d) {
            ouvidas.add(d.fala);
            final onde = '${modo.name} $i, ${d.fala.name}: ${d.texto}';
            expect(d.texto.length, lessThanOrEqualTo(Limite.fala), reason: onde);
            expect(d.texto, isNot(matches(RegExp(r'[{}|]'))), reason: onde);
            expect(d.para == null, d.fala.olhar == Olhar.ambos, reason: onde);
            switch (d.fala) {
              case Fala.ultimaVela:
                expect(m.lives, contains(1), reason: onde);
                for (final p in [0, 1]) {
                  if (d.texto.contains(longos[p])) expect(m.lives[p], 1, reason: onde);
                }
              case Fala.ultimaVelaDosDois:
                expect(m.lives, [1, 1], reason: onde);
              case Fala.consolo:
                expect(d.texto, isNot(contains(longos[1 - m.nextStarter!])), reason: onde);
              case Fala.ultimoCartucho:
                expect((m.chamber.length, m.law == Law.apagao), (1, false), reason: onde);
              case Fala.palitinhoAbre || Fala.cordaAbre:
                expect(m.phase, d.fala == Fala.cordaAbre ? MatchPhase.rope : MatchPhase.sticks, reason: onde);
              case Fala.palitinhoPar:
                expect(m.phase, MatchPhase.take, reason: onde);
              case Fala.palitinhoImpar:
                expect(m.log.last.fingers, unorderedEquals([1, 2]), reason: onde);
              case Fala.palitinhoFaltou:
                expect(m.log.last.fingers, contains(0), reason: onde);
                final ninguem = m.log.last.fingers!.every((f) => f == 0);
                expect(d.texto.contains(RegExp('Ninguém|nenhum|Quase')), ninguem, reason: onde);
              case Fala.palitinhoLevou:
                expect(m.log.last.deed, Deed.take, reason: onde);
              case Fala.cordaEmRival || Fala.cordaEmSi:
                final e = m.log.last;
                expect((e.deed, e.amount), (Deed.rope, 1), reason: onde);
                expect(e.target == m.turn, d.fala == Fala.cordaEmSi, reason: onde);
              case Fala.cordaVazio:
                expect((m.log.last.deed, m.log.last.shell), (Deed.rope, V), reason: onde);
              case Fala.cordaArrebentou || Fala.cordaNinguem:
                expect((m.log.last.deed, m.log.last.credit), (Deed.rope, null), reason: onde);
              case Fala.cordaSoUm:
                final e = m.log.last;
                expect((e.deed, e.credit), (Deed.rope, 1 - e.target!), reason: onde);
                if (d.texto.contains(RegExp('tiro foi|vela no|também paga'))) expect(e.shell, C, reason: onde);
                if (d.texto.contains(RegExp('Faltou|deu certo|Vazio'))) expect(e.shell, V, reason: onde);
                if (d.texto.contains(longos[1 - e.target!])) fail('a fama é de quem faltou: $onde');
              case Fala.vendaSai:
                if (d.texto.startsWith('Foram')) expect(m.chamber.length, greaterThan(1), reason: onde);
              case Fala.serradoAcertou:
                expect(m.log.last.amount, 2, reason: onde);
              default:
                break;
            }
            if (deRelance.contains(d.fala)) expect(d.texto.length, lessThanOrEqualTo(Limite.falaCena), reason: onde);
          });
        }
      }
      expect(ouvidas.length, greaterThan(65));
      expect(ouvidas, containsAll(deCena));
    });

    test('fala com quem está de mãos livres', () {
      final v = VozDaMesa(longos, rng: Random(1));
      // Quem hesita, carrega ou foi cobrado está com os botões na frente.
      for (final f in [Fala.hesitacao, Fala.carregar, Fala.cobrar, Fala.pavioAcabando]) {
        expect(v.dizer(f, vez: 0).para, 1, reason: f.name);
      }
      expect(v.dizer(Fala.vazioEmSi, vez: 0).para, isNull);
      expect(v.dizer(Fala.vazioNoRival, vez: 0).para, 0);
      expect(v.dizer(Fala.contaDaDuvida, vez: 0, alvo: 1).para, 1);
    });

    test('o cochicho a quem deu a palavra não depende do segredo', () {
      Dito cochicho(Shell segredo, int semente) {
        final m = Match(GameMode.bluff, rng: Random(1))..startRound(first: 0);
        m.bluffBegin();
        if (m.secretFor(0) != segredo) m.bluffToggle();
        m.bluffSay(Shell.live);
        return VozDaMesa(longos, rng: Random(semente)).palavra(m);
      }

      for (var i = 0; i < 40; i++) {
        final mentira = cochicho(Shell.blank, i), verdade = cochicho(Shell.live, i);
        expect((mentira.fala, mentira.para), (Fala.sustente, 0));
        expect(mentira.texto, verdade.texto);
        expect(mentira.texto, isNot(contains('vazio')));
      }
    });

    test('o saque só vira conversa quando foi reflexo', () {
      final v = VozDaMesa(longos, rng: Random(1));
      expect(v.saque(0, [null, null]), isNull, reason: 'queimou ou foi sorteio');
      expect(v.saque(1, [244, 239]), isNull, reason: 'empate decidido pela arma');
      expect(v.saque(0, [231, 252])!.fala, Fala.saquePorUmFio);
      expect(v.saque(0, [231, 290])!.fala, Fala.saqueGanho);
      expect(v.saque(0, [231, null])!.fala, Fala.saqueGanho);
    });

    test('quem soltou bem depois do clarão não teve mão rápida', () {
      Set<String> de(int reacao) => {
        for (var i = 0; i < 40; i++) VozDaMesa(longos, rng: Random(i)).saque(0, [reacao, i.isEven ? null : reacao + 300])!.texto,
      };
      expect(de(4600), hasLength(3));
      expect(de(4600).join(' '), isNot(contains('rápida')));
      expect(de(231).intersection(de(4600)), isEmpty);
    });

    test('percebe troco, sequência e o escape', () {
      final m = Match(GameMode.classic, rng: Random(1))..startRound(first: 0);
      m.lives.setAll(0, [5, 5]);
      m
        ..maxLives = 5
        ..loads = 1
        ..chamber.addAll(const [Shell.live, Shell.live, Shell.blank, Shell.blank, Shell.blank]);
      final v = VozDaMesa(longos, rng: Random(1));
      Fala atira(int alvo) => v.tiro(m, m.shoot(alvo))!.fala;
      expect(atira(1), Fala.cheioNoRival);
      expect(atira(0), Fala.troco);
      expect(atira(0), Fala.vazioEmSi);
      expect(atira(0), Fala.vazioEmSiSeguido);
      m.lives[1] = 1;
      expect(atira(1), Fala.escapou);
    });

    test('palitinho: cada resultado tem a sua fala, e quem ouve está de mãos livres', () {
      (Fala, int?)? joga(int dele, int meu, {int itens = 2}) {
        final m = table(GameMode.classic, const [C, V], mine: const [Item.sticks], his: List.filled(itens, Item.saw));
        final v = VozDaMesa(longos, rng: Random(1));
        final abre = v.item(m, m.use(0, 0))!;
        expect((abre.fala, abre.para), (Fala.palitinhoAbre, null));
        final d = v.palitinho(m, m.settleSticks(meu, dele));
        return d == null ? null : (d.fala, d.para);
      }

      expect(joga(1, 1), (Fala.palitinhoPar, 1));
      expect(joga(2, 2, itens: 1), isNull, reason: 'um item só vem direto');
      expect(joga(2, 1), (Fala.palitinhoImpar, null));
      expect(joga(1, 0), (Fala.palitinhoFaltou, null));
      expect(joga(0, 1), (Fala.palitinhoFaltou, null));
      expect(joga(0, 0), (Fala.palitinhoFaltou, null));
    });

    test('palitinho: quem faltou é quem leva a fama, e o item sai pelo nome', () {
      final ditos = <String>{};
      for (var i = 0; i < 12; i++) {
        final m = table(GameMode.classic, const [C, V], mine: const [Item.sticks], his: const [Item.cuffs, Item.cuffs]);
        final v = VozDaMesa(longos, rng: Random(i));
        m.use(0, 0);
        final faltou = v.palitinho(m, m.settleSticks(1, 0))!;
        expect(faltou.texto, isNot(contains(longos[0])));
        final d = v.levou(m, m.take(1))!;
        expect((d.fala, d.para), (Fala.palitinhoLevou, 1));
        ditos.addAll([faltou.texto, d.texto]);
      }
      expect(ditos, containsAll(['${longos[1]} perdeu por W.O.', 'Adeus, algemas. Sem choro.']));
    });

    test('corda: a Mesa sabe em quem parou, e só fala de esforço se puxaram', () {
      Fala? puxa(
        List<Shell> carga,
        int? vence, {
        bool arrebentou = false,
        bool sozinho = false,
        bool sorte = false,
        List<int> velas = const [4, 4],
        bool serra = false,
      }) {
        final m = table(GameMode.classic, carga, mine: const [Item.rope]);
        m.lives.setAll(0, velas);
        m
          ..maxLives = 4
          ..sawed = serra;
        final v = VozDaMesa(longos, rng: Random(1));
        expect(v.item(m, m.use(0, 0), sorte: sorte)?.fala, sorte ? isNull : Fala.cordaAbre);
        return v.corda(m, m.settleRope(vence), arrebentou: arrebentou, sozinho: sozinho, sorte: sorte)?.fala;
      }

      expect(puxa(const [C, V], 0), Fala.cordaEmRival);
      expect(puxa(const [C, V], 1), Fala.cordaEmSi);
      expect(puxa(const [V, C], 0), Fala.cordaVazio);
      expect(puxa(const [V, C], 1), Fala.cordaVazio);
      expect(puxa(const [C, V], null, arrebentou: true), Fala.cordaArrebentou);
      expect(puxa(const [C, V], null), Fala.cordaNinguem);
      expect(puxa(const [C, V], 0, sozinho: true), Fala.cordaSoUm);
      expect(puxa(const [V, C], 1, sozinho: true), Fala.cordaSoUm);
      expect(puxa(const [C, V], 0, sorte: true), Fala.garrafaCheio, reason: 'na sorte ninguém suou');
      expect(puxa(const [V, C], 1, sorte: true), Fala.garrafaVazio);
      expect(puxa(const [C, V], 0, serra: true), Fala.serradoAcertou);
      expect(puxa(const [C, V], 1, velas: [2, 4]), Fala.ultimaVela);
      expect(puxa(const [V, C], 0, velas: [4, 1]), Fala.escapou);
      expect(puxa(const [C, V], 0, velas: [4, 1]), isNull, reason: 'a rodada acabou');
    });

    test('corda: quem levou um cheio nela pode dar o troco', () {
      final m = table(GameMode.classic, const [C, V, C, C, V], mine: const [Item.rope]);
      m.lives.setAll(0, [4, 4]);
      m.maxLives = 4;
      final v = VozDaMesa(longos, rng: Random(1));
      m.use(0, 0);
      expect(v.corda(m, m.settleRope(0))!.fala, Fala.cordaEmRival);
      expect(v.tiro(m, m.shoot(1))!.fala, Fala.vazioNoRival);
      expect(v.tiro(m, m.shoot(0))!.fala, Fala.troco);
    });

    test('venda: o pano cai em cochicho para quem usou, e sai para quem ficou no escuro', () {
      final m = table(GameMode.classic, const [C, V, C], mine: const [Item.blindfold]);
      final v = VozDaMesa(longos, rng: Random(1)), r = m.use(0, 0), cai = v.item(m, r)!, sai = v.venda(m, r)!;
      expect((cai.fala, cai.para), (Fala.vendaCai, 0));
      expect((sai.fala, sai.para), (Fala.vendaSai, 1));
      expect({for (var i = 0; i < 12; i++) v.venda(m, r)!.texto}, contains('Foram dois. Pergunte quais.'));
    });

    test('venda: com um cartucho só, a Mesa não fala no plural', () {
      final m = table(GameMode.classic, const [C], mine: const [Item.blindfold]);
      final v = VozDaMesa(longos, rng: Random(1)), r = m.use(0, 0);
      expect({for (var i = 0; i < 12; i++) v.venda(m, r)!.texto}, everyElement(isNot(startsWith('Foram'))));
    });

    test('depois de virar a mesa, a última vela tem o nome certo', () {
      final m = Match(GameMode.chaos, rng: Random(1))..startRound(first: 0);
      final v = VozDaMesa(longos, rng: Random(1));
      m.lives.setAll(0, [2, 5]);
      m
        ..loads = 1
        ..chamber.addAll(const [Shell.live, Shell.blank, Shell.live, Shell.blank]);
      expect(v.tiro(m, m.shoot(0))!.fala, Fala.ultimaVela);
      m.lives.setAll(0, [5, 1]); // a lei trocou as velas
      v.lei(Law.vira);
      expect(v.tiro(m, m.shoot(0))!.fala, isNot(Fala.ultimaVela), reason: 'já tinha sido dita');
    });

    test('o consolo é de quem perdeu, e os talheres só chegam uma vez', () {
      final m = Match(GameMode.quick, rng: Random(1))..startRound(first: 0);
      final v = VozDaMesa(longos, rng: Random(1));
      expect(v.itens(m.load())!.fala, Fala.itensNaMesa);
      m.chamber.clear();
      expect(v.itens(m.load()), isNull);
      m.lives.setAll(0, [0, 1]);
      m
        ..finishRound()
        ..startRound(first: 0);
      final info = m.load(), falado = {for (var i = 0; i < 9; i++) v.itens(info)!.texto};
      expect(info.consoled, 0);
      expect(falado, hasLength(falas[Fala.consolo]!.length));
      expect(falado.where((s) => s.contains(longos[0])), isNotEmpty);
      expect(falado.where((s) => s.contains(longos[1])), isEmpty);
    });

    test('quando o pavio do lance acaba, a casa assume que falou', () {
      final m = Match(GameMode.wager, rng: Random(1))..startRound(first: 0);
      final v = VozDaMesa(longos, rng: Random(1));
      m
        ..load()
        ..wagerOpen()
        ..raise(1);
      expect(v.lance(m, 1)!.fala, Fala.lanceBaixo);
      final casa = v.lance(m, 1, estourou: true)!;
      expect(casa.fala, Fala.pavioFalou);
      expect(casa.texto, contains(RegExp(r'\bum\b')));
      m.doubt();
      expect(v.duvido(m).fala, Fala.duvido);
      expect(v.duvido(m, estourou: true).texto, contains('duvid'));
    });

    test('do título à revanche, a mesma noite não se repete', () {
      final n = Narrador(Random(9)), total = falas[Fala.fimPartida]!.length;
      final fins = {for (var i = 0; i < total; i++) VozDaMesa(longos, narrador: n).fimPartida(0).texto};
      expect(fins, hasLength(total));
      expect(VozDaMesa(longos).narrador, same(Narrador.daNoite));
    });

    test('a caderneta muda a despedida', () {
      final v = VozDaMesa(longos, rng: Random(1));
      expect(v.fimPartida(0, seguidas: 2).fala, Fala.fimPartida);
      expect(v.fimPartida(0, seguidas: 4).fala, Fala.sequencia);
      expect(v.fimPartida(0, jejum: true).fala, Fala.jejum);
    });

    test('a abertura sabe a hora e a dívida', () {
      Set<String> em(int hora, [String? devedor]) => {
        for (var i = 0; i < 30; i++) abertura(devedor: devedor, agora: DateTime(2026, 1, 1, hora), narrador: Narrador(Random(i))),
      };
      expect(em(22).difference(falas[Fala.abertura]!.toSet()), isEmpty);
      expect(em(2).difference(falas[Fala.aberturaMadrugada]!.toSet()), isEmpty);
      expect(em(2, 'Tião').where((s) => s.contains('Tião')), isNotEmpty);
    });
  });

  group('itens', () {
    test('nome, efeito e sabor de todos', () {
      for (final i in Item.values) {
        final t = i.texto;
        expect(t.nome.length, lessThanOrEqualTo(Limite.itemNome), reason: t.nome);
        expect(t.efeito.length, lessThanOrEqualTo(Limite.itemEfeito), reason: t.efeito);
        expect(t.efeitoNaSorte.length, lessThanOrEqualTo(Limite.itemEfeito), reason: t.efeitoNaSorte);
        expect(t.sabor.length, lessThanOrEqualTo(Limite.itemSabor), reason: t.sabor);
      }
      expect([for (final i in Item.values) if (i.texto.efeito != i.texto.efeitoNaSorte) i], [Item.rope, Item.blindfold]);
      expect(Item.blindfold.texto.efeito, contains('$blindfoldShells cartuchos'));
      expect({for (final i in Item.values) i.texto.nome}, hasLength(Item.values.length));
    });

    test('o impedimento diz o motivo das regras, com a voz da casa', () {
      final motivos = <String>{};
      for (var i = 0; i < 80; i++) {
        final rng = Random(i);
        randomMatch(Match(i.isEven ? GameMode.chaos : GameMode.classic, rng: rng), rng, (m) {
          for (final item in Item.values) {
            for (final roubado in [false, true]) {
              final regra = m.blocked(item, stolen: roubado), dito = impedimento(m, item, roubado: roubado);
              expect(dito, vozDoMotivo[regra] ?? regra);
              if (dito != null) expect(dito.length, lessThanOrEqualTo(Limite.aviso), reason: dito);
              if (regra != null) motivos.add(regra);
            }
          }
        });
      }
      expect(motivos, containsAll(vozDoMotivo.keys), reason: 'as regras mudaram um motivo');
      expect(motivos, containsAll(['Nada para ganhar do outro lado', 'As bandejas já estão trocadas']));
      final m = table(GameMode.classic, const [C, V], mine: const [Item.sticks, Item.saw], his: const [Item.coin])..use(0, 0);
      final espera = impedimento(m, Item.saw)!;
      expect(espera, 'A disputa ainda não acabou');
      expect(espera.length, lessThanOrEqualTo(Limite.aviso));
    });
  });

  group('modos', () {
    test('cartaz e primeira vez', () {
      for (final m in GameMode.values) {
        final t = m.texto;
        expect(t.nome.length, lessThanOrEqualTo(Limite.modoNome), reason: t.nome);
        expect(t.gancho.length, lessThanOrEqualTo(Limite.modoGancho), reason: t.gancho);
        expect(t.descricao.length, lessThanOrEqualTo(Limite.modoDescricao), reason: t.descricao);
        expect(t.primeiraVez, hasLength(3), reason: t.nome);
        for (final l in t.primeiraVez) {
          expect(l.length, lessThanOrEqualTo(Limite.modoLinha), reason: l);
        }
        expect(t.duracao, matches(RegExp(r'^\d+ a \d+ min$')));
        expect(t.seloFrente, m == GameMode.bluff);
      }
    });

    test('leis', () {
      for (final l in Law.values) {
        final t = l.texto;
        expect(t.nome.length, lessThanOrEqualTo(Limite.leiNome), reason: t.nome);
        expect(t.frase.length, lessThanOrEqualTo(Limite.leiFrase), reason: t.frase);
        expect(palavras(t.frase), lessThanOrEqualTo(8), reason: t.frase);
        expect(t.detalhe.length, lessThanOrEqualTo(Limite.leiDetalhe), reason: t.detalhe);
      }
    });
  });

  group('fim', () {
    test('o golpe final tem uma frase para cada lado', () {
      for (final modo in GameMode.values) {
        for (final b in FinalBlow.values) {
          final s = MatchSummary(mode: modo, winner: 1, rounds: 1, wins: const [0, 1], blow: b, stats: MatchStats.of(const []));
          Set<String> le(int p) => {for (var i = 0; i < 30; i++) golpeFinal(s, p, longos, Random(i))};
          expect(le(0).intersection(le(1)), isEmpty, reason: '$modo $b');
          for (final f in {...le(0), ...le(1)}) {
            expect(f.length, lessThanOrEqualTo(Limite.fala), reason: f);
            expect(f, isNot(contains('{')), reason: f);
          }
        }
      }
    });

    test('ninguém levanta sem título', () {
      final nomes = <String>{};
      for (final modo in GameMode.values) {
        for (var i = 0; i < 80; i++) {
          final rng = Random(i), m = Match(modo, rng: rng);
          randomMatch(m, rng, (m) => m.thought(Duration(milliseconds: 900 + rng.nextInt(9000))));
          for (final p in [0, 1]) {
            final ts = titulosPara(p, m);
            expect(ts, isNotEmpty);
            expect({for (final t in ts) t.nome}, hasLength(ts.length));
            for (final t in ts) {
              nomes.add(t.nome);
              expect(t.nome.length, lessThanOrEqualTo(Limite.tituloNome), reason: t.nome);
              expect(t.motivo.length, lessThanOrEqualTo(Limite.tituloMotivo), reason: t.motivo);
            }
          }
        }
      }
      expect(nomes.length, greaterThanOrEqualTo(40));
      expect(nomes, containsAll(['Braço de Ferro', 'Dedo Podre', 'Corda Bamba', 'Palito Premiado']));
    });

    test('os dois lados levantam com títulos diferentes, e quase nunca com o genérico', () {
      const genericos = {'A Última Luz', 'Nome na Caderneta'};
      for (final modo in GameMode.values) {
        final semNada = [0, 0];
        for (var i = 0; i < 200; i++) {
          final rng = Random(1000 + i), m = Match(modo, rng: rng);
          randomMatch(m, rng, (_) {});
          final w = m.matchWinner, vence = titulosPara(w, m).first;
          final perde = titulosPara(1 - w, m).where((t) => t.nome != vence.nome);
          expect(perde, isNotEmpty, reason: '${modo.name} $i');
          for (final (lado, t) in [vence, perde.first].indexed) {
            if (genericos.contains(t.nome)) semNada[lado]++;
          }
        }
        for (final (lado, n) in semNada.indexed) {
          expect(n, lessThan(20), reason: '${modo.name}: ${lado == 0 ? 'quem vence' : 'quem perde'} saiu sem história');
        }
      }
    });

    test('o número do título é o número da partida', () {
      final m = table(GameMode.classic, const [C, C, V, V, V], mine: List.filled(4, Item.rope), his: const [Item.saw, Item.coin]);
      m.lives.setAll(0, [5, 5]);
      m.maxLives = 5;
      for (final vence in [0, 0, 0, 1]) {
        m
          ..use(0, m.items[0].indexWhere((i) => i != null))
          ..settleRope(vence);
      }
      final eu = titulosPara(0, m), rival = titulosPara(1, m);
      String de(List<Titulo> ts, String nome) => ts.firstWhere((t) => t.nome == nome).motivo;
      expect(de(eu, 'Braço de Ferro'), startsWith('Venceu 3 de 4 disputas.'));
      expect(de(rival, 'Dedo Podre'), startsWith('Perdeu 3 de 4 disputas.'));
      expect(de(rival, 'Corda Bamba'), startsWith('Perdeu 2 velas na corda.'));
      expect([for (final t in eu) t.nome], isNot(contains('Corda Bamba')));
    });
  });

  group('rótulos', () {
    test('como jogar cabe em seis cartões', () {
      expect(comoJogar, hasLength(6));
      for (final c in comoJogar) {
        expect(c.titulo.length, lessThanOrEqualTo(Limite.cartaoTitulo), reason: c.titulo);
        expect(c.corpo.length, lessThanOrEqualTo(Limite.cartaoCorpo), reason: c.corpo);
      }
    });

    test('dicas de até oito palavras', () {
      for (final d in Dica.values) {
        expect(palavras(d.texto), lessThanOrEqualTo(8), reason: d.texto);
        expect(d.texto.length, lessThanOrEqualTo(Limite.dica), reason: d.texto);
      }
    });

    test('a placa do nome: duas linhas de vinte letras, até oito palavras, sem ponto solto', () {
      const placa = [
        Rotulo.fazMarca, Rotulo.fazEsperarMarca, Rotulo.fazSoltar, Rotulo.fazSoltarJa, Rotulo.fazAtirar, Rotulo.fazSoAtirar, //
        Rotulo.fazAtirarToque, Rotulo.fazSoAtirarToque, Rotulo.fazGirar, Rotulo.fazSoGirar, Rotulo.fazGirarToque, Rotulo.fazSoGirarToque, Rotulo.fazConfirmar, Rotulo.fazGuardar, Rotulo.fazEsperar,
        Rotulo.fazVer, Rotulo.fazTrocar, Rotulo.fazDizer, Rotulo.fazSegurar, Rotulo.fazCobrar, Rotulo.fazCobrarToque, Rotulo.fazVigiar, Rotulo.fazPerguntar, Rotulo.fazDecidir, Rotulo.fazResponder, Rotulo.fazEspiar,
        Rotulo.fazAguardar, Rotulo.fazLance, Rotulo.fazPuxar, Rotulo.fazContar, Rotulo.fazLevar, Rotulo.fazPerder,
        Rotulo.pausaDepoisDoTiro, Rotulo.pausaDepoisDaDisputa, Rotulo.toqueCortado, Rotulo.toqueCortadoSorte,
      ];
      expect(placa.toSet(), hasLength(placa.length), reason: 'cada passo muda o texto');
      for (final o in placa) {
        expect(palavras(o), lessThanOrEqualTo(8), reason: o);
        expect(o.endsWith('.'), o.contains('. ') && o.endsWith('.'), reason: 'ponto só entre duas frases: $o');
      }
      for (final o in [...placa, for (final d in Dica.values) d.texto]) {
        expect(cabeNaPlaca(o), isTrue, reason: o);
      }
    });

    test('ordens das disputas: até oito palavras por frase, e as enormes em metades de até nove letras', () {
      const ordens = [
        Rotulo.valendo, Rotulo.parEhSeu, Rotulo.imparEhSeu, Rotulo.mostreDedos, Rotulo.pronto, Rotulo.dedosDemais, //
        Rotulo.par, Rotulo.impar, Rotulo.ninguem, Rotulo.voceLeva, Rotulo.levaDeVoce, Rotulo.ninguemLeva, Rotulo.levar,
        Rotulo.fazLevar, Rotulo.fazPerder, Rotulo.ja, Rotulo.ritmo, Rotulo.armaGira, Rotulo.dedoAteOSino,
        Rotulo.espereFechar, Rotulo.segureEcubra, Rotulo.tirouDedo, Rotulo.naMaoDetalhe, Rotulo.naSorteDetalhe,
      ];
      for (final o in ordens) {
        for (final frase in o.split('. ')) {
          expect(palavras(frase), lessThanOrEqualTo(8), reason: o);
        }
        expect(o.length, lessThanOrEqualTo(Limite.aviso), reason: o);
      }
      const enormes = [
        Rotulo.segureCorda, Rotulo.bataDedo, Rotulo.cordaPartiu, Rotulo.naoSegurou, Rotulo.naoMostrou, //
        Rotulo.fecheOsOlhos, Rotulo.olhosFechados, Rotulo.podeOlhar, Rotulo.olheParaOLado,
      ];
      for (final (a, b) in enormes) {
        for (final metade in [a, b]) {
          expect(metade, metade.toUpperCase());
          expect(metade.length, lessThanOrEqualTo(9), reason: metade);
        }
      }
    });

    test('apelidos em pares, curtos e únicos', () {
      final nomes = [for (final (a, b) in duplas) ...[a, b]];
      expect(nomes.toSet(), hasLength(nomes.length));
      expect(nomes.every((n) => n.length <= Limite.nome), isTrue);
    });

    test('contas no singular e no plural', () {
      expect(Rotulo.carga(1, 3), '1 cheio, 3 vazios');
      expect([Rotulo.cartuchos(1), Rotulo.cartuchos(5)], ['1 CARTUCHO', '5 CARTUCHOS']);
      expect([Rotulo.faltam(1), Rotulo.faltam(3)], ['FALTA 1', 'FALTAM 3']);
      expect([Rotulo.velas(1), Rotulo.seguidas(3)], ['1 vela', '3 seguidas']);
      expect([Rotulo.espiada(Shell.live, 1), Rotulo.espiada(Shell.blank, 4)], ['No cano: CHEIO', '4º cartucho: VAZIO']);
    });
  });
}
