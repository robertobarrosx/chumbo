/// Os apelidos que a Mesa dá no fim de uma partida (`fim.dart`), como coleção: cada um que
/// alguém ganha pela primeira vez neste aparelho vira uma tacha de latão na coronha.
library;

import 'fim.dart';

/// De quando em quando sai cada um. É também o que a Caderneta conta dos que faltam.
enum Raridade {
  comum('Toda noite tem'),
  medio('De vez em quando'),
  raro('Uma vez na vida'),

  /// Dados aos dois de uma vez, em A Casa Joga. Só aparecem para quem já tem a mesa.
  dupla('Da dupla, contra a casa');

  final String nome;
  const Raridade(this.nome);
}

/// Todos, na ordem em que `titulosPara` os procura dentro de cada raridade.
const apelidos = <Raridade, List<String>>{
  Raridade.comum: [
    'Cara de Pau', 'Santo do Pau Oco', 'São Tomé', 'Fio do Bigode', 'Boca Grande', 'Pulga Atrás da Orelha',
    'Medo de Vento', 'Coração Mole', 'Mentirinha', 'Tiro na Água', 'A Faca e o Queijo', 'Por um Triz',
    'Bateu na Trave', 'Nem Lá Nem Cá', 'Na Mosca', 'Pulmão Cheio', 'Caixa de Ferramentas', 'Dedo Mole',
    'Vela de Sete Dias', 'De Ponta a Ponta', 'Gelo no Copo', 'Mesa Limpa', 'Osso Duro', 'Vapt-Vupt',
    'Ficha Limpa', 'Fora da Lei', 'A Última Luz', 'Nome na Caderneta',
  ],
  Raridade.medio: [
    'Por um Sopro', 'Palito Premiado', 'Bolso Furado', 'Dedo-Duro', 'Bumerangue', 'Gambiarra',
    'Visita de Médico', 'Ganhou, Não Levou', 'Deu Zebra', 'Vara Verde', 'Braço de Ferro', 'Dedo Podre',
    'Corda Bamba', 'Pavio Molhado', 'Dedo de Ouro', 'Corpo Fechado', 'Mão de Vaca', 'Fogo de Palha',
    'Dito e Feito', 'Livro Aberto', 'Cabeça-Dura', 'Santo Forte', 'Ideia Fixa', 'Taco a Taco', 'Nó Cego',
    'Sem Eira Nem Beira', 'Palpite Infeliz', 'Pague Um, Leve Dois',
  ],
  Raridade.raro: [
    'Mãos Limpas', 'Devagar com o Andor', 'Boca de Siri', 'Palavra de Honra', 'Serra Pelada', 'Duas Caras',
    'Dor de Cabeça', 'Sem Mandado', 'Ficha Suja', 'Disco Arranhado', 'Pé-Frio', 'Dentista de Feira',
    'Cabra-Cega', 'Olho Mágico', 'Virou a Mesa', 'Boa-Fé', 'Relógio Suíço', 'Casca Grossa', 'Língua Solta',
    // da dupla também, e os mais raros de todos: só no último degrau
    'Fundo do Poço', 'Viraram a Noite',
  ],
  Raridade.dupla: [
    'Olho de Gato', 'Mão na Consciência', 'Nem um Pio', 'Nunca Se Viram', 'Unha e Carne', 'Costas Largas',
    'Gangorra', 'Dois Bicudos', 'Você Primeiro', 'Meia Palavra Basta',
  ],
};

/// Quantos existem: a coronha tem lugar para todos.
final totalDeApelidos = apelidos.values.fold(0, (n, l) => n + l.length);

/// Com quantas tachas cada desenho da coronha se fecha.
const desenhos = {'sol': 16, 'estrela': 27, 'losango': 36, 'beirada': 82, 'porao': 86, 'tudo': 87};

/// Os de quem apagou a última chama do fundo: enquanto ninguém levou nenhum, este aparelho
/// ainda não viu o dia nascer.
const doSol = ['Fundo do Poço', 'Viraram a Noite'];

Raridade? raridadeDe(String apelido) => apelidos.entries.where((e) => e.value.contains(apelido)).firstOrNull?.key;

/// O que a Mesa diz entre [todos] os que cabem, do mais raro ao mais comum: um que ela
/// nunca deu aqui, para não se repetir. Só o que é uma vez na vida passa na frente.
Titulo escolheApelido(List<Titulo> todos, bool Function(String nome) jaDeu) {
  final melhor = todos.first;
  return raridadeDe(melhor.nome) == Raridade.raro ? melhor : todos.firstWhere((t) => !jaDeu(t.nome), orElse: () => melhor);
}
