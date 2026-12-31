import 'dart:io';
import 'dart:math';

import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../game/table.dart' show C, V, all, randomMatch, table;

/// O pior caso de largura: nomes com [Limite.nome] letras, e uma aposta com [Limite.aposta].
const longos = ['Wanderleia', 'Montenegro'];
const gente = {
  'vez': 'Wanderleia', 'rival': 'Montenegro', 'outro': 'Montenegro', 'alvo': 'Montenegro', 'a': 'Wanderleia', 'b': 'Montenegro', //
  'vencedor': 'Wanderleia', 'perdedor': 'Montenegro', 'espera': 'Wanderleia', 'cheios': '4', 'vazios': '4',
  'aposta': 'encher as garrafas de água',
};

/// O que um dia pode ser para a Mesa: um da semana, ou uma data marcada.
const semana = ['seg', 'ter', 'qua', 'qui', 'sex', 'sab', 'dom'];
const datas = {
  'anonovo': Day(2027, 1, 1), 'fico': Day(2027, 1, 9), 'carnaval': Day(2027, 2, 9), 'cinzas': Day(2027, 2, 10), 'bissexto': Day(2028, 2, 29), //
  'santa': Day(2027, 3, 26), 'pascoa': Day(2027, 3, 28), 'mentira': Day(2027, 4, 1), 'trabalho': Day(2027, 5, 1), 'namorados': Day(2027, 6, 12),
  'joao': Day(2027, 6, 24), 'treze': Day(2027, 8, 13), 'sete': Day(2027, 9, 7), 'nhoque': Day(2026, 12, 29), 'vespera': Day(2026, 12, 24),
  'natal': Day(2026, 12, 25), 'ultimo': Day(2026, 12, 31),
};
const _dia = Day(2026, 12, 28);

/// Momentos que se repetem na mesma partida.
const frequentes = {
  Fala.abertura, Fala.inicioPartida, Fala.passaVez, Fala.vazioNoRival, Fala.vazioEmSi, Fala.vazioEmSiSeguido, //
  Fala.cheioNoRival, Fala.cheioEmSi, Fala.troco, Fala.ultimaVela, Fala.ultimoCartucho, Fala.cargaCheia,
  Fala.cargaVazia, Fala.cargaEquilibrada, Fala.cargaUmCheio, Fala.serra, Fala.algema, Fala.algemaQuebrada,
  Fala.moeda, Fala.lupa, Fala.aspirina, Fala.hesitacao, Fala.carregar, Fala.pergunta,
  Fala.sustente, Fala.mentiraEncarada, Fala.confianca, Fala.espiaDupla, Fala.lanceBaixo, Fala.lanceAlto, Fala.duvido,
  Fala.fimRodada, Fala.fimPartida, Fala.revanche, Fala.saqueDemora, Fala.puxaConversa, Fala.relogioConta, Fala.casaCochicho,
};

/// Ditas no meio de Palitinho, Corda, Venda e Relógio, para ler em segundo e meio.
const deCena = {
  Fala.palitinhoAbre, Fala.palitinhoPar, Fala.palitinhoImpar, Fala.palitinhoFaltou, Fala.palitinhoLevou, //
  Fala.cordaAbre, Fala.cordaEmRival, Fala.cordaEmSi, Fala.cordaVazio, Fala.cordaArrebentou, Fala.cordaSoUm,
  Fala.cordaNinguem, Fala.vendaCai, Fala.vendaSai,
  Fala.relogioAbre, Fala.relogioPerto, Fala.relogioLonge, Fala.relogioEmpate, Fala.relogioSegurou, Fala.relogioSorte, Fala.relogioFaltou,
};

/// Tudo o que divide a tela com outra coisa: as cenas, a carta da lei, o saque, o envelope
/// e a pergunta da casa.
const deRelance = {...deCena, Fala.lei, Fala.saqueDemora, Fala.cartaChega, Fala.cartaDeVoces, Fala.relogioConta, Fala.casaCochicho};

/// O que só existe depois de alguma carta.
const dasCartas = {
  Fala.coleteVestido, Fala.coleteSegurou, Fala.coleteAToa, Fala.relogioConta, Fala.devolveuCheio, Fala.devolveuVazio, //
  Fala.puxaConversa, Fala.falou, Fala.casaChama, Fala.casaFileira, Fala.casaUltimaChama, Fala.casaVazio, Fala.casaSorte, Fala.casaAgradece,
  Fala.casaItem, Fala.casaCochicho, Fala.casaPagou, Fala.casaDevolvido, Fala.casaTrombada, Fala.casaNinguem, Fala.casaAcendeu, Fala.casaPerdeu,
  Fala.casaVenceu, Fala.casaFalou, Fala.casaCobra,
};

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
    Fala.cordaSoUm || Fala.casaDevolvido || Fala.casaTrombada || Fala.casaNinguem =>
      const [{'caso': 'cheio'}, {'caso': 'vazio'}, <String, String>{}],
    Fala.vendaSai => const [{'n': '3'}],
    Fala.cartaEspera => const [{'caso': 'conta'}, {'caso': 'abertura'}, <String, String>{}],
    Fala.cartaChega => const [{'carta': '7'}, {'carta': '1'}],
    Fala.cartaDeVoces => const [{'caso': 'setima'}, <String, String>{}],
    Fala.relogioSegurou || Fala.relogioFaltou => const [{'caso': 'ambos'}, <String, String>{}],
    Fala.falou => const [{'caso': 'algema'}, <String, String>{}],
    Fala.ultimaVela => const [{'caso': 'casa'}, <String, String>{}],
    Fala.casaChama => const [{'humor': 'calma'}, {'humor': 'aflita'}, {'caso': 'duas'}, <String, String>{}],
    Fala.casaItem => const [{'item': 'saw'}, {'item': 'magnifier'}, {'item': 'aspirin'}, {'item': 'coin'}],
    Fala.casaPagou => const [{'caso': 'troca'}, {'caso': 'errada'}, <String, String>{}],
    Fala.casaCochicho => const [{'caso': 'espelho'}, <String, String>{}],
    Fala.casaAcendeu => const [{'caso': 'gula'}, <String, String>{}],
    Fala.casaPerdeu => const [{'caso': 'pergunta'}, <String, String>{}],
    Fala.casaFalou => const [{'caso': 'acende'}, {'caso': 'anota'}, <String, String>{}],
    Fala.hesitacao || Fala.cobrar => const [{'mesa': 'casa'}, <String, String>{}],
    Fala.casaFileira => const [{'caso': 'folha'}, <String, String>{}],
    Fala.revanche => const [{'caso': 'manha'}, <String, String>{}],
    Fala.folhinha => [for (final d in [...semana, ...datas.keys]) {'caso': d}, <String, String>{}],
    Fala.folhinhaFim => const [{'caso': 'porta'}, {'caso': 'raso'}, {'caso': 'meio'}, {'caso': 'quase'}, <String, String>{}],
    Fala.amanhece => const [{'caso': 'primeira'}, <String, String>{}],
    Fala.cortesiaPaga || Fala.cortesiaCobra => const [{'caso': 'fiado'}, <String, String>{}],
    Fala.degrau || Fala.degrauAbriu => [for (final c in Cellar.values) {'degrau': c.name}],
    Fala.finale => const [{'caso': 'volta'}, <String, String>{}],
    Fala.finaleAdiado => const [{'caso': 'lei'}, <String, String>{}],
    Fala.finaleFim => const [{'caso': 'calou'}, <String, String>{}],
    Fala.tacha => [for (final d in desenhos.keys) {'caso': d}, <String, String>{}],
    _ => [{'n': '17'}],
  };
  return {
    for (final v in casos)
      for (var i = 0; i < falas[f]!.length * 3; i++) n.falar(f, vars: {...gente, ...v}),
  };
}

/// As linhas de [f] que só saem quando [chave] vale [caso], e as que saem em qualquer um.
Set<String> soEm(Fala f, String caso, [String chave = 'caso']) => {
  for (final l in falas[f]!)
    if (l.startsWith('$chave=$caso|')) l.split('|').last,
};
Set<String> gerais(Fala f) => {for (final l in falas[f]!) if (!l.contains('|')) l};

/// Joga uma partida ao acaso, conta tudo à voz e entrega cada fala a [ouve]. Contra a
/// casa, a dupla [afinada] acerta quem entra na frente: ao acaso, ninguém vence. Ali, da
/// semente 40 em diante, cada quatro descem um degrau, e às vezes alguém fala e assume.
/// Com [folha], a dupla desce a de um dia.
void narra(
  GameMode modo,
  int semente,
  void Function(Match m, Dito d) ouve, {
  VozDaMesa? voz,
  Set<Gift> cartas = const {},
  bool comLeis = false,
  bool afinada = false,
  Day? folha,
}) {
  final rng = Random(semente), v = voz ?? VozDaMesa(longos, rng: rng);
  final m = Match(modo, rng: rng, gifts: cartas, lawful: comLeis, depth: Cellar.values[max(0, semente - 40) ~/ 4 % Cellar.values.length], day: folha);
  bool as(int umEm) => rng.nextInt(umEm) == 0;
  void diz(Dito? d) {
    if (d != null) ouve(m, d);
  }

  // Como o palco: antes de cada decisão, olha se a lâmpada apaga ou volta.
  var escuro = false;
  void lampada() {
    if (m.finale == escuro) return;
    escuro = m.finale;
    diz(v.vigilia(m));
  }

  // Uma chama que a casa tinha anotado: ela cobra depois de cada tiro e de cada pergunta.
  void cobranca() {
    if (m.houseCollects() > 0) diz(v.dizer(Fala.casaCobra));
  }

  // Pela folha do dia, a fileira seguinte está um degrau abaixo: o couro se abre, e quem fala é ele.
  void escada() {
    if (folha != null && m.relit) diz(v.degrau(m));
  }

  void turno() {
    if (m.chamber.isEmpty) {
      final c = m.load();
      if (c.law case final l?) diz(v.lei(l));
      diz(v.carga(c));
      diz(v.itens(c));
      if (c.draw) m.takeTurn(rng.nextInt(2));
    }
    lampada();
    if (semente >= 40 && m.canTell && as(4)) diz(v.dizer(Fala.casaFalou, vars: {'caso': m.houseHears() > 0 ? 'acende' : 'anota'}));
    if (m.law == Law.silencio && as(3)) diz(v.conversa());
    if (m.canAccuse(1 - m.turn) && as(4)) return diz(v.acusou(m.accuse(1 - m.turn)));
    final me = m.turn, dono = m.law == Law.trocada ? 1 - me : me;
    List<int> podem(int d) => [
      for (var i = 0; i < Match.slots; i++)
        if (m.items[d][i] case final it? when m.blocked(it, stolen: d != me) == null) i,
    ];
    final meus = podem(dono);
    if (meus.isNotEmpty && as(2)) {
      final r = m.use(dono, meus[rng.nextInt(meus.length)]), sorte = as(5);
      diz(v.item(m, r, sorte: sorte));
      switch (m.phase) {
        case MatchPhase.watch when !sorte && as(3):
          // Um lado não segurou, ou nenhum: a contagem nem começou.
          final veio = rng.nextInt(3);
          diz(v.relogio(m, m.settleWatch(veio == 0 ? 0 : null, veio == 1 ? 0 : null), sozinho: true));
        case MatchPhase.watch:
          diz(v.conta());
          int? solta() => as(8) ? null : 5000 + rng.nextInt(5000);
          final a = solta(), b = as(5) ? a : solta();
          diz(v.relogio(m, m.settleWatch(a, b), sorte: sorte));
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
    // On the leaf of the day a pair in tune reads each other with the gun in hand too: by
    // guessing, nobody gets down to the sun.
    final naCasa = modo == GameMode.house && (folha != null && afinada ? m.chamber.first == C : !as(3));
    final r = as(15) ? m.timeout() : m.shoot(m.law == Law.garrafa ? m.spin() : (naCasa ? Match.house : (modo == GameMode.house ? me : rng.nextInt(2))));
    diz(v.tiro(m, r));
    escada();
    cobranca();
    if (m.law == Law.firme && as(3)) m.flinch(rng.nextInt(2));
    if (r.draw) m.takeTurn(rng.nextInt(2));
    if (!m.roundOver && m.chamber.isNotEmpty) diz(v.vez(m));
  }

  void pergunta() {
    final [a, b] = m.houseAsks();
    final lados = v.cochichos(espelho: m.mirrored);
    expect(lados.first.texto, isNot(lados.last.texto));
    expect([for (final d in lados) d.para], [0, 1]);
    lados.forEach(diz);
    diz(v.casa(m, afinada ? m.houseFront(a == V, a != V) : m.houseFront(as(2), as(2))));
    escada();
    cobranca();
  }

  void troca() {
    m.bluffBegin();
    lampada();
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
    lampada();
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
        case GameMode.house when m.houseTurn:
          pergunta();
        case GameMode.quick || GameMode.classic || GameMode.chaos || GameMode.house:
          turno();
      }
    }
    diz(v.fimRodada(m.finishRound(), m));
  }
  diz(escuro ? v.fimDaVigilia(m) : v.fimPartida(m.matchWinner, m: m));
}

int palavras(String s) => s.split(' ').length;

/// [s] se parte em até duas linhas de [largura] letras, como na placa do nome. Palavra de
/// uma letra só e número não ficam no fim da linha: descem com a seguinte.
bool cabeNaPlaca(String s, [int largura = Limite.placa]) {
  final w = s.replaceAllMapped(RegExp(r'(?<!\S)(\S|\d+) (?=\S)'), (m) => '${m[1]}\u00A0').split(' ');
  return [
    for (var i = 1; i <= w.length; i++) [w.take(i).join(' '), w.skip(i).join(' ')],
  ].any((linhas) => linhas.every((l) => l.length <= largura));
}

/// Quem vencer esta rodada vence a partida.
bool decide(Match m) => m.wins.every((w) => w == m.mode.winsNeeded - 1);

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
    // Sem artigo, porque o artigo escolheria entre "o" e "a", "rival" só serve de cartaz
    // ou de botão. Em frase, vale o nome, ou "o outro lado".
    final rival = RegExp(r'(?<!\{)\brival\b(?!\.)', caseSensitive: false);
    const cartazes = {'Rival carrega. Você acredita?', 'rival'}; // e a variável das linhas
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
          if (!cartazes.contains(s) && !vozDoMotivo.containsKey(s)) expect(s, isNot(matches(rival)), reason: '${arquivo.path}: $s');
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
      final n = Narrador(Random(3)), total = gerais(Fala.hesitacao).length;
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
      expect(fortes, hasLength(falas[Fala.ultimaVela]!.where((l) => !l.startsWith('caso=')).length));
    });

    test('números por extenso, com maiúscula e plural no lugar', () {
      expect([porExtenso(0), porExtenso(3), porExtenso(20), porExtenso(21)], ['zero', 'três', 'vinte', '21']);
      final n = Narrador(Random(5));
      final cargas = {for (var i = 0; i < 40; i++) n.falar(Fala.cargaVazia, vars: {'cheios': '1', 'vazios': '3'})};
      expect(cargas, contains('Um cheio, três vazios. Hoje a coragem está barata.'));
      expect(n.falar(Fala.clique, vars: {'n': '9'}), anyOf('Nove.', 'Mais um.'));
      final placa = {for (var i = 0; i < 40; i++) n.falar(Fala.ultimaVela, vars: {for (final k in gente.keys) k: '7'})};
      expect(placa.where((l) => l.contains('7')), isNotEmpty);
      expect(placa.where((l) => l.toLowerCase().contains('sete')), isEmpty, reason: 'nome não é conta: $placa');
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
    test('acompanha partidas inteiras dos seis modos, com e sem cartas, sem mentir', () {
      final ouvidas = <Fala>{};
      for (final modo in GameMode.values) {
        for (var i = 0; i < 80; i++) {
          var promessas = 0;
          narra(modo, i, (m, d) {
            ouvidas.add(d.fala);
            final onde = '${modo.name} $i, ${d.fala.name}: ${d.texto}';
            expect(d.texto.length, lessThanOrEqualTo(Limite.fala), reason: onde);
            expect(d.texto, isNot(matches(RegExp(r'[{}|]'))), reason: onde);
            expect(d.para == null, d.fala.olhar == Olhar.ambos, reason: onde);
            if (modo == GameMode.house) expect(d.texto.toLowerCase(), isNot(contains('rival')), reason: onde);
            late final fim = m.log.last;
            switch (d.fala) {
              case Fala.coleteSegurou || Fala.coleteAToa:
                final e = m.log.lastWhere((e) => e.vest != null);
                expect(e.vest, d.fala == Fala.coleteSegurou ? Vest.held : Vest.fell, reason: onde);
                expect(d.texto, isNot(contains(longos[1 - e.target!])), reason: onde);
              case Fala.relogioPerto || Fala.relogioLonge || Fala.relogioSorte:
                final perdeu = 1 - fim.credit!;
                expect((fim.deed, m.cuffed[perdeu]), (Deed.watch, true), reason: onde);
                if (d.fala != Fala.relogioSorte) expect(d.texto, isNot(contains(longos[1 - perdeu])), reason: onde);
              case Fala.relogioEmpate:
                expect((fim.deed, fim.credit), (Deed.watch, null), reason: onde);
              case Fala.relogioSegurou:
                expect(fim.fingers, contains(watchLimit), reason: onde);
                for (final p in [0, 1]) {
                  if (d.texto.contains(longos[p])) expect(fim.fingers![p], watchLimit, reason: onde);
                }
              case Fala.relogioFaltou:
                final ninguem = fim.fingers!.every((ms) => ms == watchLimit);
                expect((fim.deed, fim.credit == null), (Deed.watch, ninguem), reason: onde);
                expect(d.texto.contains(RegExp('sozinha|folga|à toa')), ninguem, reason: onde);
                if (!ninguem) expect(d.texto, isNot(contains(longos[fim.credit!])), reason: 'a fama é de quem faltou: $onde');
              case Fala.devolveuCheio || Fala.devolveuVazio:
                expect((fim.deed, fim.shell), (Deed.back, d.fala == Fala.devolveuCheio ? C : V), reason: onde);
                expect(d.texto, isNot(contains(longos[fim.who])), reason: 'o nome é de quem atirou: $onde');
              case Fala.falou:
                expect(fim.deed, Deed.accuse, reason: onde);
              case Fala.casaFileira:
                expect((m.relit, m.row), (true, 1), reason: onde);
              case Fala.casaUltimaChama:
                expect(m.flamesLeft, 1, reason: onde);
              case Fala.casaAcendeu || Fala.casaTrombada || Fala.casaNinguem:
                expect((fim.deed, fim.fingers![0] == fim.fingers![1]), (Deed.house, true), reason: onde);
                if (d.fala != Fala.casaAcendeu) expect(fim.fingers!.first, d.fala == Fala.casaTrombada ? 1 : 0, reason: onde);
                if (d.fala == Fala.casaAcendeu) expect(soEm(d.fala, 'gula').contains(d.texto), m.under(Cellar.greed), reason: onde);
              case Fala.casaFalou:
                expect((m.talked > 0, m.owedFlames > 0), (true, soEm(d.fala, 'anota').contains(d.texto)), reason: onde);
                if (m.owedFlames > 0) expect(m.flames, modo.flames, reason: 'só se anota o que não cabe: $onde');
              case Fala.casaPerdeu:
                final golpe = m.log.lastWhere((e) => e.deed == Deed.shot || e.deed == Deed.house);
                expect((m.flamesLeft, golpe.target), (0, Match.house), reason: onde);
                if (soEm(d.fala, 'pergunta').contains(d.texto)) expect(golpe.deed, Deed.house, reason: onde);
              case Fala.casaPagou || Fala.casaDevolvido:
                final dela = m.log[m.log.length - 2];
                expect((fim.deed, fim.target), (Deed.house, Match.house), reason: onde);
                expect(dela.shell, d.fala == Fala.casaPagou ? C : V, reason: onde);
              case Fala.ultimaVela:
                expect(m.lives, contains(1), reason: onde);
                for (final p in [0, 1]) {
                  if (d.texto.contains(longos[p])) expect(m.lives[p], 1, reason: onde);
                }
              case Fala.ultimaVelaDosDois:
                expect((m.lives[0], m.lives[1], decide(m)), (1, 1, false), reason: 'na que decide, quem fala é o palco: $onde');
              case Fala.finale:
                expect((m.finale, soEm(d.fala, 'volta').contains(d.texto)), (true, promessas++ > 0), reason: onde);
              case Fala.finaleAdiado:
                final lei = fim.deed == Deed.load;
                expect((m.finale, m.roundOver, promessas > 0), (false, false, true), reason: onde);
                expect((lei, lei ? m.law == Law.fartura : fim.item == Item.aspirin), (soEm(d.fala, 'lei').contains(d.texto), true), reason: onde);
                expect(d.texto, isNot(contains(longos[1 - fim.who])), reason: 'o nome é de quem tomou: $onde');
              case Fala.finaleFim:
                expect((m.matchOver, promessas > 0), (true, true), reason: onde);
                expect(soEm(d.fala, 'calou').contains(d.texto), m.summary().blow == FinalBlow.silence, reason: onde);
                expect(d.texto, isNot(contains(longos[1 - m.matchWinner])), reason: 'quem perdeu já sabe: $onde');
              case Fala.casaAgradece:
                expect((fim.deed, fim.target, fim.shell, fim.amount > 0, fim.forced), (Deed.shot, fim.who, C, true, false), reason: onde);
              case Fala.casaSorte:
                expect((fim.deed, fim.target, fim.shell, m.turn), (Deed.shot, fim.who, V, fim.who), reason: 'a vez ficou: $onde');
              case Fala.casaVazio:
                expect((fim.deed, fim.target, fim.shell, m.houseTurn), (Deed.shot, Match.house, V, true), reason: onde);
              case Fala.estouroCheio || Fala.estouroVazio:
                expect((fim.forced, fim.shell), (true, d.fala == Fala.estouroCheio ? C : V), reason: onde);
              case Fala.consolo:
                expect(d.texto, isNot(contains(longos[1 - m.nextStarter!])), reason: onde);
              case Fala.provinha:
                expect((modo, m.round, m.loads, m.items[1 - m.turn].contains(Item.magnifier)), (GameMode.classic, 0, 2, true), reason: onde);
                expect(d.texto, isNot(contains(longos[m.turn])), reason: 'a lupa é de quem espera: $onde');
              case Fala.ultimoCartucho:
                expect((m.chamber.length, m.untold), (1, false), reason: onde);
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
            if (i.isOdd && modo != GameMode.house) expect(dasCartas, isNot(contains(d.fala)), reason: onde);
          }, cartas: i.isEven ? all : const {}, comLeis: i % 4 == 0, afinada: i % 4 < 2);
        }
      }
      expect(ouvidas.length, greaterThan(95));
      expect({...dasCartas, ...deCena, Fala.finale, Fala.finaleAdiado, Fala.finaleFim}.difference(ouvidas), isEmpty);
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

    test('uma vela de cada lado: na rodada que decide, a Mesa guarda o que tem a dizer para o escuro', () {
      for (final (modo, placar, fala) in [
        (GameMode.classic, [0, 0], Fala.ultimaVelaDosDois), (GameMode.classic, [1, 0], Fala.ultimaVelaDosDois), //
        (GameMode.classic, [1, 1], null), (GameMode.quick, [0, 1], Fala.ultimaVelaDosDois), (GameMode.quick, [1, 1], null), (GameMode.chaos, [0, 0], null),
      ]) {
        for (final corda in [false, true]) {
          final m = table(modo, const [C, V, V, C], mine: const [Item.rope]), v = VozDaMesa(longos, rng: Random(1));
          m.wins.setAll(0, placar);
          m.lives.setAll(0, [1, 2]);
          if (corda) m.use(0, 0);
          final onde = '${modo.name} $placar, corda: $corda';
          expect((corda ? v.corda(m, m.settleRope(0)) : v.tiro(m, m.shoot(1)))?.fala, fala, reason: onde);
          expect((m.lives[0], m.lives[1], decide(m)), (1, 1, fala == null), reason: onde);
        }
      }
    });

    test('a promessa de silêncio é curta, é só da Mesa, e pode ser feita de novo', () {
      for (final d in [...ditosDe(Fala.finale), ...ditosDe(Fala.finaleAdiado)]) {
        expect(d.length, lessThanOrEqualTo(36), reason: 'os olhos estão nas chamas: $d');
        // Quem está jogando pode falar à vontade, e Silêncio é o nome de uma lei.
        expect(d, isNot(matches(RegExp(r'silêncio|shh|falem|calem|quietos|psiu', caseSensitive: false))), reason: d);
        // A última vela vai e volta: nada aqui pode ser para sempre, nem contar as vezes.
        expect(d, isNot(matches(RegExp(r'nunca|segund|primeir|duas vezes|acabou', caseSensitive: false))), reason: d);
      }
      for (final (f, caso) in [(Fala.finale, 'volta'), (Fala.finaleAdiado, 'lei'), (Fala.finaleFim, 'calou')]) {
        expect(soEm(f, caso), hasLength(3), reason: f.name);
        expect(falas[f]!.length - 3, inInclusiveRange(6, 8), reason: f.name);
        expect(VozDaMesa(longos, rng: Random(1)).dizer(f, vez: 1).para, isNull, reason: f.name);
      }
      expect(falas[Fala.finaleFim]!.where((l) => l.contains('{vez}')).length, greaterThanOrEqualTo(4));
      // No Duelo, quem vence pode ter mais de uma vela acesa.
      expect(ditosDe(Fala.finaleFim).join(' '), isNot(matches(RegExp(r'\buma (luz|vela|chama)\b'))));
    });

    test('a última vela: promete, é interrompida pela Aspirine, e promete de novo', () {
      final ditas = <Fala, Set<String>>{};
      for (var i = 0; i < 60; i++) {
        final m = table(GameMode.quick, const [C, V, C, V], his: const [Item.aspirin]), v = VozDaMesa(longos, rng: Random(i));
        m.wins.setAll(0, [1, 1]);
        v.rodada(m);
        m.lives.setAll(0, [1, 2]);
        void ouve(Fala f, {required bool volta}) {
          final d = v.vigilia(m);
          expect(d.fala, f);
          if (f == Fala.finale) expect(soEm(f, 'volta').contains(d.texto), volta, reason: d.texto);
          (ditas[f] ??= {}).add(d.texto);
        }

        expect(v.tiro(m, m.shoot(1)), isNull);
        ouve(Fala.finale, volta: false);
        m.use(1, 0);
        ouve(Fala.finaleAdiado, volta: false);
        v.tiro(m, m.shoot(0));
        expect(v.tiro(m, m.shoot(1)), isNull);
        ouve(Fala.finale, volta: true);
      }
      expect(ditas[Fala.finale], hasLength(falas[Fala.finale]!.length));
      expect(ditas[Fala.finaleAdiado], hasLength(falas[Fala.finaleAdiado]!.length - 3));
      expect(ditas[Fala.finaleAdiado], contains('Foi ${longos[1]}. Eu estava quieta.'));
    });

    test('a última vela: quando é a casa que paga, a Mesa não põe a culpa em ninguém', () {
      final ditas = <String>{};
      for (var i = 0; i < 200; i++) {
        final m = table(GameMode.chaos, const [], seed: i, gifts: all), v = VozDaMesa(longos, rng: Random(i));
        m.lives.setAll(0, [1, 1]);
        expect(v.vigilia(m).fala, Fala.finale);
        if (m.load().law == Law.fartura) ditas.add(v.vigilia(m).texto);
      }
      expect(ditas, soEm(Fala.finaleAdiado, 'lei'));
    });

    test('a última vela sem tiro: quem calou ouve o que faltou, quem teve medo lê na conta', () {
      for (final calou in [true, false]) {
        final ditas = <String>{}, contas = <String>{};
        for (var i = 0; i < 60; i++) {
          final m = Match(GameMode.bluff, rng: Random(i))..startRound(first: 0), v = VozDaMesa(longos, rng: Random(i));
          m.lives.setAll(0, [1, 1]);
          m.bluffBegin();
          expect(v.vigilia(m).fala, Fala.finale);
          if (calou) {
            m.bluffMute();
          } else {
            if (m.secretFor(0) == C) m.bluffToggle();
            m
              ..bluffSay(C)
              ..bluffAnswer(face: false);
          }
          m.finishRound();
          final perdeu = calou ? 0 : 1, s = m.summary();
          expect((s.blow, s.winner), (calou ? FinalBlow.silence : FinalBlow.fear, 1 - perdeu));
          final d = v.fimDaVigilia(m);
          expect((d.fala, d.para), (Fala.finaleFim, null));
          expect(d.texto, isNot(contains(longos[perdeu])));
          ditas.add(d.texto);
          contas.add(golpeFinal(s, perdeu, longos, Random(i)));
        }
        final daquele = soEm(Fala.finaleFim, 'calou');
        expect(ditas, calou ? daquele : hasLength(falas[Fala.finaleFim]!.length - 3));
        expect(ditas.intersection(daquele), calou ? daquele : isEmpty);
        // A conta de quem perdeu diz o porquê, e não fala de tiro.
        expect(contas.join(' '), contains(calou ? 'Uma palavra salvava a vela' : 'O medo soprou a última'));
        expect(contas.join(' '), isNot(matches(RegExp('tiro|chei|clarão', caseSensitive: false))));
      }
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

    test('a primeira lupa da noite é de quem espera, e os talheres ainda estão por vir', () {
      final m = Match(GameMode.classic, rng: Random(1))..startRound(first: 0);
      final v = VozDaMesa(longos, rng: Random(1));
      expect(v.itens(m.load()), isNull);
      m.chamber.clear();
      final info = m.load(), falado = {for (var i = 0; i < 9; i++) v.itens(info)!.texto};
      expect(info.tasted, 1);
      expect(falado, hasLength(falas[Fala.provinha]!.length));
      expect(falado.where((s) => s.contains(longos[1])), isNotEmpty);
      expect(falado.where((s) => s.contains(longos[0])), isEmpty);
      m.lives.setAll(0, [0, 1]);
      m
        ..finishRound()
        ..startRound(first: 0);
      expect(m.load().tasted, isNull);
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
        for (var i = 0; i < 30; i++) abertura(devedor: devedor, agora: DateTime(2026, 1, 1, hora), narrador: Narrador(Random(i))).texto,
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
      expect([for (final i in Item.values) if (i.texto.efeito != i.texto.efeitoNaSorte) i], [Item.rope, Item.blindfold, Item.watch]);
      expect(Item.blindfold.texto.efeito, contains('$blindfoldShells cartuchos'));
      expect({for (final i in Item.values) i.texto.nome}, hasLength(Item.values.length));
    });

    test('o impedimento diz o motivo das regras, com a voz da casa', () {
      final motivos = <String>{};
      for (var i = 0; i < 80; i++) {
        final rng = Random(i);
        randomMatch(Match(i.isEven ? GameMode.chaos : GameMode.classic, rng: rng, gifts: i % 4 < 2 ? all : const {}), rng, (m) {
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
      for (final m in motivos) {
        expect(vozDoMotivo[m] ?? m, isNot(contains('Rival')), reason: 'em frase, é "o outro lado"');
      }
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
        expect(t.seloFrente, m == GameMode.bluff || m == GameMode.house, reason: 'onde se lê a cara de alguém');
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
      for (final modo in GameMode.values.where((m) => m != GameMode.house)) {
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
      for (final modo in GameMode.values.where((m) => m != GameMode.house)) {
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

    test('o relógio também é disputa, para quem venceu e para quem perdeu', () {
      final m = table(GameMode.classic, const [C, C, V, V, V], mine: List.filled(4, Item.watch));
      for (final (eu, rival) in const [(7000, 9000), (7000, 9000), (7000, 9000), (9000, 9000)]) {
        m
          ..use(0, m.items[0].indexWhere((i) => i != null))
          ..settleWatch(eu, rival)
          ..cuffed.fillRange(0, 2, false);
      }
      String de(int p, String nome) => titulosPara(p, m).firstWhere((t) => t.nome == nome).motivo;
      expect(de(0, 'Braço de Ferro'), startsWith('Venceu 3 de 4 disputas.'));
      expect(de(1, 'Dedo Podre'), startsWith('Perdeu 3 de 4 disputas.'));
    });
  });

  group('A Casa Joga', () {
    /// A casa perguntou, e as duas pessoas responderam. [velas] e [chamas] como estavam:
    /// sem dizer, todas acesas.
    (Dito, HouseResult) pergunta(
      List<Shell> querem,
      bool a,
      bool b, {
      int? chamas,
      int fileira = 0,
      List<int>? velas,
      List<bool>? coletes,
      int semente = 0,
    }) {
      for (var i = semente;; i++) {
        final m = Match(GameMode.house, rng: Random(i), gifts: all)..startRound(first: 0);
        m
          ..houseTurn = true
          ..flames = chamas ?? m.flames
          ..row = fileira;
        if (velas != null) m.lives.setAll(0, velas);
        if (coletes != null) m.vests.setAll(0, coletes);
        final v = VozDaMesa(longos, rng: Random(i))..rodada(m);
        if ('${m.houseAsks()}' != '$querem') continue;
        final r = m.houseFront(a, b);
        return (v.casa(m, r)!, r);
      }
    }

    test('cada resposta tem a sua fala', () {
      Fala de(List<Shell> c, bool a, bool b, {int? chamas, int fileira = 0, List<int>? velas, List<bool>? coletes}) =>
          pergunta(c, a, b, chamas: chamas, fileira: fileira, velas: velas, coletes: coletes).$1.fala;
      expect(de(const [V, C], true, false), Fala.casaDevolvido);
      expect(de(const [V, V], false, true), Fala.casaDevolvido);
      expect(de(const [C, V], true, false), Fala.casaPagou);
      expect(de(const [C, C], false, true), Fala.casaPagou);
      expect(de(const [C, V], true, true), Fala.casaTrombada);
      expect(de(const [V, V], false, false), Fala.casaNinguem);
      expect(de(const [V, C], true, true, chamas: 4), Fala.casaAcendeu, reason: 'a primeira vez é para aprender');
      expect(de(const [V, C], true, false, chamas: 1), Fala.casaFileira);
      expect(de(const [V, C], true, false, chamas: 2), Fala.casaDevolvido, reason: 'ainda vem outra fileira');
      expect(de(const [V, C], true, false, chamas: 2, fileira: 1), Fala.casaUltimaChama);
      expect(de(const [C, V], true, false, velas: const [2, 3]), Fala.ultimaVela);
      expect(de(const [C, V], true, false, coletes: const [true, false]), Fala.coleteSegurou);
      expect(de(const [V, V], true, false, coletes: const [true, false]), Fala.coleteAToa);
    });

    test('quem entrou errado ouve que era a vez da outra pessoa', () {
      final ditas = {for (var i = 0; i < 40; i++) pergunta(const [C, V], true, false, semente: i * 9).$1.texto};
      expect(ditas, hasLength(3));
      expect(ditas, contains('Se fosse ${longos[1]}, quem pagava era eu.'));
      expect(pergunta(const [C, V], true, false).$2.inTune, isFalse, reason: 'as regras concordam');
      expect(pergunta(const [C, C], true, false).$2.inTune, isTrue);
    });

    test('o cochicho não entrega o cartucho, porque o papel se lê dos dois lados', () {
      for (final l in falas[Fala.casaCochicho]!) {
        final dito = l.replaceFirst('caso=espelho|', '');
        expect(dito, isNot(matches(RegExp(r'\||chei|vazi|chumbo|cliqu|vela|sorte|azar|perig', caseSensitive: false))), reason: l);
      }
    });

    test('com as velas acesas, a casa nunca convida ninguém a falar', () {
      final convite = RegExp(r'\bfal(em|e|ar)\b|\bconvers(em|e|ar)\b|\bdig(am|a)\b|\bperguntem?\b|\brespond(am|a)\b|\bcontem\b|\bavis(em|e)\b|combinaram\?|falou\?', caseSensitive: false);
      expect('Última vela de Brasa. Falem baixo.', matches(convite));
      final ditas = <String>{};
      for (var i = 0; i < 160; i++) {
        narra(GameMode.house, i, (m, d) {
          if (!m.roundOver && d.fala != Fala.inicioModo) ditas.add(d.texto);
        }, cartas: Gift.values.toSet(), afinada: i.isOdd);
      }
      // E o que o palco diz por conta própria.
      for (final f in const [Fala.casaDesconfia, Fala.casaFalou, Fala.casaCobra, Fala.degrau]) {
        ditas.addAll(ditosDe(f));
      }
      final dupla = VozDaMesa(longos, rng: Random(1), casa: true);
      for (var i = 0; i < 40; i++) {
        ditas.addAll([for (final f in const [Fala.hesitacao, Fala.cobrar]) dupla.dizer(f, vez: 0).texto]);
      }
      expect(ditas.length, greaterThan(150));
      expect(ditas.where(convite.hasMatch), isEmpty);
      expect(ditas, containsAll([for (final l in soEm(Fala.ultimaVela, 'casa')) if (!l.contains('{')) l]));
    });

    test('no espelho, a casa só cochicha o que é verdade ali, e fora dele nunca isso', () {
      Set<String> ouve({required bool espelho}) {
        final v = VozDaMesa(longos, rng: Random(1), casa: true);
        return {for (var i = 0; i < 60; i++) for (final d in v.cochichos(espelho: espelho)) d.texto};
      }

      final no = ouve(espelho: true), fora = ouve(espelho: false);
      expect(no, hasLength(greaterThanOrEqualTo(8)));
      expect(fora, hasLength(greaterThanOrEqualTo(14)));
      expect(no.intersection(fora), isEmpty);
      // Ali quem viu o seu foi você.
      expect(no.join(' '), isNot(matches(RegExp('viu o seu|não conto|Leia em|que ${longos[1]} viu'))));
      expect(fora.join(' '), isNot(matches(RegExp('já sabe|Você sabe|da sua conta'))));
    });

    HouseBill conta({
      bool venceu = false, int fileira = 0, int chamas = 5, int perguntas = 9, int certas = 4, int moedas = 4, //
      List<int> entrou = const [6, 5], int juntos = 2, int ninguem = 2, Tune jeito = Tune.strangers, int? faltou, //
      Cellar degrau = Cellar.door, int falaram = 0, int emSi = 0, int errando = 0, int acertando = 0,
    }) => (
      won: venceu, row: fileira, flames: venceu ? 0 : chamas, asked: perguntas, inTune: certas, strangers: moedas, //
      stepped: entrou, crashes: juntos, blanks: ninguem, tune: jeito, missed: faltou, depth: degrau, talked: falaram, //
      // Uma das velas de cada conta é sempre da outra pessoa: a Mesa soma as duas.
      lost: [(self: min(emSi, 1), wrong: errando, fated: 0), (self: max(emSi - 1, 0), wrong: 0, fated: acertando)],
    );
    MatchSummary fim(HouseBill c, {FinalBlow golpe = FinalBlow.rival, DayMark? folha}) => MatchSummary(
      mode: GameMode.house, winner: c.won ? 0 : 1, rounds: 1, wins: c.won ? const [1, 0] : const [0, 1], //
      blow: golpe, stats: MatchStats.of(const []), house: c, leaf: folha,
    );

    test('uma conta só: a mesma frase e o mesmo apelido dos dois lados', () {
      for (final venceu in [true, false]) {
        for (final b in FinalBlow.values) {
          for (var n = 0; n < 12; n++) {
            final s = fim(conta(venceu: venceu, perguntas: n, certas: n ~/ 2), golpe: b), frase = golpeFinal(s, 0, longos, Random(n));
            expect(golpeFinal(s, 1, longos, Random(n + 1)), frase);
            expect(frase.length, lessThanOrEqualTo(Limite.fala), reason: frase);
          }
        }
      }
      for (var i = 0; i < 60; i++) {
        final rng = Random(i), m = Match(GameMode.house, rng: rng);
        randomMatch(m, rng, (_) {});
        final [dela, dele] = [for (final p in [0, 1]) [for (final t in titulosPara(p, m)) (t.nome, t.motivo)]];
        expect(dela, dele);
        expect(dela.last.$1, apelidoDaDupla(m.houseBill).nome, reason: 'sempre há um');
      }
    });

    test('o apelido diz como a dupla jogou, com os números da noite', () {
      final motivos = <Tune, String>{};
      for (final jeito in Tune.values) {
        for (final (certas, moedas) in const [(4, 4), (3, 4), (5, 4), (9, 4)]) {
          final t = apelidoDaDupla(conta(jeito: jeito, certas: certas, moedas: moedas));
          expect(t.nome.length, lessThanOrEqualTo(Limite.tituloNome), reason: t.nome);
          expect(t.motivo.length, lessThanOrEqualTo(Limite.tituloMotivo), reason: t.motivo);
          expect(t.motivo, contains(RegExp(r'\d')), reason: t.motivo);
          motivos[jeito] = t.motivo;
        }
      }
      expect({for (final j in Tune.values) apelidoDaDupla(conta(jeito: j)).nome}, hasLength(Tune.values.length));
      expect(motivos[Tune.shield], contains('6 vezes'), reason: 'quem mais entrou');
      expect(motivos[Tune.heroes], contains('juntos 2 vezes'));
      expect(motivos[Tune.breath], contains('todas as 9'));
      expect(apelidoDaDupla(conta(certas: 3)).motivo, 'Acertaram 3 de 9. Duas moedas acertariam 4.');
      expect(apelidoDaDupla(conta()).motivo, contains('igual'));
      expect(apelidoDaDupla(conta(certas: 5)).motivo, contains('elogio'));
      expect(apelidoDaDupla(conta(perguntas: 0, certas: 0, moedas: 0)).motivo, isNot(contains(RegExp(r'\d'))));
      // Quem segurou FALAMOS contou que falou: o elogio ao silêncio não é para essa dupla.
      for (final jeito in Tune.values) {
        for (final certas in const [10, 12]) {
          for (final falaram in const [1, 2]) {
            final t = apelidoDaDupla(conta(jeito: jeito, perguntas: 12, certas: certas, falaram: falaram));
            expect(t.motivo.length, lessThanOrEqualTo(Limite.tituloMotivo), reason: t.motivo);
            expect(t.motivo, isNot(matches(RegExp('não ouvi|não se combina'))), reason: t.motivo);
          }
        }
      }
    });

    test('o que nem toda dupla consegue: o porão, o FALAMOS e o silêncio de verdade', () {
      List<Titulo> de(HouseBill c) => facanhasDaDupla(c);
      List<String> nomes(HouseBill c) => [for (final t in de(c)) t.nome];
      for (final d in Cellar.values) {
        final c = conta(venceu: true, degrau: d), t = de(c);
        expect(nomes(c), [if (d == Cellar.bottom) 'Fundo do Poço', if (d.index >= 4) 'Olho de Gato'], reason: d.name);
        if (d.index >= 4) expect(t.last.motivo, contains('no degrau ${d.index + 1}.'));
        expect(nomes(conta(degrau: d)), isEmpty, reason: 'só quem venceu: ${d.name}');
      }
      expect(nomes(conta(falaram: 2)), isEmpty);
      expect(de(conta(falaram: 3)).single.motivo, startsWith('Falaram 3 vezes e contaram.'), reason: 'a honestidade vale até perdendo');
      expect([nomes(conta(venceu: true, perguntas: 11)), nomes(conta(perguntas: 12)), nomes(conta(venceu: true, perguntas: 12, falaram: 1))], everyElement(isEmpty));
      expect(de(conta(venceu: true, perguntas: 14)).single.motivo, startsWith('14 perguntas e nenhuma palavra.'));
      final tudo = [
        for (final (d, n) in const [(Cellar.bottom, 12), (Cellar.bottom, 0)]) ...de(conta(venceu: true, degrau: d, perguntas: 24, falaram: n)),
      ];
      expect({for (final t in tudo) t.nome}, hasLength(4));
      for (final t in tudo) {
        expect(t.nome.length, lessThanOrEqualTo(Limite.tituloNome), reason: t.nome);
        expect(t.motivo.length, lessThanOrEqualTo(Limite.tituloMotivo), reason: t.motivo);
        expect(t.motivo.split('. '), hasLength(2), reason: 'a conta fica com a segunda quando as duas não cabem: ${t.motivo}');
      }
      // O fundo é uma vez na vida: passa na frente mesmo repetido. Os outros esperam a novidade.
      final fundo = [...de(conta(venceu: true, degrau: Cellar.bottom)), apelidoDaDupla(conta())], abismo = fundo.skip(1).toList();
      expect(escolheApelido(fundo, (_) => true).nome, 'Fundo do Poço');
      expect(escolheApelido(abismo, (n) => n == 'Olho de Gato').nome, 'Nunca Se Viram');
    });

    test('o que só uma folha do dia dá, e o que ela tira de outra mesa', () {
      List<Titulo> de(int degraus, {int dias = 1}) {
        final folha = DayMark(_dia, steps: degraus);
        return facanhasDaDupla(conta(venceu: folha.dawn, degrau: folha.at, fileira: folha.at.index, falaram: 1), folha: folha, dias: dias);
      }

      List<String> nomes(int degraus, {int dias = 1}) => [for (final t in de(degraus, dias: dias)) t.nome];
      expect([for (var n = 0; n <= 8; n++) nomes(n)], [
        ['Visita de Médico'], for (var n = 1; n < 7; n++) <String>[], ['Bateu na Trave'], ['Viraram a Noite', 'Fundo do Poço', 'Olho de Gato'], //
      ]);
      expect([for (var n = 1; n < 22; n++) if (nomes(4, dias: n).isNotEmpty) n], [7, 14, 21]);
      expect(de(4, dias: 14).single.motivo, 'Vieram 14 dias seguidos. Essa vela não apaga.');
      for (final t in [...de(0), ...de(7, dias: 364), ...de(8)]) {
        expect(t.motivo.length, lessThanOrEqualTo(Limite.tituloMotivo), reason: t.motivo);
        expect(t.motivo.split('. '), hasLength(2), reason: 'a conta fica com a segunda quando as duas não cabem: ${t.motivo}');
      }
      expect(escolheApelido(de(8), (_) => true).nome, 'Viraram a Noite', reason: 'mesmo repetido, é o que a noite foi');
      // E a partida leva a folha até lá.
      final m = Match(GameMode.house, rng: Random(1), gifts: all, day: _dia)..startRound(first: 0);
      m.lives[0] = 0;
      m.finishRound();
      expect([for (final t in titulosPara(0, m, dias: 7)) t.nome], ['Vela de Sete Dias', 'Visita de Médico', 'Nunca Se Viram']);
    });

    test('cobraram, e o pavio acabou: ninguém diz que a vez ficou, nem agradece', () {
      for (final (cano, fala) in const [(C, Fala.estouroCheio), (V, Fala.estouroVazio)]) {
        final m = table(GameMode.house, [cano, V, C], gifts: all);
        expect((VozDaMesa(longos, rng: Random(1))..rodada(m)).tiro(m, m.timeout())!.fala, fala);
      }
    });

    test('quem espera ali é metade da dupla, e tem um baralho só seu', () {
      final nela = VozDaMesa(longos, rng: Random(1), casa: true), fora = VozDaMesa(longos, rng: Random(1));
      for (final f in const [Fala.hesitacao, Fala.cobrar]) {
        Set<String> de(VozDaMesa v) => {for (var i = 0; i < 90; i++) v.dizer(f, vez: 0).texto};
        final ditas = de(nela);
        expect(ditas, hasLength(soEm(f, 'casa', 'mesa').length));
        expect(ditas.intersection(de(fora)), isEmpty, reason: f.name);
        expect(ditas.join(' '), isNot(contains(longos[1])), reason: 'é com essa pessoa que ela fala');
      }
    });

    test('perderam na última pergunta: a conta diz de quem era o vazio, e quem viu', () {
      // Na mesa: sobrou uma vela para cada lado, e entrou quem não devia.
      final m = Match(GameMode.house, rng: Random(4), gifts: all)..startRound(first: 0);
      List<Shell> na;
      do {
        m.houseTurn = true;
        na = m.houseAsks();
        if (na[0] == na[1]) m.houseFront(true, false);
        m
          ..lives.setAll(0, [1, 1])
          ..flames = 5;
      } while (na[0] == na[1]);
      final certa = na.indexOf(V);
      m.houseFront(certa == 1, certa == 0);
      expect(m.roundOver, isTrue);
      m.finishRound();
      expect(golpeFinal(m.summary(), 0, longos), contains(longos[certa]));

      for (final p in [0, 1]) {
        final frases = {for (var n = 0; n < 3; n++) golpeFinal(fim(conta(faltou: p, perguntas: n + 3)), 0, longos)};
        expect(frases, hasLength(3));
        expect(frases, contains('O cartucho de ${longos[p]} era vazio. Só ${longos[1 - p]} sabia.'));
        for (final f in frases) {
          expect(f, contains(longos[1 - p]), reason: 'só quem estava do outro lado viu');
        }
      }
    });

    test('no espelho, quem sabia do vazio era a própria pessoa', () {
      var espelhos = 0, janelas = 0;
      for (var i = 0; i < 400; i++) {
        final rng = Random(i), m = Match(GameMode.house, rng: rng, depth: Cellar.values[3 + i % 5])..startRound(first: 0);
        var espelho = false;
        while (!m.roundOver) {
          if (m.houseTurn) {
            espelho = m.mirrored;
            m.houseAsks();
            m.houseFront(rng.nextBool(), rng.nextBool());
          } else {
            if (m.chamber.isEmpty) m.load();
            m.shoot(rng.nextInt(3) == 0 ? m.turn : Match.house);
          }
        }
        m.finishRound();
        final c = m.houseBill, frase = golpeFinal(m.summary(), 0, longos), certa = c.missed;
        if (certa == null || frase.startsWith('Falta')) continue;
        espelho ? espelhos++ : janelas++;
        final viu = longos[espelho ? certa : 1 - certa];
        expect(frase, matches(RegExp('Só $viu |\\. $viu sabia')), reason: '$i, pergunta ${c.asked}, no espelho: $espelho');
      }
      expect([espelhos, janelas], everyElement(greaterThan(20)));
    });

    test('acertaram quase tudo e perderam: a conta diz o que levou as velas', () {
      Set<String> de({int perguntas = 11, int certas = 10, int emSi = 0, int errando = 0, int acertando = 0, int chamas = 5, int fileira = 0}) => {
        for (var n = 0; n < 2; n++)
          golpeFinal(fim(conta(perguntas: perguntas + n, certas: certas + n, emSi: emSi, errando: errando, acertando: acertando, chamas: chamas, fileira: fileira)), 0, longos),
      };
      final comum = de();
      expect(comum, contains('Fui eu. Sem cadeira e sem pressa.'));
      final cano = de(emSi: 4, acertando: 2, errando: 1), sina = de(emSi: 2, acertando: 2, errando: 1), erros = de(errando: 3, acertando: 1);
      expect([cano, sina, erros], everyElement(hasLength(2)));
      expect({...comum, ...cano, ...sina, ...erros}, hasLength(8));
      expect(cano, everyElement(contains('cano')));
      expect(sina, everyElement(contains('ois cheios')));
      expect(erros, everyElement(contains(RegExp('Erraram pouco|poucos erros'))));
      // Um terço errado já não é quase tudo: a conta mostra sozinha.
      expect(de(certas: 8, acertando: 5), comum);
      expect(de(perguntas: 2, certas: 2, acertando: 5).difference(comum), isEmpty, reason: 'duas perguntas não dizem nada de ninguém');
      for (final (chamas, falta) in const [(1, 'Faltava uma chama. '), (2, 'Faltavam duas chamas. ')]) {
        for (final (velas, porque) in [
          (de(emSi: 4, chamas: chamas, fileira: 1), 'O cano levou mais velas que eu.'),
          (de(acertando: 4, chamas: chamas, fileira: 1), 'Com dois cheios, alguém sempre paga.'),
          (de(errando: 4, chamas: chamas, fileira: 1), 'E foram tão poucos erros.'),
        ]) {
          expect(velas, {'$falta$porque'});
          expect(velas.single.length, lessThanOrEqualTo(60), reason: 'três linhas na conta');
        }
      }
    });

    test('o fundo do porão tem uma despedida só dele', () {
      Set<String> de(Cellar d) => {for (var n = 9; n < 12; n++) golpeFinal(fim(conta(venceu: true, degrau: d, perguntas: n)), 0, longos)};
      expect(de(Cellar.bottom), {
        'Não sobrou degrau nem noite. Sobraram vocês.', 'Desceram até sair do outro lado. Era dia.', 'Não olharam para baixo. Olharam para a frente.', //
      });
      for (final d in Cellar.values.take(7)) {
        expect(de(d).intersection(de(Cellar.bottom)), isEmpty, reason: d.name);
      }
    });

    test('perderam por pouco: a conta diz por quanto', () {
      String de(int fileira, int chamas, {int? faltou}) => golpeFinal(fim(conta(fileira: fileira, chamas: chamas, faltou: faltou)), 0, longos);
      expect(de(1, 1), 'Faltava uma chama. Eu já suava verniz.');
      expect(de(1, 2, faltou: 0), 'Faltavam duas chamas. E o cartucho de ${longos[0]} era vazio.');
      expect(de(1, 2, faltou: 0).length, lessThanOrEqualTo(Limite.fala));
      expect(de(1, 3), isNot(contains('Falta')));
      expect(de(0, 1), isNot(contains('Falta')), reason: 'ainda vinha outra fileira');
      expect(golpeFinal(fim(conta(fileira: 1, chamas: 1, degrau: Cellar.bottom)), 0, longos), 'Faltava uma chama. O galo já limpava a garganta.');
      // Pela folha do dia são oito fileiras, uma por degrau.
      for (final c in Cellar.values) {
        final frase = golpeFinal(fim(conta(fileira: c.index, chamas: 1, degrau: c), folha: DayMark(_dia, steps: c.index)), 0, longos);
        expect(frase.startsWith('Falta'), c == Cellar.bottom, reason: '${c.name}: $frase');
      }
    });

    test('na Caderneta, a sintonia tem o que dizer de zero a cem', () {
      final frases = {fraseDaSintonia(0, 0), for (var n = 0; n <= 100; n++) for (final total in [100, 101]) fraseDaSintonia(n, total)};
      expect(frases.length, greaterThanOrEqualTo(12));
      for (final f in frases) {
        expect(f.length, lessThanOrEqualTo(Limite.tituloMotivo), reason: f);
      }
      expect(fraseDaSintonia(9, 9), isNot(fraseDaSintonia(8, 9)));
    });
  });

  group('o porão', () {
    final abaixo = Cellar.values.skip(1);
    Iterable<String> linhas(Fala f, Cellar c) => [for (final l in falas[f]!) if (l.startsWith('degrau=${c.name}|')) l.split('|').last];

    test('cada degrau tem nome, regra e sabor, e a regra se entende sozinha', () {
      for (final c in Cellar.values) {
        final DegrauTexto(:nome, :regra, :sabor) = c.texto;
        expect(nome.length, lessThanOrEqualTo(Limite.degrauNome), reason: nome);
        expect(regra.length, lessThanOrEqualTo(Limite.degrauRegra), reason: regra);
        expect(sabor.length, lessThanOrEqualTo(Limite.degrauSabor), reason: sabor);
        // Ela sai no meio das outras: nada de "também", "agora" ou "aqui".
        expect(regra, isNot(matches(RegExp(r'\b(também|agora|aqui|ainda|além|mais uma)\b', caseSensitive: false))), reason: regra);
        expect(regra, isNot(contains(nome.split(' ').last)), reason: 'o nome já está em cima: $regra');
      }
      for (final de in <String Function(DegrauTexto)>[(t) => t.nome, (t) => t.regra, (t) => t.sabor]) {
        expect({for (final c in Cellar.values) de(c.texto)}, hasLength(Cellar.values.length));
      }
    });

    test('a regra diz o número que as regras usam', () {
      Match em(Cellar c) => Match(GameMode.house, rng: Random(1), gifts: all, depth: c)..startRound(first: 0);
      expect(em(Cellar.blink).config.itemsPerLoad - em(Cellar.lean).config.itemsPerLoad, 1);
      expect(Cellar.lean.texto.regra, contains('um item a menos'));
      final fundo = em(Cellar.bottom).config;
      expect((fundo.lives, fundo.itemsPerLoad), (2, em(Cellar.blink).config.itemsPerLoad));
      expect(Cellar.bottom.texto.regra, allOf(startsWith('Duas velas'), endsWith('os itens voltam.')));
      expect([em(Cellar.lean).untold, em(Cellar.mute).untold], [false, true]);
      final m = em(Cellar.greed)
        ..flames = 4
        ..houseTurn = true
        ..houseAsks();
      expect(m.houseFront(true, true).lit, 2);
      expect(Cellar.greed.texto.regra, contains('duas chamas'));
      expect([em(Cellar.mute), em(Cellar.hurry)].map((m) => (m..houseTurn = true..houseAsks()).houseTakesBack()), [true, false]);
      expect(Cellar.hurry.texto.regra, contains('nada se refaz'));
      final e = em(Cellar.mirror);
      expect([for (var n = 0; n < 4; n++) (e..asked = n).mirrored], [false, true, false, true]);
      expect(Cellar.mirror.texto.regra, startsWith('Pergunta sim, pergunta não'));
    });

    test('quem desce ouve o nome do degrau, e nada do que já está escrito no cartão', () {
      final v = VozDaMesa(longos, rng: Random(1), casa: true);
      for (final c in abaixo) {
        final t = c.texto, nome = t.nome.toLowerCase(), cartao = '${t.regra} ${t.sabor}'.toLowerCase(), ditas = linhas(Fala.degrau, c);
        expect(ditas, hasLength(5), reason: c.name);
        for (final l in ditas) {
          expect(l.toLowerCase(), contains(nome.substring(2)), reason: 'sem o artigo');
          for (final frase in l.toLowerCase().split(RegExp(r'[.?,] ?')).where((f) => f.isNotEmpty && f != nome)) {
            expect(cartao, isNot(contains(frase)), reason: l);
          }
        }
        final m = Match(GameMode.house, rng: Random(1), depth: c)..startRound(first: 0);
        expect({for (final _ in ditas) v.degrau(m).texto}, ditas.toSet());
        expect(v.dizer(Fala.degrauAbriu, vars: {'degrau': c.name}).texto, linhas(Fala.degrauAbriu, c).single, reason: 'cada um se abre uma vez só');
      }
      expect([for (final f in [Fala.degrau, Fala.degrauAbriu]) ...linhas(f, Cellar.door)], isEmpty, reason: 'na porta ninguém desceu ainda');
    });

    test('a Mesa desconfia sem acusar, e sem dizer há quantas perguntas', () {
      for (final l in falas[Fala.casaDesconfia]!) {
        expect(l, isNot(matches(RegExp(r'mentir|trapa|roub|falaram|combinaram|três|\d', caseSensitive: false))), reason: l);
      }
    });
  });

  // O fim dela também é segredo: docs/FOLHINHA.md.
  group('a folhinha', () {
    Match folha(Day d, {int degrau = 0}) => Match(GameMode.house, rng: Random(1), gifts: all, day: d)
      ..startRound(first: 0)
      ..row = degrau;
    VozDaMesa voz([int semente = 1]) => VozDaMesa(longos, rng: Random(semente), casa: true);
    String verso(Day d, [int semente = 1]) => voz(semente).inicio(folha(d)).texto;

    test('o verso é o da data, se o dia tiver uma, e o da semana se não tiver', () {
      for (final MapEntry(key: data, value: d) in datas.entries) {
        expect(d.efemeride, data, reason: '$d');
        expect(soEm(Fala.folhinha, data), contains(verso(d)), reason: '$d');
      }
      final noAno = <String>[];
      for (var d = const Day(2027, 1, 1); d.year < 2028; d += 1) {
        if (d.efemeride case final data?) {
          noAno.add(data);
        } else {
          expect(soEm(Fala.folhinha, semana[d.weekday - 1]), contains(verso(d)), reason: '$d');
        }
      }
      expect({...noAno, 'bissexto'}, datas.keys.toSet());
      expect(noAno, hasLength(lessThan(30)), reason: 'data marcada é exceção');
    });

    test('a frase é a mesma em todo aparelho, e leva um mês para voltar', () {
      final outubro = [for (var i = 0; i < 28; i++) const Day(2027, 10, 1) + i];
      expect({for (final d in outubro) verso(d)}, hasLength(28));
      for (final d in outubro) {
        expect({for (var s = 0; s < 6; s++) verso(d, s)}, hasLength(1), reason: '$d');
      }
      expect(verso(outubro.first), isNot(verso(outubro.first + 7)));
      // As de todo ano mudam de um para o outro, e a de todo mês, de um para o outro.
      for (final data in const ['vespera', 'natal', 'ultimo', 'anonovo', 'mentira']) {
        final Day(:year, :month, :day) = datas[data]!;
        expect(verso(Day(year + 1, month, day)), isNot(verso(datas[data]!)), reason: data);
      }
      final nhoques = [for (var n = 0; n < 24; n++) verso(Day(2026 + n ~/ 12, n % 12 + 1, n % 12 == 1 ? 28 : 29))];
      for (var i = 1; i < 24; i++) {
        expect(nhoques[i], isNot(nhoques[i - 1]), reason: 'mês ${i + 1}');
      }
    });

    test('cada degrau fala uma vez por folha, e em cinco dias não se repete', () {
      for (final c in Cellar.values.skip(1)) {
        final cinco = [for (var i = 0; i < 5; i++) voz(i).degrau(folha(_dia + i, degrau: c.index))];
        expect({for (final d in cinco) d.texto}, soEm(Fala.degrau, c.name, 'degrau'), reason: c.name);
        // É dita por cima da fileira que acende: tem de caber nesse tempo.
        expect(cinco.map((d) => d.tempo), everyElement(lessThan(3.3)), reason: c.name);
      }
    });

    test('folhas inteiras, da porta até onde der, sem mentir', () {
      final ate = <int>{};
      var desceram = 0, anunciadas = 0;
      for (var i = 0; i < 160; i++) {
        final d = _dia + i;
        final ditas = <Fala>[], degraus = <Cellar>[];
        late Match partida;
        narra(GameMode.house, i, (m, dito) {
          partida = m;
          ditas.add(dito.fala);
          final onde = '$d, ${m.depth.name}, ${dito.fala.name}: ${dito.texto}';
          expect(gerais(Fala.casaFileira), isNot(contains(dito.texto)), reason: 'ali a próxima fileira está um degrau abaixo: $onde');
          switch (dito.fala) {
            case Fala.casaFileira:
              expect((m.relit, soEm(dito.fala, 'folha').contains(dito.texto)), (true, true), reason: onde);
            case Fala.degrau:
              expect(soEm(dito.fala, m.depth.name, 'degrau'), contains(dito.texto), reason: onde);
              degraus.add(m.depth);
            case Fala.casaUltimaChama:
              expect((m.depth, m.flames), (Cellar.bottom, 1), reason: onde);
            case Fala.casaChama when m.log.last.amount == 1:
              expect(soEm(dito.fala, m.depth.index < 4 ? 'calma' : 'aflita', 'humor'), contains(dito.texto), reason: onde);
            default:
              break;
          }
        }, cartas: all, afinada: i % 4 > 0, folha: d);
        final chegou = partida.mark!.steps;
        expect(degraus, Cellar.values.skip(1).take(min(chegou, 7)), reason: '$d');
        expect((ditas.first, ditas.last), (Fala.folhinha, chegou == 8 ? Fala.amanhece : Fala.folhinhaFim), reason: '$d');
        expect(ditas.toSet().intersection(const {Fala.casaPerdeu, Fala.casaVenceu, Fala.inicioModo, Fala.vazioEmSi}), isEmpty);
        ate.add(chegou);
        desceram += degraus.length;
        anunciadas += ditas.where((f) => f == Fala.casaFileira).length;
      }
      expect(ate, containsAll([0, 4, 8]), reason: 'da porta ao sol: $ate');
      expect(anunciadas / desceram, inInclusiveRange(.35, .65), reason: 'metade das vezes, a escada chega sem ser anunciada');
    });

    test('quem parou ouve até onde foi, e nunca que venceu nem que perdeu', () {
      const alturas = ['porta', 'raso', 'raso', 'meio', 'meio', 'meio', 'quase', 'quase'];
      for (final (n, altura) in alturas.indexed) {
        final v = voz(n), m = folha(_dia, degrau: n);
        final ditos = [for (var i = 0; i < 60; i++) v.fimPartida(1, m: m)];
        expect({for (final d in ditos) d.fala}, {Fala.folhinhaFim});
        expect({for (final d in ditos) d.texto}, {...soEm(Fala.folhinhaFim, altura), ...gerais(Fala.folhinhaFim)}, reason: '$n');
      }
      for (final l in falas[Fala.folhinhaFim]!) {
        expect(l, isNot(matches(RegExp(r'perd|venc|ganh|parab|\bsol\b|tentem', caseSensitive: false))), reason: l);
      }
    });

    test('amanhece: ela só diz que é a primeira vez quando é', () {
      final v = voz(), primeira = soEm(Fala.amanhece, 'primeira').single;
      expect({for (var i = 0; i < 20; i++) v.amanhece((_) => false).texto}, {primeira});
      for (final apelido in doSol) {
        final outras = {for (var i = 0; i < 40; i++) v.amanhece((n) => n == apelido).texto};
        expect(outras, gerais(Fala.amanhece), reason: 'quem já levou $apelido');
      }
      expect({for (var i = 0; i < 40; i++) v.amanhece().texto}, isNot(contains(primeira)));
      // Pelo porão ou pela folha, quem vence no fundo ouve isto, e nada de derrota da casa.
      for (final m in [folha(_dia, degrau: 7), Match(GameMode.house, rng: Random(1), depth: Cellar.bottom)..startRound(first: 0)]) {
        m.flames = 0;
        expect(v.fimPartida(0, m: m).fala, Fala.amanhece);
      }
      // E quem pede outra ali mesmo faz anoitecer.
      expect({for (var i = 0; i < 12; i++) v.revanche(0, manha: true).texto}, soEm(Fala.revanche, 'manha'));
      expect({for (var i = 0; i < 40; i++) v.revanche(0).texto}, gerais(Fala.revanche));
      // Nada ali comemora: ela repara.
      for (final l in falas[Fala.amanhece]!) {
        expect(l, isNot(matches(RegExp(r'parab|venc|ganh|consegui|merec|enfim|finalmente|primeira vez', caseSensitive: false))), reason: l);
      }
    });

    test('o título: o lacre da folhinha, a carta, a manhã, o papel na gaveta, quem deve, a folha de hoje e a gerência, nessa ordem', () {
      Set<String> em({bool lacre = false, bool carta = false, bool manha = false, bool papel = false, String? devedor, bool folha = false, bool estreia = false, bool arrancada = false, (String, String)? donos, int hora = 22}) => {
        for (var i = 0; i < 400; i++)
          abertura(lacre: lacre, carta: carta, manha: manha, papel: papel, devedor: devedor, folha: folha, estreia: estreia, arrancada: arrancada, donos: donos, agora: DateTime(2026, 1, 1, hora), narrador: Narrador(Random(i)), rng: Random(i + 1000)).texto,
      };
      const eles = ('Tião', 'Bia');
      Set<String> de(Fala f) => {for (final l in falas[f]!) l.replaceAll('{perdedor}', 'Tião').replaceAll('{a}', 'Tião').replaceAll('{b}', 'Bia')};
      // Quem joga só a primeira noite guarda o celular sabendo que amanhã tem folha.
      expect(em(lacre: true, carta: true, devedor: 'Tião'), de(Fala.aberturaLacre));
      for (final l in falas[Fala.aberturaLacre]!) {
        expect(l, allOf(matches(RegExp('por dia|todo dia', caseSensitive: false)), contains('cartas')), reason: 'há uma por dia, e abre com as cartas');
      }
      expect(em(carta: true, manha: true, papel: true, devedor: 'Tião', folha: true, donos: eles), soEm(Fala.cartaEspera, 'abertura'));
      for (final hora in const [2, 22]) {
        expect(em(manha: true, papel: true, devedor: 'Tião', folha: true, donos: eles, hora: hora), de(Fala.aberturaManha), reason: 'de manhã, ela não olha o relógio');
      }
      expect(em(papel: true, devedor: 'Tião', folha: true, donos: eles), de(Fala.aberturaPapel), reason: 'são três vezes, se tanto, na vida do aparelho');
      expect(em(estreia: true, papel: true, devedor: 'Tião', folha: true, donos: eles), de(Fala.aberturaFolha), reason: 'a primeira vez que ela está inteira ali');
      expect(em(devedor: 'Tião', folha: true, donos: eles), de(Fala.revanchePendente));
      expect(em(folha: true), {...de(Fala.aberturaFolha), ...de(Fala.abertura)});
      expect(em(folha: true, donos: eles), {...de(Fala.aberturaFolha), ...de(Fala.aberturaDonos), ...de(Fala.abertura)});
      expect(em(donos: eles).intersection(de(Fala.aberturaFolha)), isEmpty, reason: 'sem folha na parede, não se fala dela');
      // A de hoje já saiu, e quem está lá é a de amanhã: não há hora em que se diga que ela espera.
      expect(em(arrancada: true), {...de(Fala.aberturaAmanha), ...de(Fala.abertura)});
      expect(em(arrancada: true, estreia: true, papel: true, devedor: 'Tião', donos: eles), de(Fala.aberturaAmanha), reason: 'quem acaba de arrancar a de hoje vai embora sabendo da outra');
      expect(em(arrancada: true, devedor: 'Tião'), de(Fala.revanchePendente));
      expect(em(arrancada: true, manha: true), de(Fala.aberturaManha));
    });

    test('contar para alguém: quatro linhas, a escada em oito bolinhas, nada de quem, e onde se acha o jogo', () {
      const azul = '\u{1F535}', vermelha = '\u{1F534}', preta = '\u{26AB}', amarela = '\u{1F7E1}';
      for (var n = 0; n <= 8; n++) {
        for (final perguntas in const [0, 12]) {
          final t = textoParaContar(DayMark(_dia, steps: n, flames: n * 3, asked: perguntas, inTune: perguntas * 3 ~/ 4)), linhas = t.split('\n');
          expect(linhas, hasLength(5), reason: t);
          expect(linhas.first, 'CHUMBO, 28 de dezembro');
          expect(linhas[1], n == 8 ? amarela * 8 : azul * n + vermelha + preta * (7 - n), reason: t);
          expect(linhas[2], startsWith(switch (n) { 0 => 'Na porta.', 7 => 'Último degrau.', 8 => 'Amanheceu.', _ => 'Degrau ${n + 1}.' }));
          expect(linhas[2].endsWith(' Sintonia: 9 de 12.'), perguntas > 0, reason: t);
          expect(linhas.last, matches(RegExp(r'^[a-z.]+/[a-z]+/chumbo$')), reason: 'sozinho na linha, qualquer conversa faz dele um link');
          expect(linhas.take(4).join(' '), isNot(matches(RegExp(r'https?:|www|\.com|@|#|\b(Casa|Mesa|porão|carta)\b'))), reason: t);
          expect(linhas.map((l) => l.length), everyElement(lessThanOrEqualTo(34)), reason: 'uma linha em qualquer conversa: $t');
        }
      }
    });
  });

  group('por conta da casa', () {
    test('uma linha só diz tudo: é uma pergunta, é a dois, e quem paga se acertarem', () {
      for (final l in falas[Fala.cortesia]!) {
        expect(l, allOf(contains('uma pergunta'), contains(RegExp('[Aa]cert(em|arem), (e )?eu pago\\.\$'))), reason: l);
        expect(l, contains(RegExp('Do mesmo lado|a dois|Façam as pazes')), reason: 'quem acabou de brigar não sabe que joga junto: $l');
        // Nunca ouviram falar da Casa, nem das chamas dela.
        expect(l, isNot(matches(RegExp(r'\bcasa\b|chama|juntos|juntas|vocês dois|carta', caseSensitive: false))), reason: l);
        // O palco espera por ela até três segundos e seis.
        expect(Dito(Fala.cortesia, l, null).tempo, lessThan(3.65), reason: l);
      }
    });

    test('a casa paga a conta, não a louça', () {
      final v = VozDaMesa(longos, rng: Random(1), casa: true);
      for (final f in const [Fala.cortesiaPaga, Fala.cortesiaCobra]) {
        expect({for (var i = 0; i < 30; i++) v.dizer(f).texto}, gerais(f), reason: 'sem nada valendo, não se fala do combinado');
        for (final a in apostas) {
          for (var i = 0; i < 4; i++) {
            final d = v.dizer(f, vars: {'caso': 'fiado', 'aposta': a, 'perdedor': longos[1]});
            expect(d.texto.length, lessThanOrEqualTo(Limite.fala), reason: d.texto);
            expect(d.texto, matches(RegExp('${a.substring(1)}|combinado')), reason: d.texto);
            expect(gerais(f), isNot(contains(d.texto)));
          }
        }
      }
      expect(gerais(Fala.cortesiaPaga).join(' '), isNot(contains('combinado')));
    });
  });

  // Aqui mora o segredo do jogo: docs/CARTAS.md.
  group('as sete cartas', () {
    final seis = Gift.values.take(6), setima = Gift.owners.carta;

    test('o segredo está inteiro', () {
      expect([for (final g in seis) g.carta.corpo[0]].join(), Rotulo.jogo);
      expect([for (final l in setima.corpo.split('\n')) l[0]].join(), 'VOLTEM');
      for (final g in seis) {
        expect(g.carta.corpo, matches(RegExp(r'\bvolt(o|a|am|em|amos|aram)\b', caseSensitive: false)), reason: '${g.name}: alguém volta, ou é esperado');
        expect((g.carta.envelope, g.carta.capitular), ('Para quem voltar', true));
      }
      expect((setima.envelope, setima.capitular), ('Para quem voltou', false), reason: 'a letra grande tomaria a margem');
      expect(Gift.tab.carta.corpo, contains('as primeiras letras'));
      expect(setima.corpo, contains('Leiam as primeiras letras.'));
    });

    test('sete donos, todos de madeira, como a Mesa sempre disse', () {
      final arvores = RegExp('Carvalho|Pereira|Nogueira|Pinheiro|Oliveira|Salgueiro');
      final donos = [for (final g in seis) ...arvores.allMatches(g.carta.assinatura).map((a) => a[0])];
      expect((donos.length, donos.toSet().length), (7, 6));
      expect(setima.assinatura, 'Peroba, mesa');
      expect(setima.corpo, contains('Os sete fui eu'));
      expect(falas.values.expand((l) => l).join(' '), contains('sete donos'));
    });

    test('a Mesa só pede que voltem depois da sétima', () {
      final pede = RegExp(r'\bvoltem\b', caseSensitive: false);
      for (final l in falas.values.expand((l) => l)) {
        expect(l, isNot(matches(pede)), reason: l);
      }
      for (final g in seis) {
        expect(g.carta.linhaDaMesa, isNot(matches(pede)), reason: g.name);
      }
      expect(Rotulo.gavetaCompleta, matches(pede));
    });

    test('cabem na folha, no cartão e na placa', () {
      for (final g in Gift.values) {
        final c = g.carta;
        expect(palavras(c.corpo.replaceAll('\n', ' ')), lessThanOrEqualTo(45), reason: g.name);
        expect(c.corpo.length, lessThanOrEqualTo(240), reason: g.name);
        expect(c.regra.length, lessThanOrEqualTo(Limite.presenteRegra), reason: c.regra);
        expect(c.presente.length, lessThanOrEqualTo(Limite.modoNome), reason: c.presente);
        expect(c.sabor.length, lessThanOrEqualTo(Limite.itemSabor), reason: c.sabor);
        expect(c.linhaDaMesa.length, lessThanOrEqualTo(Limite.fala), reason: c.linhaDaMesa);
        for (final s in [c.chegou, ?c.agora]) {
          expect(s.length, lessThanOrEqualTo(26), reason: s);
          expect(s, isNot(endsWith('.')), reason: s);
        }
        expect(cabeNaPlaca(c.chegou), isTrue, reason: c.chegou);
        expect(c.ano.isEmpty, g == Gift.owners);
      }
      expect([for (final g in seis) int.parse(g.carta.ano)], orderedEquals([1911, 1929, 1947, 1962, 1978, 1991]));
      expect([dataDaCarta(DateTime(2026, 12, 24)), dataDaCarta(DateTime(2027, 3))], ['24 de dezembro', '1º de março']);
    });

    test('o presente tem o mesmo nome em toda parte', () {
      expect(Gift.vest.carta.presente, Item.vest.texto.nome);
      expect(Gift.watch.carta.presente, Item.watch.texto.nome);
      expect(Gift.house.carta.presente, GameMode.house.texto.nome);
      expect(Gift.lawful.carta.presente, Rotulo.comLeis);
      for (final l in [Law.troco, Law.silencio]) {
        expect(Gift.laws.carta.regra, contains(l.texto.nome));
      }
      expect(Rotulo.osItens(Item.values.length), 'Os onze itens');
      expect(Rotulo.osItens(9), Rotulo.osNoveItens);
    });
  });

  group('o que veio com as cartas', () {
    test('colete: segura, desmonta à toa, e não deixa troco para cobrar', () {
      final m = table(GameMode.classic, const [C, V, C, V, V]);
      m
        ..maxLives = 4
        ..lives.setAll(0, [4, 4])
        ..vests.setAll(0, [true, true]);
      final v = VozDaMesa(longos, rng: Random(1));
      expect(v.tiro(m, m.shoot(1))!.fala, Fala.coleteSegurou);
      expect(v.tiro(m, m.shoot(0))!.fala, Fala.coleteAToa);
      expect(v.tiro(m, m.shoot(1))!.fala, Fala.cheioNoRival, reason: 'ninguém tinha apagado vela de ninguém');
    });

    test('chumbo trocado: quem fala é a devolução', () {
      Fala? de(List<Shell> carga, {List<int> velas = const [4, 4], bool colete = false}) {
        final m = table(GameMode.chaos, carga, law: Law.troco, gifts: all);
        m
          ..maxLives = 4
          ..lives.setAll(0, velas);
        m.vests[0] = colete;
        final r = m.shoot(1);
        expect(r.back, isNotNull);
        return VozDaMesa(longos, rng: Random(1)).tiro(m, r)?.fala;
      }

      expect(de(const [C, C, V]), Fala.devolveuCheio);
      expect(de(const [C, V, V]), Fala.devolveuVazio);
      expect(de(const [C, C, V], colete: true), Fala.coleteSegurou);
      expect(de(const [C, C, V], velas: [2, 4]), Fala.ultimaVela);
      expect(de(const [C, C, V], velas: [1, 4]), isNull, reason: 'a rodada acabou na volta');
    });

    test('silêncio: a Mesa acredita em quem acusa, e pergunta besteira', () {
      final m = table(GameMode.chaos, const [C, V, V], law: Law.silencio, gifts: all), v = VozDaMesa(longos, rng: Random(1));
      expect(v.conversa().fala, Fala.puxaConversa);
      final d = v.acusou(m.accuse(1));
      expect((d.fala, m.turn), (Fala.falou, 1));
      for (final p in falas[Fala.puxaConversa]!) {
        expect(p, endsWith('?'), reason: p);
        expect(p.length, lessThanOrEqualTo(40), reason: p);
      }
      expect(falas[Fala.puxaConversa], hasLength(20));
    });

    test('relógio: perto, longe, igual, e quem não soltou', () {
      (Fala, String) de(int? a, int? b, {bool sorte = false}) {
        final m = table(GameMode.classic, const [C, V], mine: const [Item.watch], gifts: all), v = VozDaMesa(longos, rng: Random(1));
        expect(v.item(m, m.use(0, 0), sorte: sorte)?.fala, sorte ? isNull : Fala.relogioAbre);
        final d = v.relogio(m, m.settleWatch(a, b), sorte: sorte);
        return (d.fala, d.texto);
      }

      expect(de(6410, 6200).$1, Fala.relogioPerto);
      expect(de(6410, 9800).$1, Fala.relogioLonge);
      expect(de(6410, 7590).$1, Fala.relogioEmpate);
      expect(de(null, 7000).$1, Fala.relogioSegurou);
      expect(de(null, null).$2, anyOf('Ninguém soltou. Moram aqui?', 'Dois dedos. Nenhum relógio.', 'O tempo passou por vocês.'));
      expect(de(6000, 7000, sorte: true).$1, Fala.relogioSorte);
      expect(falas[Fala.relogioConta], hasLength(12));
    });

    test('relógio: se alguém não veio, ninguém "esqueceu de soltar"', () {
      Set<String> de(int? a, int? b, {required int? perde}) => {
        for (var i = 0; i < 30; i++)
          () {
            final m = table(GameMode.classic, const [C, V], mine: const [Item.watch], gifts: all)..use(0, 0);
            final r = m.settleWatch(a, b), d = VozDaMesa(longos, rng: Random(i)).relogio(m, r, sozinho: true);
            expect((d.fala, d.para, r.loser), (Fala.relogioFaltou, null, perde));
            return d.texto;
          }(),
      };

      expect(de(0, null, perde: 1), {'${longos[1]} marcou e não veio.', 'Perdeu a hora, perdeu a vez.', 'O relógio esperou. A vez, não.'});
      expect(de(null, 0, perde: 0), contains('${longos[0]} marcou e não veio.'));
      expect(de(null, null, perde: null), {'Contei sozinha. Errei sozinha.', 'Sete segundos de folga.', 'Dei corda à toa.'});
    });

    test('fiado: 24 apostas da vida real, e nunca dinheiro, bebida, castigo ou intimidade', () {
      expect(apostas, hasLength(24));
      expect(apostas.toSet(), hasLength(24));
      for (final a in apostas) {
        expect(a.length, lessThanOrEqualTo(Limite.aposta), reason: a);
        expect(a, matches(RegExp(r'^[a-zà-ú]+r [a-zà-ú ]+$')), reason: 'completa "Quem perder deve": $a');
        expect(a, isNot(matches(RegExp(r'\bpagar|dinheiro|comprar|dose|cerveja|cachaça|brinde|apanhar|tapa|beij|massag|dormir'))), reason: a);
        expect(Rotulo.deve(a, 2).length, lessThanOrEqualTo(Limite.aviso), reason: a);
      }
      expect([Rotulo.deve('lavar a louça'), Rotulo.deve('lavar a louça', 2)], ['Deve: lavar a louça', 'Deve 2 vezes: lavar a louça']);
    });

    test('a abertura fala da carta antes de tudo, e depois da gerência', () {
      Set<String> em({bool carta = false, String? devedor, (String, String)? donos}) => {
        for (var i = 0; i < 40; i++)
          abertura(carta: carta, devedor: devedor, donos: donos, agora: DateTime(2026, 1, 1, 22), narrador: Narrador(Random(i)), rng: Random(i)).texto,
      };
      final espera = {for (final l in falas[Fala.cartaEspera]!) if (l.startsWith('caso=abertura|')) l.split('|').last};
      expect(em(carta: true, devedor: 'Tião', donos: ('Tião', 'Bia')), espera);
      final deles = em(donos: ('Tião', 'Bia'));
      expect(deles, contains('A casa é de Tião e Bia. A louça também.'));
      expect(deles.intersection(falas[Fala.abertura]!.toSet()), isNotEmpty, reason: 'metade das vezes é a noite de sempre');
      expect(em(donos: ('Tião', 'Bia'), devedor: 'Tião').where((s) => s.contains('A casa é de')), isEmpty);
    });
  });

  group('rótulos', () {
    test('como jogar cabe em seis cartões, mais um da casa', () {
      expect(comoJogar, hasLength(6));
      for (final c in [...comoJogar, comoJogarNaCasa]) {
        expect(c.titulo.length, lessThanOrEqualTo(Limite.cartaoTitulo), reason: c.titulo);
        expect(c.corpo.length, lessThanOrEqualTo(Limite.cartaoCorpo), reason: c.corpo);
      }
    });

    test('o que o pavio faz se diz com as mesmas palavras em toda parte', () {
      final pagina = comoJogar.where((c) => c.corpo.contains('Pavio aceso')).single;
      for (final s in [pagina.corpo, Dica.pavio.texto, GameMode.quick.texto.gancho, GameMode.quick.texto.primeiraVez[1]]) {
        expect(s, contains('a arma vira para você'));
      }
      expect(Dica.pavioEspera.texto, contains('só desta vez'), reason: 'da próxima, ele não espera');
      expect(Rotulo.cobraram, contains('$claimFuseSeconds segundos'));
      expect(Rotulo.cobraram.length, lessThanOrEqualTo(28));
    });

    test('dicas de até oito palavras, com nome e sem nome', () {
      for (final d in Dica.values) {
        expect(d.para(null), d.texto);
        for (final s in {d.texto, d.para(longos[0]), d.para(longos[1])}) {
          expect(palavras(s), lessThanOrEqualTo(8), reason: s);
          expect(s.length, lessThanOrEqualTo(Limite.dica), reason: s);
          expect(s, isNot(contains('{')), reason: s);
          expect(cabeNaPlaca(s), isTrue, reason: s);
        }
      }
      expect([for (final d in Dica.values) if (d.para('Cinza') != d.texto) d.para('Cinza')], ['Em Cinza, vazio passa a vez.', 'Cinza viu o que vem no cano.']);
    });

    test('quem espera tem o que fazer, e nada disso custa a vez', () {
      expect(Rotulo.esperas, hasLength(inInclusiveRange(4, 6)));
      expect(Rotulo.esperas.first, Rotulo.fazEsperar);
      for (final e in Rotulo.esperas) {
        expect(e, isNot(matches(RegExp(r'\bfal[aeo]|\bdig|pergunt|cont[ae]\b|\biten|\bvoz', caseSensitive: false))), reason: 'na lei Silêncio, ou em Duvido, seria mentira: $e');
      }
    });

    test('a placa do nome: duas linhas de vinte letras, até oito palavras, sem ponto solto', () {
      final placa = [
        Rotulo.fazMarca, Rotulo.fazEsperarMarca, Rotulo.fazSoltar, Rotulo.fazSoltarPrimeira, Rotulo.fazSoltarJa, Rotulo.fazAtirar, Rotulo.fazSoAtirar, //
        Rotulo.fazAtirarToque, Rotulo.fazSoAtirarToque, Rotulo.fazGirar, Rotulo.fazSoGirar, Rotulo.fazGirarToque, Rotulo.fazSoGirarToque, Rotulo.fazConfirmar, Rotulo.fazGuardar, Rotulo.fazEsperar,
        Rotulo.fazVer, Rotulo.fazTrocar, Rotulo.fazDizer, Rotulo.fazSegurar, Rotulo.fazPausar, Rotulo.fazCobrar, Rotulo.fazCobrarToque, Rotulo.fazVigiar, Rotulo.fazPerguntar, Rotulo.fazDecidir, Rotulo.fazResponder, Rotulo.fazEspiar,
        Rotulo.fazAguardar, Rotulo.fazLance, Rotulo.fazPuxar, Rotulo.fazContar, Rotulo.fazLevar, Rotulo.fazPerder,
        Rotulo.pausaDepoisDoTiro, Rotulo.pausaDepoisDaDisputa, Rotulo.toqueCortado, Rotulo.toqueCortadoSorte,
        Rotulo.cartaDoisPolegares, Rotulo.cartaFaltaVoce, Rotulo.cartaFaltaRival, Rotulo.cartaVirar, Rotulo.cartaGuardar, Rotulo.cartaLida, Rotulo.cartaAssinar,
        Rotulo.fazAcusar, Rotulo.fazEntrar, Rotulo.fazEntrarToque, Rotulo.segureEcubraToque, Rotulo.fazAssumir, Rotulo.falta(longos[0]), Rotulo.dedoEscapou, ...Rotulo.esperas.skip(1),
        Rotulo.cobraram, Rotulo.vocePerdeAProxima, Rotulo.rivalPerdeAProxima, Rotulo.ninguemPerdeAVez,
      ];
      expect(placa.toSet(), hasLength(placa.length), reason: 'cada passo muda o texto');
      for (final o in placa) {
        expect(palavras(o), lessThanOrEqualTo(8), reason: o);
        expect(o.endsWith('.'), o.contains('. ') && o.endsWith('.'), reason: 'ponto só entre duas frases: $o');
      }
      for (final o in placa) {
        expect(cabeNaPlaca(o), isTrue, reason: o);
      }
    });

    test('ordens das disputas: até oito palavras por frase, e as enormes em metades de até nove letras', () {
      final ordens = [
        Rotulo.valendo, Rotulo.parEhSeu, Rotulo.imparEhSeu, Rotulo.mostreDedos, Rotulo.pronto, Rotulo.dedosDemais, //
        Rotulo.par, Rotulo.impar, Rotulo.ninguem, Rotulo.voceLeva, Rotulo.levaDeVoce, Rotulo.ninguemLeva, Rotulo.levar,
        Rotulo.fazLevar, Rotulo.fazPerder, Rotulo.ja, Rotulo.ritmo, Rotulo.armaGira, Rotulo.dedoAteOSino,
        Rotulo.espereFechar(longos[0]), Rotulo.segureEcubra, Rotulo.tirouDedo(longos[0]), Rotulo.naMaoDetalhe, Rotulo.naSorteDetalhe,
        Rotulo.solteNosSete, Rotulo.vocePerdeAProxima, Rotulo.rivalPerdeAProxima, Rotulo.ninguemPerdeAVez, Rotulo.falouDetalhe, Rotulo.falouToque,
        Rotulo.quemEntra, Rotulo.naCasaDetalhe, Rotulo.voltaNaCasa, Rotulo.cartaNaMesa, Rotulo.gavetaVazia, Rotulo.abreNaProxima, Rotulo.gavetaCompleta,
        Rotulo.fiadoEscrever, Rotulo.fiadoEscreverDetalhe, Rotulo.nadaEmAberto, Rotulo.pagouDetalhe, Rotulo.pagouToque, Rotulo.sintoniaDetalhe,
        Rotulo.comLeisDetalhe, Rotulo.abrirGavetaDetalhe, Rotulo.gavetaAberta, Rotulo.fiadoHoje, Rotulo.casaDaOutros,
        Rotulo.coleteLeva, Rotulo.falamosDetalhe, Rotulo.falamosToque, Rotulo.casaAnotou, Rotulo.casaAcendeu, Rotulo.vencerAbrePorao, Rotulo.chamaDoFundo,
      ];
      for (final o in ordens) {
        for (final frase in o.split('. ')) {
          expect(palavras(frase), lessThanOrEqualTo(8), reason: o);
        }
        expect(o.length, lessThanOrEqualTo(Limite.aviso), reason: o);
      }
      const enormes = [
        Rotulo.segureCorda, Rotulo.bataDedo, Rotulo.cordaPartiu, Rotulo.naoSegurou, Rotulo.naoMostrou, //
        Rotulo.fecheOsOlhos, Rotulo.olhosFechados, Rotulo.podeOlhar, Rotulo.olheParaOLado, Rotulo.segureConte, Rotulo.segurouDemais, Rotulo.soltaramCedo,
      ];
      for (final (a, b) in enormes) {
        for (final metade in [a, b]) {
          expect(metade, metade.toUpperCase());
          expect(metade.length, lessThanOrEqualTo(9), reason: metade);
        }
      }
      for (final o in const [Rotulo.solteNosSete, Rotulo.casaDaOutros]) {
        expect(o.length, lessThanOrEqualTo(Limite.lousa), reason: o);
      }
    });

    test('a regra que faz a casa se diz com as mesmas palavras em toda parte', () {
      const silencio = 'Aqui ninguém fala nem faz sinal.';
      final casa = GameMode.house.texto;
      expect([Dica.casaSilencio.texto, casa.primeiraVez.last], everyElement(silencio));
      expect([casa.descricao, Gift.house.carta.regra], everyElement(endsWith('. $silencio')));
      expect(comoJogarNaCasa.corpo, isNot(contains('sinal')), reason: 'no cartão, o silêncio tem uma faixa só dele');
    });

    test('na primeira pergunta da casa, uma coisa de cada vez', () {
      expect(comoJogarNaCasa.corpo, allOf(contains('Cada lado vê o cartucho do outro'), contains('terceira batida'), contains('um só')));
      expect([Dica.casa.texto, Rotulo.fazEntrar], everyElement(contains('terceira batida')));
      expect(Rotulo.fazEntrar, contains('entre ou solte'), reason: 'como');
      // As placas estão mandando os dois segurarem: nenhuma dica pode dizer que segurar é entrar.
      for (final d in [Dica.casaSilencio, Dica.casaOlho, Dica.casa, Dica.casaLeva, Dica.casaEspelho]) {
        expect(d.texto, isNot(matches(RegExp(r'segur|solt', caseSensitive: false))), reason: d.name);
      }
      // O preço da resposta. "O seu", lido por duas pessoas, seria o de quem lê.
      expect(Dica.casaLeva.texto, allOf(startsWith('Quem continua'), contains('próprio cartucho')));
      expect(Dica.casa.texto, contains('continua'), reason: 'e a de antes já disse quem é');
      expect(comoJogarNaCasa.corpo, allOf(contains('leva o próprio'), isNot(contains('o seu'))));
    });

    test('com "Tocar em vez de segurar", nada na casa manda segurar', () {
      final segurar = RegExp(r'segur|solt', caseSensitive: false);
      for (final (dedo, toque) in const [
        (Rotulo.segureEcubra, Rotulo.segureEcubraToque), (Rotulo.espiar, Rotulo.espiarToque), //
        (Rotulo.fazEntrar, Rotulo.fazEntrarToque), (Rotulo.falamosDetalhe, Rotulo.falamosToque),
      ]) {
        expect(dedo, matches(segurar));
        expect(toque, allOf(isNot(matches(segurar)), contains(RegExp('toque', caseSensitive: false))));
      }
      // O resto se lê dos dois jeitos.
      final casa = GameMode.house.texto;
      for (final s in [
        casa.gancho, casa.descricao, ...casa.primeiraVez, Gift.house.carta.regra, comoJogarNaCasa.corpo, Rotulo.fazAssumir, Rotulo.casaAnotou, Rotulo.casaAcendeu, //
        for (final d in Dica.values) if (d.name.startsWith('casa')) d.texto,
        for (final c in Cellar.values) ...[c.texto.regra, c.texto.sabor],
        for (final f in [Fala.ninguemSegura, Fala.casaFalou, Fala.casaCobra, Fala.casaDesconfia, Fala.degrau, Fala.degrauAbriu]) ...ditosDe(f),
      ]) {
        expect(s, isNot(matches(segurar)), reason: s);
      }
    });

    test('na conta da casa e na luz da mesa, o que cabe na coluna', () {
      for (final (teto, textos) in [
        (15, const [Rotulo.estatFalaram, Rotulo.velasPerdidas, Rotulo.perdidaEmSi, Rotulo.perdidaNoErro, Rotulo.perdidaNoAcerto]),
        (22, const [Rotulo.abriuDegrau, Rotulo.chegaramAoFundo]),
        (24, [for (final c in Cellar.values) Rotulo.venceramNo(c), for (var n = 1; n < 8; n++) Rotulo.somaComAsDeCima(n)]),
        (42, [for (final c in Cellar.values.take(7)) Rotulo.degrauFechado(c)]),
        (34, const [Rotulo.vencerAbrePorao, Rotulo.chamaDoFundo]),
        (32, [for (var n = 0; n < 4; n++) Rotulo.luzDaMesaDetalhe(n)]),
        (16, const [Rotulo.luzDaMesa]),
      ]) {
        expect(textos.toSet(), hasLength(textos.length));
        for (final s in textos) {
          expect(s.length, lessThanOrEqualTo(teto), reason: s);
        }
      }
      expect([Rotulo.somaComAsDeCima(1), Rotulo.somaComAsDeCima(7)], ['E mais a de cima', 'E mais as 7 de cima']);
      expect(Rotulo.degrauFechado(Cellar.mirror), 'Fechado. Primeiro, ganhem no degrau 4.');
      expect(cabeNaPlaca(Rotulo.osDoisOuNinguem), isTrue);
    });

    test('nos anéis de polegar, uma palavra ou duas', () {
      const aneis = [
        Rotulo.segure, Rotulo.solte, Rotulo.quebrem, Rotulo.virem, Rotulo.guardem, Rotulo.assinem, Rotulo.queimou, Rotulo.umDedoSo, Rotulo.maoNaMarca, //
        Rotulo.pagou, Rotulo.falou, Rotulo.entrou, Rotulo.ficou, Rotulo.naCasa, Rotulo.naMosca, Rotulo.volte, Rotulo.falamos, Rotulo.descer,
      ];
      for (final a in aneis) {
        expect(a, a.toUpperCase());
        expect(a.length, lessThanOrEqualTo(Limite.anel), reason: a);
      }
    });

    test('apelidos em pares, curtos e únicos', () {
      final nomes = [for (final (a, b) in duplas) ...[a, b]];
      expect(nomes.toSet(), hasLength(nomes.length));
      expect(nomes.every((n) => n.length <= Limite.nome), isTrue);
    });

    test('o dia por extenso, e o que a folhinha imprime em vermelho', () {
      expect([_dia.semana, _dia.semanaCurta, _dia.mes, _dia.mesCurto, _dia.data], ['segunda-feira', 'seg', 'dezembro', 'dez', '28 de dezembro']);
      expect([const Day(2027, 5, 1).data, const Day(2027, 5, 1).semana, const Day(2027, 5, 1).semanaCurta], ['1º de maio', 'sábado', 'sáb']);
      final feriados = {for (var d = const Day(2027, 1, 1); d.year < 2028; d += 1) '${d.day}/${d.month}': ?d.feriado};
      expect(feriados, {
        '1/1': 'Confraternização Universal', '9/2': 'Carnaval', '26/3': 'Sexta-feira Santa', '28/3': 'Páscoa', '21/4': 'Tiradentes', '1/5': 'Dia do Trabalho', //
        '7/9': 'Independência', '12/10': 'Nossa Senhora Aparecida', '2/11': 'Finados', '15/11': 'Proclamação da República', '20/11': 'Consciência Negra', '25/12': 'Natal',
      });
      for (final (ano, mes, dia) in const [(2026, 4, 5), (2028, 4, 16), (2029, 4, 1), (2031, 4, 13), (2038, 4, 25)]) {
        expect(Day(ano, mes, dia).feriado, 'Páscoa');
      }
    });

    test('a folha do dia na escada, na conta e na Caderneta', () {
      const porta = DayMark(_dia), quinto = DayMark(_dia, steps: 4), sol = DayMark(_dia, steps: 8);
      expect([for (final m in [porta, quinto, sol]) Rotulo.folhaArrancada(m)], ['Hoje, vocês pararam no degrau 1.', 'Hoje, vocês pararam no degrau 5.', 'Hoje, vocês viram o sol nascer.']);
      expect(Rotulo.folhaFalada(_dia), 'Descida do dia, segunda-feira, 28 de dezembro. Da porta ao fundo, com as mesmas velas. Uma por dia. A mesma para todo mundo.');
      expect(Rotulo.folhaFalada(_dia, quinto), 'Descida do dia, segunda-feira, 28 de dezembro. Hoje, vocês pararam no degrau 5. Amanhã tem outra.');
      expect([for (final m in [quinto, sol]) Rotulo.diaDaFolhinha(m)], ['28 de dezembro, degrau 5', '28 de dezembro, amanheceu']);
      expect([for (final n in [1, 7]) Rotulo.diasSeguidos(n)], ['1 dia', '7 dias seguidos']);
      expect([for (final n in [1, 12]) ...[Rotulo.folhas(n), Rotulo.viramOSol(n)]], ['1 folha', 'Viram o sol uma vez', '12 folhas', 'Viram o sol 12 vezes']);
      expect(Rotulo.amanha.length, lessThanOrEqualTo(7), reason: 'enorme, no pé da folha');
      for (final s in [
        Rotulo.descidaDoDia, Rotulo.folhaRegra, Rotulo.folhaSabor, Rotulo.amanhaTemOutra, Rotulo.folhaNaTela, Rotulo.contarParaAlguem, Rotulo.contarCopiado, Rotulo.porContaDaCasa, //
        for (var n = 0; n <= 8; n++) Rotulo.folhaArrancada(DayMark(_dia, steps: n)),
      ]) {
        expect(s.length, lessThanOrEqualTo(Limite.aviso), reason: s);
      }
    });

    test('contas no singular e no plural', () {
      expect(Rotulo.carga(1, 3), '1 cheio, 3 vazios');
      expect([Rotulo.cartuchos(1), Rotulo.cartuchos(5)], ['1 CARTUCHO', '5 CARTUCHOS']);
      expect([Rotulo.faltam(1), Rotulo.faltam(3)], ['FALTA 1', 'FALTAM 3']);
      expect([Rotulo.velas(1), Rotulo.seguidas(3)], ['1 vela', '3 seguidas']);
      expect([Rotulo.espiada(Shell.live, 1), Rotulo.espiada(Shell.blank, 4)], ['No cano: CHEIO', '4º cartucho: VAZIO']);
      expect([Rotulo.faltamPartidas(1), Rotulo.faltamPartidas(4)], ['Falta 1 partida', 'Faltam 4 partidas']);
      expect([Rotulo.chamas(1), Rotulo.chamas(6)], ['1 chama', '6 chamas']);
      expect([Rotulo.naMoeda(0), Rotulo.naMoeda(1), Rotulo.naMoeda(3)], ['Na moeda, nenhuma', 'Na moeda, seria 1', 'Na moeda, seriam 3']);
      expect([Rotulo.segundos(6410), Rotulo.errouPor(6410), Rotulo.errouPor(8020), Rotulo.errouPor(watchGoal)], ['6,41', 'Errou por 0,59', 'Errou por 1,02', 'NA MOSCA']);
    });
  });
}
