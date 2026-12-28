import '../game/cellar.dart';

/// Um degrau do porão da casa: o nome, a regra que ele acrescenta às de cima, em uma frase
/// que se entende sozinha, e o que a Mesa escreve embaixo. Quem lista as regras em vigor
/// põe o silêncio (`Dica.casaSilencio`) antes de todas: ele vale em qualquer degrau.
class DegrauTexto {
  const DegrauTexto(this.nome, this.regra, this.sabor);
  final String nome, regra, sabor;
}

extension TextoDoDegrau on Cellar {
  DegrauTexto get texto => switch (this) {
    Cellar.door => const DegrauTexto('A porta', 'Na terceira batida, só um entra na frente.', 'Oito degraus. O corrimão é enfeite.'),
    Cellar.blink => const DegrauTexto('A piscada', 'O olho fecha na primeira batida.', 'Viu? Sumiu. O rosto em frente, não.'),
    Cellar.lean => const DegrauTexto('A mesa magra', 'Cada pessoa recebe um item a menos.', 'A despensa ficou lá em cima.'),
    Cellar.mirror => const DegrauTexto('O espelho', 'Pergunta sim, pergunta não, você vê o seu.', 'O pior segredo é o da gente.'),
    Cellar.mute => const DegrauTexto('A conta calada', 'Ninguém sabe quantos cheios há na arma.', 'Eu sei contar. Só não quero.'),
    Cellar.hurry => const DegrauTexto('A pressa', 'Só uma batida para pensar, e nada se refaz.', 'Quem pensa na escada tropeça.'),
    Cellar.greed => const DegrauTexto('A gula', 'Cada desencontro acende duas chamas.', 'Descer me abre o apetite.'),
    Cellar.bottom => const DegrauTexto('O fundo', 'Duas velas por pessoa, e os itens voltam.', 'Mais embaixo, só eu.'),
  };
}
