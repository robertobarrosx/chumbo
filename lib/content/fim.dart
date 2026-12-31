import 'dart:math';

import '../game/rules.dart';
import 'rotulos.dart';

/// Uma frase sobre o golpe final, para o painel de [pessoa]. Quem venceu e quem
/// perdeu leem frases diferentes.
///
/// Em A Casa Joga a conta é uma só, e os dois lados leem a mesma frase.
String golpeFinal(MatchSummary s, int pessoa, List<String> nomes, [Random? rng]) {
  if (s.house case final c?) return _golpeDaCasa(c, s.blow, nomes, s.leaf == null ? houseRows : Cellar.values.length);
  final venceu = s.winner == pessoa;
  final linhas =
      (venceu ? _modoVenceu : _modoPerdeu)[(s.mode, s.blow)] ?? (venceu ? _golpeVenceu : _golpePerdeu)[s.blow]!;
  return linhas[(rng ?? Random()).nextInt(linhas.length)]
      .replaceAll('{vencedor}', nomes[s.winner])
      .replaceAll('{perdedor}', nomes[1 - s.winner]);
}

/// Onde o último cartucho não foi escolhido por sorte e pontaria, a frase é
/// outra: em `bluff` alguém o pôs ali, em `wager` alguém prometeu, em `chaos` a
/// lei pode ter apontado a arma.
const _modoVenceu = <(GameMode, FinalBlow), List<String>>{
  (GameMode.bluff, FinalBlow.self): [
    'Você carregou. {perdedor} encarou.',
    'Você deu a palavra. {perdedor} levou o resto.',
  ],
  (GameMode.bluff, FinalBlow.rival): [
    'Você devolveu o que era de {perdedor}.',
    'Você leu a cara de {perdedor}. Estava escrito cheio.',
  ],
  (GameMode.wager, FinalBlow.self): [
    'Você duvidou na hora certa.',
    '{perdedor} prometeu. Você só fez as contas.',
  ],
  (GameMode.wager, FinalBlow.rival): [
    'Você prometeu e cumpriu. O cano fez o resto.',
    'Palavra dada, clique contado, conta paga.',
  ],
  (GameMode.chaos, FinalBlow.rival): [
    '{perdedor} vai lembrar desse clarão.',
    'A lei era da casa. A vela, de {perdedor}.',
  ],
};

const _modoPerdeu = <(GameMode, FinalBlow), List<String>>{
  (GameMode.bluff, FinalBlow.self): [
    'Você encarou. Estava cheio.',
    'Faltou ler melhor a cara de {vencedor}.',
  ],
  (GameMode.bluff, FinalBlow.rival): [
    'O cartucho era seu. Voltou para casa.',
    'Você carregou a própria conta.',
  ],
  (GameMode.wager, FinalBlow.self): [
    'A boca prometeu. A vela pagou.',
    'Faltou sorte para tanta palavra.',
  ],
  (GameMode.wager, FinalBlow.rival): [
    'Você duvidou. Era verdade.',
    '{vencedor} cumpriu. Acontece nas melhores mesas.',
  ],
  (GameMode.chaos, FinalBlow.rival): [
    'O último tiro veio da sua frente.',
    'A casa fez a lei. Você pagou a multa.',
  ],
  (GameMode.chaos, FinalBlow.self): [
    'Era a sua vez. E o seu cheio.',
    'A lei era da casa. O azar foi seu.',
  ],
};

const _golpeVenceu = <FinalBlow, List<String>>{
  FinalBlow.rival: [
    'O último tiro foi seu. Não disfarce.',
    'Você apagou a última. Eu vi a sua cara.',
    '{perdedor} vai lembrar desse clarão.',
  ],
  FinalBlow.self: [
    'No fim, você nem precisou atirar.',
    'O último cheio preferiu o outro lado.',
  ],
  FinalBlow.fear: [
    'Sem chumbo. Bastou a sua palavra.',
    'Você não apagou nada. {perdedor} soprou.',
  ],
  FinalBlow.silence: [
    'Você venceu sem ouvir uma palavra.',
    '{perdedor} calou. A conta falou.',
  ],
  FinalBlow.rope: [
    'A corda ficou do seu lado. O cano, não.',
    'Você ficou com a coronha. {perdedor}, com o cano.',
  ],
  FinalBlow.timeout: [
    'Você venceu esperando. Também é talento.',
    '{perdedor} pensou. O pavio decidiu.',
  ],
};

const _golpePerdeu = <FinalBlow, List<String>>{
  FinalBlow.rival: [
    'Foi {vencedor}. Decore essa cara.',
    'O último tiro veio da sua frente.',
    '{vencedor} mirou, segurou e não soltou.',
  ],
  FinalBlow.self: [
    'Você procurou um vazio. Achou o outro.',
    'Você confiou no cano. Ele não prometeu nada.',
  ],
  FinalBlow.fear: [
    'Era vazio. O medo soprou a última.',
    'Bastava encarar. Estava vazio.',
  ],
  FinalBlow.silence: [
    'Uma palavra salvava a vela. Qualquer uma.',
    'Calou, pagou. Com a última.',
  ],
  FinalBlow.rope: [
    'Toda corda tem duas pontas. A sua tinha cano.',
    'Você olhava para a corda. O cano, para você.',
  ],
  FinalBlow.timeout: [
    'Você ainda pensava. O pavio já tinha decidido.',
    'O pavio acabou antes da sua decisão.',
  ],
};

/// Contra a casa, o que dói mais vem primeiro: por quanto foi, de quem era o cartucho vazio
/// da última pergunta e, para quem acertou quase tudo, o que levou as velas. Só falta pouco
/// na última das [fileiras]: antes dela, ainda vinha outra.
String _golpeDaCasa(HouseBill c, FinalBlow golpe, List<String> nomes, int fileiras) {
  final certa = c.missed == null ? null : nomes[c.missed!], ralo = _Ralo.de(c);
  if (!c.won && c.row == fileiras - 1 && c.flames <= 2) {
    final faltou = c.flames == 1 ? 'Faltava uma chama.' : 'Faltavam duas chamas.';
    final quase = c.depth == Cellar.bottom ? 'O galo já limpava a garganta.' : 'Eu já suava verniz.';
    return '$faltou ${certa == null ? ralo?.porque ?? quase : 'E o cartucho de $certa era vazio.'}';
  }
  if (certa != null) {
    // Nas perguntas do espelho, a pessoa viu o próprio cartucho.
    final espelho = c.depth.under(Cellar.mirror) && c.asked.isEven;
    return _sabia[c.asked % _sabia.length].replaceAll('{certa}', certa).replaceAll('{viu}', nomes[espelho ? c.missed! : 1 - c.missed!]);
  }
  final linhas = c.won && c.depth == Cellar.bottom ? _noFundo : ralo?.linhas ?? _golpeNaCasa[(c.won, golpe)] ?? _golpeNaCasa[(c.won, FinalBlow.rival)]!;
  return linhas[c.asked % linhas.length];
}

/// `{certa}` devia ter entrado, e não foi só ela quem entrou. `{viu}` sabia disso.
const _sabia = [
  'O cartucho de {certa} era vazio. Só {viu} sabia.',
  'Bastava {certa} na frente. Só {viu} viu isso.',
  'Um dos dois era vazio. {viu} sabia qual.',
];

/// Por onde saiu a maior parte das velas de quem se leu bem e perdeu assim mesmo. Os números
/// estão na conta, ao lado: aqui se diz o que eles querem dizer.
enum _Ralo {
  /// Mais do que tudo o que a casa levou: os tiros que cada pessoa deu em si.
  cano('O cano levou mais velas que eu.', [
    'Vocês se leram bem. O cano, ninguém leu.',
    'O cano levou mais velas que eu. Vocês apontaram.',
  ]),

  /// Perguntas certas em que os dois cartuchos eram cheios.
  doisCheios('Com dois cheios, alguém sempre paga.', [
    'Vocês se leram bem. Com dois cheios, alguém paga.',
    'Dois cheios cobram até de quem acerta. É o couvert.',
  ]),
  erros('E foram tão poucos erros.', [
    'Erraram pouco. Custou caro.',
    'Foram poucos erros. Eu aproveitei todos.',
  ]);

  /// Depois de "Faltava uma chama.".
  final String porque;
  final List<String> linhas;
  const _Ralo(this.porque, this.linhas);

  /// Null para quem venceu e para quem errou mais do que uma em cinco: aí a conta se explica.
  static _Ralo? de(HouseBill c) {
    if (c.won || c.asked < 4 || c.inTune * 5 < c.asked * 4) return null;
    final [a, b] = c.lost;
    final emSi = a.self + b.self, errando = a.wrong + b.wrong, acertando = a.fated + b.fated;
    if (emSi > errando + acertando) return cano;
    return errando + acertando == 0 ? null : (acertando >= errando ? doisCheios : erros);
  }
}

/// Apagaram a última no fim da escada, e a conta desce com o sol na mesa.
const _noFundo = [
  'Não sobrou degrau nem noite. Sobraram vocês.',
  'Desceram até sair do outro lado. Era dia.',
  'Não olharam para baixo. Olharam para a frente.',
];

/// Se a dupla venceu, e como. Quem fala perdeu, ou venceu sem levantar.
const _golpeNaCasa = <(bool, FinalBlow), List<String>>{
  (true, FinalBlow.rival): [
    'Apagaram a última. Eu estava usando.',
    'Escureceu do meu lado. Agora entendo vocês.',
  ],
  (false, FinalBlow.rival): [
    'A última vela era de uma pessoa. O escuro é da dupla.',
    'Fui eu. Sem cadeira e sem pressa.',
  ],
  (false, FinalBlow.self): [
    'A última apagou do lado de vocês. Eu só olhei.',
    'Nem precisei de cartucho. Vocês trouxeram.',
  ],
  (false, FinalBlow.timeout): [
    'O pavio acabou. Vocês ainda se olhavam.',
    'Pensaram a dois. O pavio, por conta própria.',
  ],
};

/// O que se manda para alguém depois da descida do dia: a data, a escada em oito bolinhas, até
/// onde a dupla foi e um desafio. Azul é degrau vencido, vermelho é onde pararam, preto é onde
/// ninguém chegou, e quem viu o sol leva todas amarelas. Não diz o nome de ninguém, nem que
/// lugar é esse: embaixo vai o endereço, para quem quiser ver. Até 34 letras por linha, para
/// caber sem quebrar no balão de uma conversa.
String textoParaContar(DayMark m) {
  final escada = [for (final c in Cellar.values) m.dawn ? '🟡' : (c.index < m.steps ? '🔵' : (c == m.at ? '🔴' : '⚫'))];
  final onde = m.dawn ? 'Amanheceu' : switch (m.at) {
    Cellar.door => 'Na porta',
    Cellar.bottom => 'Último degrau',
    final c => Rotulo.degrau(c),
  };
  return [
    '${Rotulo.jogo}, ${m.day.data}',
    escada.join(),
    '$onde.${m.asked > 0 ? ' ${Rotulo.sintonia}: ${m.inTune} de ${m.asked}.' : ''}',
    'Mesma escada. Até onde vocês vão?',
    Rotulo.endereco,
  ].join('\n');
}

/// Na placa da foto que vai junto (`lib/stage/postcard.dart`): quem fala é a dupla, para quem
/// não estava lá. Até 24 letras.
String placaDaFoto(DayMark m) => m.dawn ? 'VIMOS AMANHECER' : switch (m.at) {
  Cellar.door => 'PARAMOS NA PORTA',
  Cellar.bottom => 'PARAMOS NO ÚLTIMO DEGRAU',
  final c => 'PARAMOS NO ${Rotulo.degrau(c).toUpperCase()}',
};

/// O que nem toda dupla consegue contra a casa, do mais raro ao mais comum: descer o porão,
/// arrancar a [folha] do dia por [dias] seguidos, e dizer a verdade no FALAMOS, ou não precisar
/// dele. Cada segunda frase se entende sozinha: na conta, é ela que fica quando o motivo não cabe.
///
/// Alguns nomes também se ganham em outra mesa, por outra razão: a tacha é a mesma.
List<Titulo> facanhasDaDupla(HouseBill c, {DayMark? folha, int dias = 0}) => [
  if (folha?.dawn ?? false) const Titulo('Viraram a Noite', 'Da porta ao fundo numa folha só. Saíram de dia.'),
  if (c.won && c.depth == Cellar.bottom) const Titulo('Fundo do Poço', 'Venceram no último degrau. Dali só se sobe.'),
  if (folha != null && dias > 0 && dias % 7 == 0) Titulo('Vela de Sete Dias', 'Vieram $dias dias seguidos. Essa vela não apaga.'),
  if (folha?.steps == 7) const Titulo('Bateu na Trave', 'Pararam no último degrau. Do outro lado era dia.'),
  if (folha?.steps == 0) const Titulo('Visita de Médico', 'Não passaram da porta. A porta passa bem.'),
  if (c.won && c.depth.under(Cellar.mute)) Titulo('Olho de Gato', 'Venceram no degrau ${c.depth.index + 1}. Já enxergam no escuro.'),
  if (c.talked >= 3) Titulo('Mão na Consciência', 'Falaram ${c.talked} vezes e contaram. Que gente honesta.'),
  if (c.won && c.talked == 0 && c.asked >= 12)
    Titulo('Nem um Pio', '${c.asked} perguntas e nenhuma palavra. Eu finjo que acredito.'),
];

/// O apelido que toda dupla leva de A Casa Joga, um só para os dois lados: não é quanto ela
/// acertou, é como. "Acertar" é só a pessoa certa entrar na frente.
Titulo apelidoDaDupla(HouseBill c) {
  final acertos = '${c.inTune} de ${c.asked}', moedas = c.strangers;
  // Quem segurou FALAMOS já contou à Mesa: o silêncio não é elogio que ela possa fazer.
  final falou = c.talked > 0;
  return switch (c.tune) {
    _ when c.asked == 0 => const Titulo('Nunca Se Viram', 'Não deu tempo nem de trocar um olhar.'),
    Tune.breath when c.inTune == c.asked =>
      Titulo('Unha e Carne', 'Acertaram todas as ${c.asked}. ${falou ? 'E ainda pagaram pelo cochicho' : 'Isso não se combina'}.'),
    Tune.breath => Titulo('Unha e Carne', 'Acertaram $acertos. Nem eu leio vocês tão bem.'),
    Tune.shield => Titulo('Costas Largas', 'Uma pessoa entrou ${c.stepped.reduce(max)} vezes. A outra fez sala.'),
    Tune.turns => Titulo('Gangorra', 'Uma vez cada, e eu percebi. Acertaram $acertos.'),
    Tune.heroes => Titulo('Dois Bicudos', 'Entraram juntos ${c.crashes} vezes. Sobrou coragem, faltou olhar.'),
    Tune.polite => Titulo('Você Primeiro', 'Ninguém entrou, ${c.blanks} vezes. A educação custou caro.'),
    Tune.tuned => Titulo('Meia Palavra Basta', 'Acertaram $acertos. ${falou ? 'A meia palavra, eu ouvi' : 'Eu não ouvi nem meia'}.'),
    Tune.strangers when c.inTune < moedas =>
      Titulo('Nunca Se Viram', 'Acertaram $acertos. Duas moedas acertariam $moedas.'),
    Tune.strangers when c.inTune > moedas =>
      Titulo('Nunca Se Viram', 'Acertaram $acertos. Duas moedas, $moedas. Quase um elogio.'),
    Tune.strangers => Titulo('Nunca Se Viram', 'Acertaram $acertos. Duas moedas fariam igual.'),
  };
}

/// Na Caderneta: o que a Mesa acha de [certas] em [total], somando todas as noites da
/// dupla. A mesma conta dá sempre a mesma frase.
String fraseDaSintonia(int certas, int total) {
  if (total == 0) return 'Ainda não me enfrentaram.';
  final porcento = certas * 100 ~/ total, frases = _sintonia.entries.firstWhere((f) => porcento <= f.key).value;
  return frases[total % frases.length];
}

const _sintonia = <int, List<String>>{
  19: ['Alguém apresente essas duas pessoas.', 'Dois lados, duas novelas.'],
  39: ['Pensaram ao mesmo tempo. Em coisas diferentes.', 'Duas rádios na mesma mesa.'],
  59: ['Metade sintonia, metade trombada.', 'Entenderam o olhar. Às vezes.'],
  79: ['Quase não precisaram de boca.', 'Um olhar bastava. Quase sempre.'],
  99: ['Nem piscaram para combinar.', 'Isso leva anos ou leva sorte.'],
  100: ['Cem por cento. Isso não se combina.', 'Toda vez, uma pessoa só. Eu contei.'],
};

/// Honraria de fim de partida.
class Titulo {
  const Titulo(this.nome, this.motivo);
  final String nome, motivo;
}

/// Títulos de [jogador] no fim da partida, do mais raro ao mais comum.
///
/// Chame depois do último `finishRound`. Sempre há ao menos um; a tela mostra o
/// primeiro em destaque. Quem perdeu leva o primeiro que não for o de quem
/// venceu: o último da lista nunca é igual dos dois lados.
///
/// A ordem saiu de partidas simuladas. Título novo entra no lugar da sua
/// raridade; no fim da fila, só aparece quando não há nada melhor a dizer.
///
/// Em A Casa Joga o apelido é da dupla, e a lista é a mesma dos dois lados:
/// [facanhasDaDupla], e no fim [apelidoDaDupla]. [dias] é `Page.run`, contando a folha que
/// acabou agora.
List<Titulo> titulosPara(int jogador, Match m, {int dias = 0}) {
  if (m.summary().house case final c?) return [...facanhasDaDupla(c, folha: m.mark, dias: dias), apelidoDaDupla(c)];
  final p = jogador, o = Match.other(jogador), geral = MatchStats.of(m.log);
  final eu = geral[p], rival = geral[o];
  final venceu = m.matchWinner == p, perdeu = !venceu;
  final olho = m.mode == GameMode.bluff, duvido = m.mode == GameMode.wager, roleta = !olho && !duvido;
  final velas = m.lives[p], sobras = m.items[p].nonNulls.length;
  final itens = eu.itemsUsed, dano = eu.damage;
  final tiros = eu.shots + rival.shots, demora = eu.longestThought.inSeconds;
  final risco = (eu.closestCall * 100).round();
  final teveItens = roleta && (itens > 0 || sobras > 0);
  int usou(Item i) => eu.items[i] ?? 0;
  int sofreu(Item i) => rival.items[i] ?? 0;
  final espiou = usou(Item.magnifier) + usou(Item.blindfold);
  int quantos(bool Function(GameEvent e) f) => m.log.where(f).length;
  int vezes(Deed d) => quantos((e) => e.deed == d && e.who == p);
  // Tiros por vontade própria: o pavio não conta.
  int atirou(int alvo, Shell s) => quantos((e) => e.deed == Deed.shot && e.who == p && e.target == alvo && e.shell == s && !e.forced);
  final palpites = atirou(p, Shell.live), errou = atirou(o, Shell.blank);
  final emDobro = quantos((e) => (e.deed == Deed.shot || e.deed == Deed.rope) && e.target == p && e.amount > 1);
  final calou = vezes(Deed.silence), correu = vezes(Deed.fear), tremeu = vezes(Deed.flinch);
  final leis = m.mode == GameMode.chaos ? quantos((e) => e.deed == Deed.load) : 0;
  final cumpriu = eu.hits, pagou = rival.hits;
  // Palitinho, Corda e Relógio: as mesmas que a conta soma em duelsWon.
  final disputas = quantos((e) => e.deed == Deed.sticks || e.deed == Deed.rope || e.deed == Deed.watch);
  final dedos = [for (final e in m.log) if (e.deed == Deed.sticks) e.fingers![p]];
  final levou = vezes(Deed.take), entregou = quantos((e) => e.deed == Deed.take && e.who == o);
  final naCorda = m.log.where((e) => e.deed == Deed.rope && e.target == p).fold(0, (n, e) => n + e.amount);
  final trouxe = quantos((e) => e.deed == Deed.rope && e.who == p && e.target == p && e.amount > 0);
  // Cartas
  final acusou = vezes(Deed.accuse), falou = quantos((e) => e.deed == Deed.accuse && e.who == o);
  final voltou = quantos((e) => e.deed == Deed.back && e.target == p && e.amount > 0);
  final relogio = eu.closestCount;

  return [
    // Uma vez na vida
    if (venceu && itens == 0 && teveItens)
      const Titulo('Mãos Limpas', 'Venceu sem encostar em um item.'),
    if (demora >= 45) Titulo('Devagar com o Andor', 'Uma jogada, $demora segundos. O santo esperou.'),
    if (olho && calou > 0) const Titulo('Boca de Siri', 'Perdeu vela por não dizer uma palavra.'),
    if (olho && venceu && eu.lies == 0)
      const Titulo('Palavra de Honra', 'Venceu sem contar uma mentira. Suspeito.'),
    if (usou(Item.saw) >= 4)
      Titulo('Serra Pelada', 'Serrou o cano ${usou(Item.saw)} vezes. Ouro, nenhum.'),
    if (usou(Item.coin) >= 4)
      Titulo('Duas Caras', 'Virou ${usou(Item.coin)} cartuchos. Nunca a mesma opinião.'),
    if (usou(Item.aspirin) >= 4)
      Titulo('Dor de Cabeça', 'Tomou ${usou(Item.aspirin)} Aspirines. A dor estava sentada em frente.'),
    if (usou(Item.cuffs) >= 3)
      Titulo('Sem Mandado', 'Prendeu ${usou(Item.cuffs)} vezes. Ninguém leu os direitos.'),
    if (sofreu(Item.cuffs) >= 3)
      Titulo('Ficha Suja', 'Passou ${sofreu(Item.cuffs)} vezes pelas algemas. Ninguém pagou fiança.'),
    if (dedos.length >= 3 && dedos.toSet().length == 1 && dedos.first > 0)
      Titulo('Disco Arranhado', 'Sempre ${dedos.first}, em ${dedos.length} palitinhos. Dava para cantar junto.'),
    if (perdeu && dano == 0) const Titulo('Pé-Frio', 'Não apagou uma vela sequer do outro lado.'),
    if (usou(Item.pliers) >= 5)
      Titulo('Dentista de Feira', 'Arrancou ${usou(Item.pliers)} cartuchos. Sem anestesia.'),
    if (sofreu(Item.blindfold) >= 3)
      Titulo('Cabra-Cega', 'Ficou no escuro ${sofreu(Item.blindfold)} vezes. De livre vontade.'),
    if (espiou >= 6) Titulo('Olho Mágico', 'Espiou $espiou vezes. Isso já é fofoca.'),
    if (venceu && eu.widestComeback >= (m.mode == GameMode.chaos ? 4 : 3))
      Titulo('Virou a Mesa', 'Esteve ${eu.widestComeback} velas atrás e virou. Eu senti.'),
    if (olho && perdeu && eu.lies == 0)
      const Titulo('Boa-Fé', 'Perdeu sem mentir uma vez. Que desperdício de mesa.'),
    if (relogio != null && relogio <= 50)
      Titulo('Relógio Suíço', 'Contou sete segundos ${relogio < 10 ? 'e cravou' : 'e errou por 0,0${relogio ~/ 10}'}. Sem ponteiro.'),
    if (eu.vestsHeld >= 2)
      Titulo('Casca Grossa', 'O colete segurou ${eu.vestsHeld} cheios. O fogão ficou sem tampa.'),
    if (falou >= 2) Titulo('Língua Solta', 'Perdeu a vez por falar, $falou vezes. É o que dizem.'),
    // De vez em quando
    if (risco >= 60) Titulo('Por um Sopro', 'Teve $risco% de chance de apagar. Não apagou.'),
    if (levou >= 2) Titulo('Palito Premiado', 'Levou $levou itens no palitinho. Nenhum era sorvete.'),
    if (entregou >= 2) Titulo('Bolso Furado', 'Perdeu $entregou itens no palitinho. O bolso nem avisou.'),
    if (acusou >= 2) Titulo('Dedo-Duro', 'Acusou $acusou vezes. A Mesa acreditou em todas.'),
    if (voltou > 1)
      Titulo('Bumerangue', 'Atirou e recebeu de volta, $voltou vezes.')
    else if (voltou > 0)
      const Titulo('Bumerangue', 'Atirou e recebeu de volta. Na hora.'),
    if (eu.vestsFell >= 2) Titulo('Gambiarra', 'O colete desmontou ${eu.vestsFell} vezes. De susto.'),
    if (perdeu && roleta && tiros <= 9)
      const Titulo('Visita de Médico', 'Sentou, perdeu, levantou. O copo nem suou.'),
    if (perdeu && dano > rival.damage)
      const Titulo('Ganhou, Não Levou', 'Fez mais estrago e pagou a conta assim mesmo.'),
    if (venceu && dano < rival.damage)
      const Titulo('Deu Zebra', 'Apagou menos velas e venceu mesmo assim.'),
    if (tremeu > 1)
      Titulo('Vara Verde', 'Tremeu $tremeu vezes. A Mesa sentiu cada uma.')
    else if (tremeu > 0)
      const Titulo('Vara Verde', 'Tremeu e perdeu uma vela. A Mesa sentiu.'),
    if (eu.duelsWon >= 3 && eu.duelsWon >= 3 * rival.duelsWon)
      Titulo('Braço de Ferro', 'Venceu ${eu.duelsWon} de $disputas disputas. A outra mão nem soube.'),
    if (rival.duelsWon >= 3 && rival.duelsWon >= 3 * eu.duelsWon)
      Titulo('Dedo Podre', 'Perdeu ${rival.duelsWon} de $disputas disputas. A culpa é do dedo.'),
    if (naCorda >= 2) Titulo('Corda Bamba', 'Perdeu $naCorda velas na corda. Esqueceram a rede.'),
    if (eu.timeouts >= 2)
      Titulo('Pavio Molhado', 'Deixou o pavio acabar ${eu.timeouts} vezes. Que calma.'),
    if (roleta && eu.bestStreak >= 8)
      Titulo('Dedo de Ouro', '${eu.bestStreak} tiros seguidos saíram como queria.'),
    if (venceu && velas == m.maxLives && m.wins[o] == 0)
      const Titulo('Corpo Fechado', 'Terminou com todas as velas acesas.'),
    if (perdeu && sobras >= 6)
      Titulo('Mão de Vaca', 'Guardou $sobras itens para uma ocasião especial. Era essa.'),
    if (perdeu && itens >= 8 && dano * 3 <= itens)
      Titulo('Fogo de Palha', '$itens itens para $dano ${dano == 1 ? 'vela' : 'velas'}. Muita fumaça.'),
    if (duvido && cumpriu == 2 && velas == 2)
      const Titulo('Dito e Feito', 'Disse e cumpriu. Duas vezes. Alguém não acreditou.'),
    if (olho && perdeu && eu.lies >= 2 && eu.stuckLies == 0)
      Titulo('Livro Aberto', 'Mentiu ${eu.lies} vezes. Nenhuma colou.'),
    if (perdeu && eu.selfBlanks >= 5)
      Titulo('Cabeça-Dura', 'Testou a sorte ${eu.selfBlanks} vezes. Ela testou de volta.'),
    if (roleta && venceu && eu.selfBlanks >= 5)
      Titulo('Santo Forte', '${eu.selfBlanks} vazios em si. Alguém reza por você.'),
    if (roleta && eu.shots >= 5 && eu.hits + errou == eu.shots)
      Titulo('Ideia Fixa', '${eu.shots} tiros, todos no mesmo alvo. Isso já é carinho.'),
    if (dano > 0 && dano == rival.damage)
      const Titulo('Taco a Taco', 'Estrago igual dos dois lados. A conta é que não.'),
    if (trouxe > 1)
      Titulo('Nó Cego', 'A corda era sua. O tiro também, $trouxe vezes.')
    else if (trouxe > 0)
      const Titulo('Nó Cego', 'Trouxe a corda e levou o tiro. A ideia foi sua.'),
    if (perdeu && teveItens && itens >= 4 && sobras == 0)
      const Titulo('Sem Eira Nem Beira', 'Terminou sem vela, sem item e sem desculpa.'),
    if (roleta && m.mode != GameMode.chaos && palpites >= 2)
      Titulo('Palpite Infeliz', 'Jurou $palpites vezes que era vazio. O cano discordou.'),
    if (emDobro >= 3) Titulo('Pague Um, Leve Dois', '$emDobro tiros, duas velas em cada. E sem cupom.'),
    // Toda noite tem
    if (olho && eu.stuckLies >= 3)
      Titulo('Cara de Pau', '${eu.stuckLies} mentiras coladas. E a madeira aqui sou eu.'),
    if (olho && venceu && eu.lies >= 3)
      Titulo('Santo do Pau Oco', 'Mentiu ${eu.lies} vezes olhando no olho. E venceu.'),
    if (duvido && rival.selfHits >= 2)
      Titulo('São Tomé', 'Só acreditou vendo. E viu ${rival.selfHits} vezes.'),
    if (duvido && cumpriu >= 3) Titulo('Fio do Bigode', 'Prometeu e cumpriu $cumpriu vezes. Sem assinar nada.'),
    if (duvido && eu.selfHits >= 2) Titulo('Boca Grande', 'A boca prometeu, o cano cobrou. ${eu.selfHits} vezes.'),
    if (duvido && pagou >= 3)
      Titulo('Pulga Atrás da Orelha', 'Duvidou na hora errada $pagou vezes. A pulga agradece.'),
    if (olho && correu >= 2) Titulo('Medo de Vento', 'Devolveu $correu vazios. Era só brisa.'),
    if (olho && perdeu && rival.stuckLies >= 2)
      Titulo('Coração Mole', 'Acreditou em ${rival.stuckLies} mentiras olhando no olho.'),
    if (olho && perdeu && eu.lies == 1)
      const Titulo('Mentirinha', 'Contou uma mentira só. Nem assim saiu barato.'),
    if (roleta && errou >= 5)
      Titulo('Tiro na Água', '$errou vazios no outro lado. Só fez vento.'),
    if (perdeu && rival.widestComeback * 2 >= m.maxLives)
      Titulo('A Faca e o Queijo', 'Esteve ${rival.widestComeback} velas à frente. Esqueceu de cortar.'),
    if (venceu && velas == 1 && m.maxLives > 1)
      const Titulo('Por um Triz', 'Venceu com uma vela só. E ela tremia.'),
    if (perdeu && m.lives[o] == 1 && m.maxLives > 1)
      const Titulo('Bateu na Trave', 'Deixou o outro lado com uma vela só. Faltou vento.'),
    if (duvido && perdeu && pagou == 2)
      const Titulo('Nem Lá Nem Cá', 'Duvidou errado e prometeu errado. Que coerência.'),
    if (roleta && eu.shots >= 4 && eu.hits * 3 >= eu.shots * 2)
      Titulo('Na Mosca', '${eu.shots} tiros, ${eu.hits} no alvo. Economia doméstica.'),
    if (dano >= 11) Titulo('Pulmão Cheio', 'Apagou $dano velas. E nem era aniversário.'),
    if (itens >= 18) Titulo('Caixa de Ferramentas', 'Usou $itens itens. Só faltou o martelo.'),
    if (eu.shots >= 18) Titulo('Dedo Mole', '${eu.shots} tiros. O dedo não pensou duas vezes.'),
    if (tiros >= 32) const Titulo('Vela de Sete Dias', 'A noite foi longa e você queimou até o fim.'),
    if (venceu && m.wins[o] == 0 && eu.widestComeback == 0)
      const Titulo('De Ponta a Ponta', 'Nunca ficou atrás. Nem por uma vela.'),
    if (venceu && eu.shots < rival.shots)
      const Titulo('Gelo no Copo', 'Venceu atirando menos. Nem suou.'),
    if (venceu && m.wins[p] >= 2 && m.wins[o] == 0)
      const Titulo('Mesa Limpa', 'Não deixou nem migalha para o outro lado.'),
    if (perdeu && m.wins[p] > 0)
      const Titulo('Osso Duro', 'Perdeu, mas levou a Mesa até a saideira.'),
    if (perdeu && m.wins[o] > 1 && m.wins[p] == 0)
      const Titulo('Vapt-Vupt', 'Duas rodadas, duas contas. Pagou à vista.'),
    if (leis > 1)
      venceu
          ? Titulo('Ficha Limpa', 'Obedeceu a $leis leis e venceu. Que exemplo.')
          : Titulo('Fora da Lei', 'Passou por $leis leis. A última não perdoou.'),
    venceu
        ? const Titulo('A Última Luz', 'Quando tudo apagou, a sua ficou.')
        : const Titulo('Nome na Caderneta', 'A conta é sua. A Mesa sabe esperar.'),
  ];
}
