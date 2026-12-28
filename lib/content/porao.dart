import '../game/cellar.dart';

/// Um degrau do porão da casa: o nome, a regra nova que ele acrescenta às de cima, em
/// uma frase, e o que a Mesa escreve embaixo, na placa.
class DegrauTexto {
  const DegrauTexto(this.nome, this.regra, this.sabor);
  final String nome, regra, sabor;
}

extension TextoDoDegrau on Cellar {
  DegrauTexto get texto => switch (this) {
    Cellar.door => const DegrauTexto('A porta', 'Como na carta: olhar, e mais nada.', 'Daqui para baixo não tem corrimão.'),
    Cellar.blink => const DegrauTexto('A piscada', 'A janela fecha na primeira batida.', 'Olhem depressa. E depois, olhem.'),
    Cellar.lean => const DegrauTexto('A mesa magra', 'Vem um item a menos para cada lado.', 'A casa também passa necessidade.'),
    Cellar.mirror => const DegrauTexto('O espelho', 'Uma pergunta sim, uma não, você vê o seu.', 'Agora quem adivinha é a outra ponta.'),
    Cellar.mute => const DegrauTexto('A conta calada', 'Ninguém diz quantos são cheios.', 'Contem com a sorte. Eu conto com vocês.'),
    Cellar.hurry => const DegrauTexto('A pressa', 'Uma batida para pensar. Não há segunda chance.', 'Quem pensa muito fica.'),
    Cellar.greed => const DegrauTexto('A gula', 'Cada desencontro acende duas chamas.', 'Peguei gosto.'),
    Cellar.bottom => const DegrauTexto('O fundo', 'Duas velas para cada lado.', 'Ninguém voltou daqui para contar.'),
  };
}
