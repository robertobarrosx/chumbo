import '../game/rules.dart';

class TextoItem {
  const TextoItem(this.nome, this.efeito, this.sabor, {String? naSorte, this._dito}) : efeitoNaSorte = naSorte ?? efeito;

  final String nome;

  /// Como a Mesa chama o item no meio de uma frase.
  String get dito => _dito ?? nome.toLowerCase();
  final String? _dito;

  /// O que faz, sem poesia. Tem de bater com `Match.use`.
  final String efeito;

  /// O que o cartão diz no lugar de [efeito] quando as disputas estão na sorte
  /// (`Rotulo.naSorte`). Só muda na Corda, na Venda e no Relógio.
  final String efeitoNaSorte;

  /// Uma linha da Mesa, só pelo gosto.
  final String sabor;
}

/// `Item.saw.texto.nome`
extension TextoDoItem on Item {
  TextoItem get texto => textosItem[this]!;
}

const textosItem = <Item, TextoItem>{
  Item.magnifier: TextoItem(
    'Lupa',
    'Mostra só a você o cartucho que está no cano.',
    'De perto, todo mundo é culpado.',
  ),
  Item.aspirin: TextoItem(
    'Aspirine',
    'Reacende uma das suas velas.',
    'Para dor de cabeça, de cotovelo e de chumbo.',
  ),
  Item.pliers: TextoItem(
    'Alicate',
    'Joga fora o cartucho do cano. Todo mundo vê qual era.',
    'Já arrancou prego, dente e confissão.',
  ),
  Item.saw: TextoItem(
    'Serra',
    'O próximo tiro, se for cheio, apaga duas velas.',
    'Menos cano, menos conversa.',
  ),
  Item.cuffs: TextoItem(
    'Algemas',
    'O outro lado perde a próxima vez.',
    'A chave se perdeu em 1962. Ninguém procurou.',
  ),
  Item.coin: TextoItem(
    'Moeda',
    'Inverte o cartucho do cano: cheio vira vazio e vice-versa.',
    'Pagou a passagem de alguém que não chegou.',
  ),
  Item.sticks: TextoItem(
    'Palitinho',
    'Par ou ímpar. Deu par, leve um item do outro lado.',
    'Na caixa diz quarenta. Até a caixa mente.',
  ),
  Item.rope: TextoItem(
    'Corda',
    'Cabo de guerra no toque. A arma atira em quem perde.',
    'Arrebenta do lado mais fraco. Descubram qual.',
    naSorte: 'A arma gira e dispara. Pende um pouco para o outro lado.',
  ),
  Item.blindfold: TextoItem(
    'Venda',
    'O outro lado tapa os olhos. Você vê os próximos $blindfoldShells cartuchos.',
    'Era pano de prato. Já viu de tudo.',
    naSorte: 'O outro lado não olha. Você vê os próximos $blindfoldShells cartuchos.',
  ),
  Item.vest: TextoItem(
    'Colete caseiro',
    'O próximo tiro em você não apaga vela. Vazio também gasta.',
    'Couro bom e uma tampa de fogão no peito.',
    dito: 'colete',
  ),
  Item.watch: TextoItem(
    'Relógio',
    'Sete segundos de cabeça. Quem erra mais perde a próxima vez.',
    'Sem ponteiros, ninguém chega tarde.',
    naSorte: 'A casa sorteia quem perde a próxima vez.',
  ),
};

/// Por que [item] não pode ser usado agora, ou null quando pode. [roubado]:
/// está na bandeja do outro lado. [nome]: de quem está na vez, quando quem lê é
/// a outra pessoa, porque na Casa Joga valem as duas bandejas.
///
/// Quem manda é [Match.blocked], e quase todo motivo já sai de lá com a voz da
/// casa. Aqui ficam os que a casa diz de outro jeito.
String? impedimento(Match m, Item item, {bool roubado = false, String? nome}) {
  final motivo = m.blocked(item, stolen: roubado);
  return (nome == null ? null : motivoDeOutro[motivo]?.replaceFirst('{nome}', nome)) ?? vozDoMotivo[motivo] ?? motivo;
}

const vozDoMotivo = <String, String>{
  'Suas velas já estão acesas': 'Suas velas já estão todas acesas',
  'Rival já está nas algemas': 'O outro lado já está nas algemas',
  'Rival acabou de se soltar': 'O outro lado acabou de se soltar',
};

/// Os mesmos motivos, lidos do outro lado da mesa.
const motivoDeOutro = <String, String>{
  'Suas velas já estão acesas': 'As velas de {nome} já estão acesas',
  'Você já está de colete': '{nome} já está de colete',
};
