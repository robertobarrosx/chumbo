import 'dart:math';

import '../game/letters.dart';
import '../game/rules.dart';
import 'apelidos.dart';
import 'cartas.dart';
import 'falas.dart';
import 'itens.dart';
import 'rotulos.dart';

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

/// A frase da tela de título, com a [Dito.fala] que diz do que ela trata: a que fala da folhinha
/// vai embaixo do nome dela, e a que fala do papel leva até ele.
///
/// [devedor] é quem perdeu a última partida da dupla e foi
/// embora sem revanche. Com o [lacre] na folhinha, é dela que se fala, ao lado da carta que
/// espera: são três visitas, se tanto. Com [carta], há uma em cima da mesa, e só se fala dela;
/// de [manha] (`Ledger.morning`), só do dia que entrou. Com a [folha] de hoje ainda na
/// parede, ou já [arrancada], metade das vezes a Mesa aponta para o que está lá; na [estreia],
/// a primeira vez que a dupla a vê assim, sempre. [donos] são os nomes gravados no latão:
/// metade das outras, fala com eles. Com [papel] (`Ledger.mentionsPaper`), conta que há folha
/// em branco na gaveta: só a carta, a manhã e a estreia vão na frente.
Dito abertura({
  String? devedor,
  bool carta = false,
  bool manha = false,
  bool folha = false,
  bool estreia = false,
  bool arrancada = false,
  bool lacre = false,
  bool papel = false,
  (String, String)? donos,
  DateTime? agora,
  Narrador? narrador,
  Random? rng,
}) {
  final sorte = rng ?? Random(), tarde = (agora ?? DateTime.now()).hour < 5;
  final fala = switch (donos) {
    _ when lacre => Fala.aberturaLacre,
    _ when carta => Fala.cartaEspera,
    _ when manha => Fala.aberturaManha,
    _ when estreia => arrancada ? Fala.aberturaAmanha : Fala.aberturaFolha,
    _ when papel => Fala.aberturaPapel,
    _ when devedor != null => Fala.revanchePendente,
    _ when folha && sorte.nextBool() => Fala.aberturaFolha,
    _ when arrancada && sorte.nextBool() => Fala.aberturaAmanha,
    _? when sorte.nextBool() => Fala.aberturaDonos,
    _ => tarde ? Fala.aberturaMadrugada : Fala.abertura,
  };
  final texto = (narrador ?? Narrador.daNoite).falar(
    fala,
    vars: {
      'perdedor': ?devedor,
      if (carta) 'caso': 'abertura',
      if (donos case (final a, final b)) ...{'a': a, 'b': b},
    },
  );
  return Dito(fala, texto, null);
}

/// A Mesa acompanhando uma partida: recebe o que aconteceu nas regras e devolve
/// o que dizer, e para quem. Null é silêncio, que também é fala.
///
/// Crie uma por partida e avise de todos os tiros, itens, disputas e trocas,
/// mesmo quando a linha não for para a tela: é assim que ela percebe troco,
/// sequência, virada e última vela.
class VozDaMesa {
  /// Sem [narrador] nem [rng], usa [Narrador.daNoite].
  /// [casa]: é A Casa Joga, também para o que se diz antes de [inicio].
  VozDaMesa(this.nomes, {Narrador? narrador, Random? rng, this._casa = false})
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
  var _servida = false, _virou = false, _prometeu = false;
  final _avisou = [false, false], _escapou = [false, false];
  final _desvantagem = [0, 0];

  /// A Casa Joga: a Mesa está do outro lado, e ninguém ali é rival de ninguém.
  bool _casa;

  // --------------------------------------------------------------- cartas

  /// O envelope desliza até o centro.
  Dito cartaChega(Gift g) => dizer(Fala.cartaChega, vars: {'carta': '${g.index + 1}'});

  /// A carta voltou para a gaveta. Na sétima, deixe passar o silêncio antes.
  Dito cartaGuardada(Gift g) => Dito(Fala.cartaChega, g.carta.linhaDaMesa, null);

  /// O envelope que a dupla lacrou para si. [confissao] é a noite em que a sétima foi aberta
  /// (`Ledger.night`), e [anterior], quando a dupla leu a última das suas, se já leu alguma. Na
  /// primeira depois da confissão a Mesa responde a ela. Antes, contaria quem escreveu as outras.
  Dito cartaDeVoces({DateTime? confissao, DateTime? anterior}) => dizer(
    Fala.cartaDeVoces,
    vars: {if (confissao != null && !(anterior?.isAfter(confissao) ?? false)) 'caso': 'setima'},
  );

  /// Na conta final em que uma carta passa a esperar.
  Dito cartaEspera() => dizer(Fala.cartaEspera, vars: const {'caso': 'conta'});

  /// As tachas da coronha passam de [antes] a [agora]. As duas últimas podem chegar juntas, e
  /// cada uma fecha um desenho: vale o maior.
  Dito tachas(int antes, int agora) => dizer(Fala.tacha, vars: {'caso': ?desenhos.entries.where((d) => antes < d.value && agora >= d.value).lastOrNull?.key});

  /// [f] é um dos momentos `fiado*`. [vencedor], quando há um.
  Dito fiado(Fala f, [int? vencedor]) => dizer(f, vars: {if (vencedor != null) ..._final(vencedor)});

  // --------------------------------------------------------------- começo

  /// Antes de tudo. Com a partida em mãos, a Mesa sabe se é a primeira do
  /// aparelho e, metade das vezes, comenta o modo. Na descida do dia, lê o verso da folha
  /// que acabou de ser arrancada.
  Dito inicio([Match? m]) {
    _casa = m?.mode == GameMode.house;
    return switch (m) {
      Match(:final day?) => _versoDa(day),
      Match(lesson: true) when !_casa => dizer(Fala.primeiraVez),
      final m? when _casa || _rng.nextBool() => dizer(Fala.inicioModo, vars: {'modo': m.mode.name}),
      _ => dizer(Fala.inicioPartida),
    };
  }

  /// O que a folha de [d] traz de seu: a data, se tiver alguma, ou o dia da semana. As da
  /// semana mudam a cada semana, e as de data marcada, de uma vez para a outra.
  Dito _versoDa(Day d) {
    final data = d.efemeride;
    return Dito(
      Fala.folhinha,
      Narrador.doDia(
        Fala.folhinha,
        data == null ? d.number ~/ 7 : d.year + d.month,
        vars: {'caso': data ?? const ['seg', 'ter', 'qua', 'qui', 'sex', 'sab', 'dom'][d.weekday - 1]},
      ),
      null,
    );
  }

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
    _casa = m.mode == GameMode.house;
    _seguidos = 0;
    _credor = null;
    _virou = _prometeu = false;
    _avisou.fillRange(0, 2, false);
    _escapou.fillRange(0, 2, false);
    _desvantagem.fillRange(0, 2, 0);
    narrador.baixo = false;
    return dizer(switch (m.round) {
      _ when m.mode.winsNeeded == 1 => Fala.rodadaUnica,
      _ when m.deciding => Fala.rodadaDecisiva,
      0 => Fala.rodada1,
      1 => Fala.rodada2,
      _ => Fala.rodada3,
    });
  }

  // ------------------------------------------------- Duelo, Pavio Curto, Lei

  /// Logo depois de `load`, com os cartuchos à mostra. Null no Apagão, e em A Casa
  /// Joga: ali quem comentaria está jogando.
  Dito? carga(LoadInfo c) => switch (falaDaCarga(c)) {
    _ when _casa => null,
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

  /// Itens chegando às bandejas. Fala na primeira vez da partida, quando a casa manda
  /// um alicate a quem perdeu a rodada anterior e quando dá uma lupa a quem espera.
  Dito? itens(LoadInfo c) {
    if (c.tasted case final p?) return dizer(Fala.provinha, vars: {'espera': nomes[p]});
    final primeira = !_servida && c.dealt.any((d) => d.isNotEmpty);
    if (primeira) _servida = true;
    if (c.consoled case final p?) return dizer(Fala.consolo, vars: {'perdedor': nomes[p]});
    return primeira ? dizer(Fala.itensNaMesa) : null;
  }

  /// A arma parou em quem joga agora. Fala sempre que sobrou um cartucho, e só
  /// de vez em quando no resto.
  Dito? vez(Match m) {
    if (m.chamber.length == 1 && !m.untold) return dizer(Fala.ultimoCartucho);
    return !_casa && _rng.nextInt(3) == 0 ? dizer(Fala.passaVez, vez: m.turn) : null;
  }

  /// Logo depois de `shoot` ou `timeout`. Null quando a rodada acabou, e na última vela da
  /// partida ([Match.finale]): dela, quem fala é [vigilia].
  ///
  /// Com `r.back`, na lei Chumbo trocado, a arma já girou e atirou de volta: a fala é
  /// da devolução, e só entra depois dela.
  Dito? tiro(Match m, ShotResult r) {
    if (_casa) return _naCasa(m, r);
    final cheio = r.shell == Shell.live, emSi = r.target == r.shooter, feriu = r.damage > 0, volta = r.back;
    _seguidos = emSi && !cheio && !r.forced ? _seguidos + 1 : 0;
    final troco = feriu && !emSi && _credor == r.shooter, devolveu = (volta?.damage ?? 0) > 0;
    if (feriu) _credor = emSi || devolveu ? null : r.target;
    final marco = _marco(m, [if (feriu) r.target, if (devolveu) r.shooter]);
    if (m.roundOver || m.finale) return null;
    if (volta != null) {
      final fala = switch (volta.shell) {
        _ when volta.vest != null => null,
        _ when marco != null => marco.$1,
        Shell.live => volta.damage > 1 ? Fala.serradoAcertou : Fala.devolveuCheio,
        Shell.blank => Fala.devolveuVazio,
      };
      return fala == null ? _colete(volta) : dizer(fala, vez: r.shooter, alvo: marco?.$2 ?? r.shooter);
    }
    if (r.vest != null) return _colete(r);
    final porPouco = _porPouco(m, r);
    final garrafa = m.law == Law.garrafa, casaSerrou = m.late || m.law == Law.dobro;
    return dizer(
      switch (cheio) {
        _ when r.forced => cheio ? Fala.estouroCheio : Fala.estouroVazio,
        _ when marco != null => marco.$1,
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

  /// O colete de quem levou o tiro segurou um cheio ou se desmontou com um vazio.
  Dito _colete(ShotResult r) =>
      dizer(r.vest == Vest.held ? Fala.coleteSegurou : Fala.coleteAToa, vez: r.shooter, alvo: r.target);

  /// Lei Silêncio: de vez em quando, com a mesa calada, uma pergunta para os dois.
  Dito conversa() => dizer(Fala.puxaConversa);

  /// Lei Silêncio, logo depois de `accuse`.
  Dito acusou(Accusation a) =>
      dizer(Fala.falou, vez: a.by, alvo: Match.other(a.by), vars: {if (a.cuffsBroke) 'caso': 'algema'});

  /// Logo depois de `use`. No Palitinho, na Corda, na Venda e no Relógio é a abertura
  /// da cena, e pode dar lugar a uma dica. Com [sorte], Palitinho, Corda e Relógio duram
  /// um piscar de olhos: null, e quem fala é o resultado.
  Dito? item(Match m, ItemResult r, {bool sorte = false}) {
    final fala = switch (r.item) {
      Item.vest => Fala.coleteVestido,
      _ when _casa => Fala.casaItem,
      Item.magnifier => Fala.lupa,
      Item.aspirin => Fala.aspirina,
      Item.pliers => r.shell == Shell.live ? Fala.alicateCheio : Fala.alicateVazio,
      Item.saw => Fala.serra,
      Item.cuffs => Fala.algema,
      Item.coin => Fala.moeda,
      Item.sticks => sorte ? null : Fala.palitinhoAbre,
      Item.rope => sorte ? null : Fala.cordaAbre,
      Item.blindfold => Fala.vendaCai,
      Item.watch => sorte ? null : Fala.relogioAbre,
    };
    if (fala == null) return null;
    return dizer(_marco(m)?.$1 ?? fala, vez: m.turn, alvo: m.turn, vars: {if (_casa) 'item': r.item.name});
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
      dizer(Fala.palitinhoLevou, vez: m.turn, vars: {'item': t.item.texto.dito});

  /// Só depois do disparo, com o que `settleRope` devolveu: entre a arma travar
  /// e o tiro, a Mesa também prende o ar.
  ///
  /// Sem tiro, [arrebentou] separa o empate da corda que caiu sem ninguém. Com
  /// tiro, [sozinho] diz que só um lado segurou, e [sorte], que a arma girou sem
  /// ninguém puxar: a Mesa não elogia um esforço que não houve. Null como em [tiro].
  Dito? corda(Match m, ShotResult? r, {bool arrebentou = false, bool sozinho = false, bool sorte = false}) {
    if (r == null) return dizer(arrebentou ? Fala.cordaArrebentou : Fala.cordaNinguem, vez: m.turn);
    final cheio = r.shell == Shell.live, alvo = r.target, feriu = r.damage > 0;
    _seguidos = 0;
    if (feriu) _credor = alvo;
    final marco = _marco(m, [if (feriu) alvo]);
    if (m.roundOver || m.finale) return null;
    if (r.vest != null) return _colete(r);
    final porPouco = _porPouco(m, r);
    return dizer(
      switch (cheio) {
        _ when marco != null => marco.$1,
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

  /// Uma contagem errada em voz alta, enquanto os dois contam em silêncio.
  Dito conta() => dizer(Fala.relogioConta);

  /// Logo depois de `settleWatch`. Com [sorte] ninguém contou: a casa sorteou. Com
  /// [sozinho] a contagem nem começou, porque um lado não segurou, ou nenhum: sem isso
  /// a Mesa diria que alguém esqueceu de soltar.
  Dito relogio(Match m, WatchResult r, {bool sorte = false, bool sozinho = false}) {
    final perdeu = r.loser;
    final [a, b] = r.times;
    if (sorte && perdeu != null) return dizer(Fala.relogioSorte, vez: m.turn, alvo: perdeu);
    if (sozinho) return dizer(Fala.relogioFaltou, vez: m.turn, alvo: perdeu, vars: {if (perdeu == null) 'caso': 'ambos'});
    if (a == null && b == null) return dizer(Fala.relogioSegurou, vez: m.turn, vars: const {'caso': 'ambos'});
    if (a == null || b == null) return dizer(Fala.relogioSegurou, vez: m.turn, alvo: a == null ? 0 : 1);
    if (perdeu == null) return dizer(Fala.relogioEmpate, vez: m.turn);
    final folga = ((a - watchGoal).abs() - (b - watchGoal).abs()).abs();
    return dizer(folga <= _porUmTique ? Fala.relogioPerto : Fala.relogioLonge, vars: _final(Match.other(perdeu)));
  }

  /// Até aqui, em milésimos, quem perdeu o Relógio perdeu por pouco.
  static const _porUmTique = 500;

  // --------------------------------------------- a última vela da partida

  /// A lâmpada acabou de apagar para a última vela, ou de voltar porque uma reacendeu.
  /// Chame nas duas horas, com a partida já mudada: enquanto vale [Match.finale], é a
  /// promessa de silêncio; quando deixou de valer, a desculpa de quem foi interrompida.
  /// Pode ir e vir quantas vezes for na mesma rodada.
  Dito vigilia(Match m) {
    if (m.finale) {
      final volta = _prometeu;
      _prometeu = true;
      return dizer(Fala.finale, vars: {if (volta) 'caso': 'volta'});
    }
    // No meio da rodada, só duas coisas acendem vela: a aspirina e a lei A casa paga.
    final acendeu = m.log.lastWhere((e) => e.deed == Deed.load || e.deed == Deed.item && e.item == Item.aspirin);
    return dizer(Fala.finaleAdiado, vez: acendeu.who, vars: {if (acendeu.deed == Deed.load) 'caso': 'lei'});
  }

  /// No lugar de [fimPartida], quando a partida acaba com a lâmpada apagada. No escuro
  /// ninguém ouviu [Fala.silencio]: se foi isso que apagou a última, é aqui que se sabe.
  Dito fimDaVigilia(Match m) => dizer(
    Fala.finaleFim,
    vez: m.matchWinner,
    vars: {if (m.bluffLog.lastOrNull?.bySilence ?? false) 'caso': 'calou'},
  );

  // --------------------------------------------------------- Olho no Olho

  /// Logo depois de `bluffBegin`.
  Dito carregar(Match m) => dizer(Fala.carregar, vez: m.turn);

  /// No meio da espera, com a pergunta já fora da tela: a Mesa cochicha com quem
  /// deu a palavra e precisa sustentar. Não entrega se era verdade.
  Dito palavra(Match m) => dizer(
    Fala.sustente,
    vez: m.loader,
    vars: {if (_rng.nextBool()) 'palavra': m.said == Shell.live ? 'cheio' : 'vazio'},
  );

  /// Logo depois de `bluffAnswer` ou `bluffMute`.
  Dito? troca(Match m, BluffResult r) {
    _marco(m, [?r.loser]);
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
    final ultima = _marco(m, [r.target])?.$1 == Fala.ultimaVela;
    if (m.roundOver) return null;
    return dizer(
      ultima ? Fala.ultimaVela : (r.target == r.shooter ? Fala.caiuNoLance : Fala.contaDaDuvida),
      vez: r.shooter,
      alvo: r.target,
    );
  }

  // --------------------------------------------------------- A Casa Joga
  // Aqui a Mesa fala como quem joga. Use [inicio], [rodada], [vez], [item], [tiro], as
  // duas daqui e as do fim: o resto do repertório é para quem tem rival.

  /// A dupla chegou ao degrau em que [m] está: sentou nele, ou desceu até ele com a folha do
  /// dia. Pela folha, quem escolhe é o dia, para ninguém ouvir amanhã o que ouviu hoje.
  Dito degrau(Match m) {
    final vars = {'degrau': m.depth.name};
    return switch (m.day) {
      final d? => Dito(Fala.degrau, Narrador.doDia(Fala.degrau, d.number + m.row, vars: vars), null),
      null => dizer(Fala.degrau, vars: vars),
    };
  }

  /// Já disse que desencontro acende chama. Da segunda vez em diante, só às vezes.
  var _acendeu = false;

  /// `tiro`, quando do outro lado está a Casa.
  Dito? _naCasa(Match m, ShotResult r) {
    final eu = r.shooter, cheio = r.shell == Shell.live;
    final marco = _marco(m, [if (r.target == eu && r.damage > 0) eu]);
    if (m.roundOver || _deixaDescer(m)) return null;
    if (r.target != eu) return cheio ? _apagou(m, r.damage, vez: eu) : dizer(Fala.casaVazio, vez: eu);
    if (r.vest != null) return _colete(r);
    if (marco != null) return _porUmPavio(marco);
    // Cobraram, e o pavio acabou: nem a vez ficou, nem houve gentileza.
    if (r.forced) return dizer(cheio ? Fala.estouroCheio : Fala.estouroVazio, vez: eu, alvo: eu);
    return dizer(cheio ? Fala.casaAgradece : Fala.casaSorte, vez: eu, alvo: eu);
  }

  /// A última vela de alguém, dita por quem está ali para apagá-la.
  Dito _porUmPavio((Fala, int?) marco) => dizer(marco.$1, alvo: marco.$2, vars: const {'caso': 'casa'});

  /// [vez] apagou uma chama ou mais. Na segunda metade das fileiras, a Mesa perde a compostura.
  Dito _apagou(Match m, int chamas, {required int vez}) =>
      _escureceu(m) ??
      dizer(
        Fala.casaChama,
        vez: vez,
        vars: chamas > 1 ? const {'caso': 'duas'} : {'humor': m.row * 2 < m.rows ? 'calma' : 'aflita'},
      );

  /// Na folha do dia o couro se abre a cada fileira, até sete vezes, e embaixo espera a fala do
  /// [degrau]: metade das vezes, a escada chega sem ser anunciada.
  bool _deixaDescer(Match m) => m.day != null && m.relit && _rng.nextBool();

  /// O que vale mais do que saber quem apagou: acabou uma fileira, ou só falta uma chama. Na
  /// folha do dia, a próxima fileira está um degrau abaixo.
  Dito? _escureceu(Match m) => switch (m) {
    Match(relit: true) => dizer(Fala.casaFileira, vars: {if (m.day != null) 'caso': 'folha'}),
    Match(flamesLeft: 1) => dizer(Fala.casaUltimaChama),
    _ => null,
  };

  /// "Quem entra na frente?": um cochicho para cada pessoa, nunca o mesmo. Mostre os
  /// dois ao mesmo tempo, cada um virado para quem ele olha. Não sabem o que saiu da
  /// gaveta, e por isso não entregam. [espelho]: `Match.mirrored`, cada pessoa vê o seu.
  List<Dito> cochichos({bool espelho = false}) => [
    for (var p = 0; p < 2; p++) dizer(Fala.casaCochicho, vez: p, vars: {if (espelho) 'caso': 'espelho'}),
  ];

  /// Logo depois de `houseFront`. Null quando a rodada acabou.
  Dito? casa(Match m, HouseResult r) {
    final marco = _marco(m, [for (var p = 0; p < 2; p++) if (r.damage[p] > 0) p]);
    if (m.roundOver || _deixaDescer(m)) return null;
    if (r.flames > 0) {
      if (_escureceu(m) case final d?) return d;
    }
    for (final (fim, fala) in const [(Vest.held, Fala.coleteSegurou), (Vest.fell, Fala.coleteAToa)]) {
      final p = r.vests.indexOf(fim);
      if (p >= 0) return dizer(fala, alvo: p);
    }
    if (marco != null) return _porUmPavio(marco);
    if (r.alone case final p?) {
      final voltou = r.back == Shell.live;
      return r.shells[p] == Shell.live
          ? dizer(Fala.casaPagou, vez: p, vars: {'caso': voltou ? 'troca' : 'errada'})
          : dizer(Fala.casaDevolvido, vez: p, vars: {'caso': voltou ? 'cheio' : 'vazio'});
    }
    if (r.lit > 0 && (!_acendeu || _rng.nextBool())) {
      _acendeu = true;
      return dizer(Fala.casaAcendeu, vars: {if (m.under(Cellar.greed)) 'caso': 'gula'});
    }
    return dizer(
      r.stepped[0] ? Fala.casaTrombada : Fala.casaNinguem,
      vars: {'caso': r.shells.contains(Shell.live) ? 'cheio' : 'vazio'},
    );
  }

  /// A dupla apagou a última chama do fundo, e já é dia: chame só quando o sol tiver entrado.
  /// [jaDeu] é `Ledger.holds`: enquanto ninguém levou um dos apelidos [doSol], este é o
  /// primeiro que a Mesa vê. Sem ele, ela não diz que é.
  Dito amanhece([bool Function(String nome)? jaDeu]) =>
      dizer(Fala.amanhece, vars: {if (jaDeu != null && !doSol.any(jaDeu)) 'caso': 'primeira'});

  /// Em A Casa Joga, [vencedor] 0 são as duas pessoas e 1 é a Casa. Quem venceu no fundo ouve
  /// [amanhece], e quem parou no meio da folha do dia, até onde foi.
  Dito _fimDaCasa(int vencedor, [Match? m, bool naSorte = false]) {
    if (vencedor == 0 && m?.depth == Cellar.bottom) return amanhece();
    if (m?.mark case final folha? when !folha.dawn) {
      final onde = switch (folha.steps) { 0 => 'porta', < 3 => 'raso', < 6 => 'meio', _ => 'quase' };
      return dizer(Fala.folhinhaFim, vars: {if (_rng.nextInt(3) > 0) 'caso': onde});
    }
    if (vencedor == 0) {
      // Depois da última pergunta não há mais vez, nem FALAMOS: quem falou, falou de graça.
      final calada = m == null || naSorte || m.log.lastWhere((e) => e.deed == Deed.shot || e.deed == Deed.house).deed == Deed.shot;
      return dizer(Fala.casaPerdeu, vars: {if (!calada && _rng.nextBool()) 'caso': 'pergunta'});
    }
    final noEscuro = [for (var p = 0; p < 2; p++) if ((m?.lives[p] ?? 1) <= 0) p];
    return dizer(Fala.casaVenceu, alvo: noEscuro.length == 1 ? noEscuro.single : null);
  }

  // ----------------------------------------------------------------- fim

  /// Logo depois de `finishRound`, que devolve [vencedor]. Em A Casa Joga, passe a
  /// partida: a Mesa quer dizer quem ficou no escuro.
  Dito fimRodada(int vencedor, [Match? m]) {
    narrador.baixo = false;
    if (_casa) return _fimDaCasa(vencedor, m);
    final virou = _desvantagem[vencedor] > 1 && !_virou;
    return dizer(virou ? Fala.virada : Fala.fimRodada, vars: _final(vencedor));
  }

  /// Com a caderneta à mão: quantas partidas seguidas [vencedor] já levou,
  /// contando esta, ou se acabou de quebrar três derrotas. [m] é como em [fimRodada], e
  /// [naSorte] diz que as disputas foram por sorteio: ninguém tinha o que contar.
  Dito fimPartida(int vencedor, {int seguidas = 1, bool jejum = false, Match? m, bool naSorte = false}) => _casa
      ? _fimDaCasa(vencedor, m, naSorte)
      : dizer(
          jejum ? Fala.jejum : (seguidas >= 3 ? Fala.sequencia : Fala.fimPartida),
          vars: {..._final(vencedor), 'n': '$seguidas'},
        );

  /// De [manha] (`Ledger.morning`), a anterior acabou com o sol na mesa: pedir outra fez anoitecer.
  Dito revanche(int vencedor, {bool manha = false}) => dizer(Fala.revanche, vars: {if (manha) 'caso': 'manha', if (!_casa) ..._final(vencedor)});

  // --------------------------------------------------------------- comum

  /// Qualquer outra fala, com os nomes no lugar. A outra pessoa é `{rival}`, ou
  /// `{outro}` em A Casa Joga: linha que fala de rival nunca sai ali, e se o baralho tiver
  /// `mesa=casa|`, só saem essas.
  Dito dizer(Fala f, {int? vez, int? alvo, Map<String, String> vars = const {}}) {
    final rival = vez == null ? null : Match.other(vez);
    return Dito(
      f,
      narrador.falar(f, vars: {
        if (vez != null) 'vez': nomes[vez],
        if (rival != null) _casa ? 'outro' : 'rival': nomes[rival],
        if (alvo != null) 'alvo': nomes[alvo],
        if (_casa) 'mesa': 'casa',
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

  /// O que as velas contam depois que alguém de [feridos] perdeu alguma: última vela, e
  /// de quem, ou virada. Também acerta a voz baixa.
  (Fala, int?)? _marco(Match m, [List<int> feridos = const []]) {
    narrador.baixo = !m.roundOver && m.lives.contains(1);
    if (m.roundOver) return null;
    (Fala, int?)? marco;
    for (var p = 0; p < 2; p++) {
      final o = Match.other(p);
      _desvantagem[p] = max(_desvantagem[p], m.lives[o] - m.lives[p]);
      if (m.lives[p] > 1) _avisou[p] = false;
      if (m.lives[p] == 1 && !_avisou[p] && m.maxLives > 1) {
        _avisou[p] = true;
        if (feridos.contains(p)) marco = (!_casa && m.lives[o] == 1 ? Fala.ultimaVelaDosDois : Fala.ultimaVela, p);
      } else if (!_casa && !_virou && _desvantagem[p] > 1 && m.lives[p] > m.lives[o]) {
        _virou = true;
        marco ??= (Fala.virada, null);
      }
    }
    return marco;
  }
}
