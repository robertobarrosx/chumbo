import 'dart:math';

import '../game/rules.dart';
import 'falas.dart';
import 'itens.dart';

/// Uma linha pronta para a tela.
class Dito {
  const Dito(this.fala, this.texto, this.para);
  final Fala fala;
  final String texto;

  /// Quem a Mesa encara: pessoa 0, 1, ou null para as duas.
  final int? para;

  /// Segundos na tela para ler sem correr. Tirar antes corta a frase no meio:
  /// só para queimar, quarenta letras já levam quase dois.
  double get tempo => .5 + texto.length / 18;
}

/// A frase da tela de título. [devedor] é quem perdeu a última partida da dupla
/// e foi embora sem revanche.
String abertura({String? devedor, DateTime? agora, Narrador? narrador}) {
  final tarde = (agora ?? DateTime.now()).hour < 5;
  return (narrador ?? Narrador.daNoite).falar(
    devedor != null ? Fala.revanchePendente : (tarde ? Fala.aberturaMadrugada : Fala.abertura),
    vars: {'perdedor': ?devedor},
  );
}

/// A Mesa acompanhando uma partida: recebe o que aconteceu nas regras e devolve
/// o que dizer, e para quem. Null é silêncio, que também é fala.
///
/// Crie uma por partida e avise de todos os tiros, itens, disputas e trocas,
/// mesmo quando a linha não for para a tela: é assim que ela percebe troco,
/// sequência, virada e última vela.
class VozDaMesa {
  /// Sem [narrador] nem [rng], usa [Narrador.daNoite].
  VozDaMesa(this.nomes, {Narrador? narrador, Random? rng})
    : narrador = narrador ?? (rng == null ? Narrador.daNoite : Narrador(rng)),
      _rng = rng ?? Random() {
    this.narrador.baixo = false;
  }

  /// Nome de cada pessoa, na ordem das regras.
  final List<String> nomes;
  final Narrador narrador;
  final Random _rng;

  var _seguidos = 0;
  int? _credor;
  var _servida = false, _virou = false;
  final _avisou = [false, false], _escapou = [false, false];
  final _desvantagem = [0, 0];

  // --------------------------------------------------------------- começo

  /// Antes de tudo. Com a partida em mãos, a Mesa sabe se é a primeira do
  /// aparelho e, metade das vezes, comenta o modo.
  Dito inicio([Match? m]) => switch (m) {
    Match(lesson: true) => dizer(Fala.primeiraVez),
    final m? when _rng.nextBool() => dizer(Fala.inicioModo, vars: {'modo': m.mode.name}),
    _ => dizer(Fala.inicioPartida),
  };

  /// O saque decidiu quem começa. [reacao] em milésimos, por pessoa.
  ///
  /// Null quando não foi reflexo: alguém queimou, ou empataram e a arma
  /// escolheu. Aí [Fala.largadaQueimada] ou [Fala.saqueSorte] já disse tudo.
  Dito? saque(int vencedor, [List<int?>? reacao]) {
    final a = reacao?[vencedor], b = reacao?[Match.other(vencedor)];
    if (reacao != null && a == null) return null;
    final folga = a == null || b == null ? null : b - a;
    if (folga != null && folga <= 10) return null;
    return folga != null && folga < 25
        ? dizer(Fala.saquePorUmFio, vez: vencedor, vars: {'n': '$folga'})
        : dizer(Fala.saqueGanho, vez: vencedor, vars: {if (a != null && a >= 1000) 'caso': 'lento'});
  }

  /// Logo depois de `startRound`.
  Dito rodada(Match m) {
    _seguidos = 0;
    _credor = null;
    _virou = false;
    _avisou.fillRange(0, 2, false);
    _escapou.fillRange(0, 2, false);
    _desvantagem.fillRange(0, 2, 0);
    narrador.baixo = false;
    final falta = m.mode.winsNeeded - 1;
    return dizer(switch (m.round) {
      _ when m.mode.winsNeeded == 1 => Fala.rodadaUnica,
      _ when m.wins[0] == falta && m.wins[1] == falta => Fala.rodadaDecisiva,
      0 => Fala.rodada1,
      1 => Fala.rodada2,
      _ => Fala.rodada3,
    });
  }

  // ------------------------------------------------- Duelo, Pavio Curto, Lei

  /// Logo depois de `load`, com os cartuchos à mostra. Null no Apagão.
  Dito? carga(LoadInfo c) => switch (falaDaCarga(c)) {
    null => null,
    final f => dizer(f, vars: {'cheios': '${c.live}', 'vazios': '${c.blank}'}),
  };

  /// A carta da lei virou: a linha queima junto com ela. Chame depois de `load`.
  Dito lei(Law l) {
    if (l == Law.vira) {
      // As velas mudaram de mãos. O que a Mesa lembra delas vai junto.
      for (final par in [_avisou, _escapou]) {
        par.setAll(0, [par[1], par[0]]);
      }
      _desvantagem.setAll(0, [_desvantagem[1], _desvantagem[0]]);
    }
    return dizer(Fala.lei, vars: {'lei': l.name});
  }

  /// Itens chegando às bandejas. Fala na primeira vez da partida e quando a casa
  /// manda um alicate a quem perdeu a rodada anterior.
  Dito? itens(LoadInfo c) {
    final primeira = !_servida && c.dealt.any((d) => d.isNotEmpty);
    if (primeira) _servida = true;
    if (c.consoled case final p?) return dizer(Fala.consolo, vars: {'perdedor': nomes[p]});
    return primeira ? dizer(Fala.itensNaMesa) : null;
  }

  /// A arma parou em quem joga agora. Fala sempre que sobrou um cartucho, e só
  /// de vez em quando no resto.
  Dito? vez(Match m) {
    if (m.chamber.length == 1 && m.law != Law.apagao) return dizer(Fala.ultimoCartucho);
    return _rng.nextInt(3) == 0 ? dizer(Fala.passaVez, vez: m.turn) : null;
  }

  /// Logo depois de `shoot` ou `timeout`. Null quando a rodada acabou.
  Dito? tiro(Match m, ShotResult r) {
    final cheio = r.shell == Shell.live, emSi = r.target == r.shooter;
    _seguidos = emSi && !cheio && !r.forced ? _seguidos + 1 : 0;
    final troco = cheio && !emSi && _credor == r.shooter;
    if (cheio) _credor = emSi ? null : r.target;
    final marco = _marco(m, cheio ? r.target : null);
    if (m.roundOver) return null;
    final porPouco = _porPouco(m, r);
    final garrafa = m.law == Law.garrafa, casaSerrou = m.late || m.law == Law.dobro;
    return dizer(
      switch (cheio) {
        _ when r.forced => cheio ? Fala.estouroCheio : Fala.estouroVazio,
        _ when marco != null => marco,
        true when garrafa => Fala.garrafaCheio,
        true when r.damage > 1 => Fala.serradoAcertou,
        true when emSi => Fala.cheioEmSi,
        true => troco ? Fala.troco : Fala.cheioNoRival,
        false when porPouco => Fala.escapou,
        false when garrafa => Fala.garrafaVazio,
        false when r.wasSawed && !casaSerrou => Fala.serradoFalhou,
        false when !emSi => Fala.vazioNoRival,
        false => _seguidos > 1 ? Fala.vazioEmSiSeguido : Fala.vazioEmSi,
      },
      vez: r.shooter,
      alvo: r.target,
      vars: {'n': '$_seguidos'},
    );
  }

  /// Logo depois de `use`. No Palitinho, na Corda e na Venda é a abertura da cena,
  /// e pode dar lugar a uma dica. Com [sorte] as duas primeiras duram um piscar de
  /// olhos: null, e quem fala é o resultado.
  Dito? item(Match m, ItemResult r, {bool sorte = false}) {
    final fala = switch (r.item) {
      Item.magnifier => Fala.lupa,
      Item.drink => Fala.bebida,
      Item.pliers => r.shell == Shell.live ? Fala.alicateCheio : Fala.alicateVazio,
      Item.saw => Fala.serra,
      Item.cuffs => Fala.algema,
      Item.coin => Fala.moeda,
      Item.sticks => sorte ? null : Fala.palitinhoAbre,
      Item.rope => sorte ? null : Fala.cordaAbre,
      Item.blindfold => Fala.vendaCai,
    };
    return fala == null ? null : dizer(_marco(m) ?? fala, vez: m.turn, alvo: m.turn);
  }

  // ----------------------------------------------- itens de duas pessoas

  /// Logo depois de `settleSticks` e antes de `take`. Null quando só há um item a
  /// ganhar: ele vem direto, e quem fala é [levou].
  Dito? palitinho(Match m, SticksResult r) {
    final eu = m.turn, o = Match.other(eu);
    if (r.fingers[0] + r.fingers[1] == 0) {
      return dizer(Fala.palitinhoFaltou, vez: eu, vars: const {'caso': 'ninguem'});
    }
    for (final p in [eu, o]) {
      if (r.fingers[p] == 0) return dizer(Fala.palitinhoFaltou, vez: eu, alvo: p);
    }
    if (r.winner != eu) return dizer(Fala.palitinhoImpar, vez: eu);
    return m.items[o].nonNulls.length > 1 ? dizer(Fala.palitinhoPar, vez: eu) : null;
  }

  /// Logo depois de `take`.
  Dito? levou(Match m, Taken t) =>
      dizer(Fala.palitinhoLevou, vez: m.turn, vars: {'item': t.item.texto.nome.toLowerCase()});

  /// Só depois do disparo, com o que `settleRope` devolveu: entre a arma travar
  /// e o tiro, a Mesa também prende o ar.
  ///
  /// Sem tiro, [arrebentou] separa o empate da corda que caiu sem ninguém. Com
  /// tiro, [sozinho] diz que só um lado segurou, e [sorte], que a arma girou sem
  /// ninguém puxar: a Mesa não elogia um esforço que não houve. Null quando a
  /// rodada acabou.
  Dito? corda(Match m, ShotResult? r, {bool arrebentou = false, bool sozinho = false, bool sorte = false}) {
    if (r == null) return dizer(arrebentou ? Fala.cordaArrebentou : Fala.cordaNinguem, vez: m.turn);
    final cheio = r.shell == Shell.live, alvo = r.target;
    _seguidos = 0;
    if (cheio) _credor = alvo;
    final marco = _marco(m, cheio ? alvo : null);
    if (m.roundOver) return null;
    final porPouco = _porPouco(m, r);
    return dizer(
      switch (cheio) {
        _ when marco != null => marco,
        true when r.damage > 1 => Fala.serradoAcertou,
        false when porPouco => Fala.escapou,
        _ when sozinho => Fala.cordaSoUm,
        true when sorte => Fala.garrafaCheio,
        true => alvo == m.turn ? Fala.cordaEmSi : Fala.cordaEmRival,
        false => sorte ? Fala.garrafaVazio : Fala.cordaVazio,
      },
      vez: m.turn,
      alvo: alvo,
      vars: {if (sozinho && _rng.nextInt(3) > 0) 'caso': cheio ? 'cheio' : 'vazio'},
    );
  }

  /// O sino tocou e o pano da Venda saiu. A entrada do pano é de [item], e [r] é o
  /// que ele recebeu.
  Dito? venda(Match m, ItemResult r) =>
      dizer(Fala.vendaSai, vez: m.turn, vars: {if (r.seen.length > 1) 'n': '${r.seen.length}'});

  // --------------------------------------------------------- Olho no Olho

  /// Logo depois de `bluffBegin`. Na primeira troca com uma vela de cada lado,
  /// é disso que a Mesa fala.
  Dito carregar(Match m) => dizer(_ultimas(m) ? Fala.ultimaVelaDosDois : Fala.carregar, vez: m.turn);

  /// No meio da espera, com a pergunta já fora da tela: a Mesa cochicha com quem
  /// deu a palavra e precisa sustentar. Não entrega se era verdade.
  Dito palavra(Match m) => dizer(
    Fala.sustente,
    vez: m.loader,
    vars: {if (_rng.nextBool()) 'palavra': m.said == Shell.live ? 'cheio' : 'vazio'},
  );

  /// Logo depois de `bluffAnswer` ou `bluffMute`.
  Dito? troca(Match m, BluffResult r) {
    _marco(m, r.loser);
    return dizer(
      falaDaTroca(r),
      vez: r.bySilence ? r.loader : Match.other(r.loader),
      alvo: r.loser,
    );
  }

  // -------------------------------------------------------------- Duvido

  /// Logo depois de `raise(n)`. [estourou]: o pavio acabou e a casa deu o lance.
  Dito? lance(Match m, int n, {bool estourou = false}) => estourou
      ? dizer(Fala.pavioFalou, vez: m.bidder, vars: const {'caso': 'lance'})
      : dizer(falaDoLance(n, m.chamber.length), vez: m.bidder, vars: {'n': '$n'});

  /// Logo depois de `doubt`: agora a vez é de quem prometeu. [estourou]: o pavio
  /// acabou e a casa duvidou no lugar de quem calou.
  Dito duvido(Match m, {bool estourou = false}) => estourou
      ? dizer(Fala.pavioFalou, vez: Match.other(m.turn), vars: const {'caso': 'duvido'})
      : dizer(Fala.duvido, vez: Match.other(m.turn), vars: {'n': '${m.bid}'});

  /// Logo depois de `pull` ou `payback`. Null no último clique de uma promessa
  /// cumprida: a fala que vem é [Fala.aguentou].
  Dito? gatilho(Match m, ShotResult r) {
    if (r.shell == Shell.blank) {
      return switch (m.pullsLeft) {
        0 => null,
        1 => dizer(Fala.quaseNoFim, vez: r.shooter),
        final falta => dizer(Fala.clique, vez: r.shooter, vars: {'n': '${m.bid - falta}'}),
      };
    }
    final ultima = _marco(m, r.target) == Fala.ultimaVela;
    if (m.roundOver) return null;
    return dizer(
      ultima ? Fala.ultimaVela : (r.target == r.shooter ? Fala.caiuNoLance : Fala.contaDaDuvida),
      vez: r.shooter,
      alvo: r.target,
    );
  }

  // ----------------------------------------------------------------- fim

  /// Logo depois de `finishRound`, que devolve [vencedor].
  Dito fimRodada(int vencedor) {
    final virou = _desvantagem[vencedor] > 1 && !_virou;
    narrador.baixo = false;
    return dizer(virou ? Fala.virada : Fala.fimRodada, vars: _final(vencedor));
  }

  /// Com a caderneta à mão: quantas partidas seguidas [vencedor] já levou,
  /// contando esta, ou se acabou de quebrar três derrotas.
  Dito fimPartida(int vencedor, {int seguidas = 1, bool jejum = false}) => dizer(
    jejum ? Fala.jejum : (seguidas >= 3 ? Fala.sequencia : Fala.fimPartida),
    vars: {..._final(vencedor), 'n': '$seguidas'},
  );
  Dito revanche(int vencedor) => dizer(Fala.revanche, vars: _final(vencedor));

  // --------------------------------------------------------------- comum

  /// Qualquer outra fala, com os nomes no lugar.
  Dito dizer(Fala f, {int? vez, int? alvo, Map<String, String> vars = const {}}) {
    final rival = vez == null ? null : Match.other(vez);
    return Dito(
      f,
      narrador.falar(f, vars: {
        if (vez != null) 'vez': nomes[vez],
        if (rival != null) 'rival': nomes[rival],
        if (alvo != null) 'alvo': nomes[alvo],
        ...vars,
      }),
      switch (f.olhar) {
        Olhar.ambos => null,
        Olhar.vez => vez,
        Olhar.rival => rival,
        Olhar.alvo => alvo ?? rival,
      },
    );
  }

  Map<String, String> _final(int vencedor) => {
    'vencedor': nomes[vencedor],
    'perdedor': nomes[Match.other(vencedor)],
  };

  /// Vazio contra quem só tem uma vela. Verdade uma vez por pessoa na rodada.
  bool _porPouco(Match m, ShotResult r) {
    final t = r.target;
    if (r.shell == Shell.live || m.lives[t] > 1 || m.maxLives == 1 || _escapou[t]) return false;
    return _escapou[t] = true;
  }

  var _avisouAsDuas = false;

  /// Verdade uma única vez: quando as duas pessoas chegam à última vela.
  bool _ultimas(Match m) {
    final sim = m.lives[0] == 1 && m.lives[1] == 1, nova = sim && !_avisouAsDuas;
    _avisouAsDuas = sim;
    return nova;
  }

  /// O que as velas contam depois que [ferido] perdeu alguma, ou ninguém:
  /// última vela ou virada. Também acerta a voz baixa.
  Fala? _marco(Match m, [int? ferido]) {
    narrador.baixo = !m.roundOver && m.lives.contains(1);
    if (m.roundOver) return null;
    Fala? marco;
    for (var p = 0; p < 2; p++) {
      final o = Match.other(p);
      _desvantagem[p] = max(_desvantagem[p], m.lives[o] - m.lives[p]);
      if (m.lives[p] > 1) _avisou[p] = false;
      if (m.lives[p] == 1 && !_avisou[p] && m.maxLives > 1) {
        _avisou[p] = true;
        if (p == ferido) marco = m.lives[o] == 1 ? Fala.ultimaVelaDosDois : Fala.ultimaVela;
      } else if (!_virou && _desvantagem[p] > 1 && m.lives[p] > m.lives[o]) {
        _virou = true;
        marco ??= Fala.virada;
      }
    }
    return marco;
  }
}
