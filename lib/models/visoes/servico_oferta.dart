import 'dart:math';

import '../instituicao_servico.dart';
import '../profissional.dart';
import '../servico.dart';

/// Objeto de tela (não é tabela): um serviço ofertado com tudo o que as
/// telas de Serviços e Ficha do serviço precisam mostrar.
class ServicoOferta {
  const ServicoOferta({
    required this.servico,
    required this.oferta,
    required this.profissionais,
    required this.vagasOcupadas,
    required this.pessoasNaFila,
  });

  final Servico servico;
  final InstituicaoServico oferta;
  final List<Profissional> profissionais;

  /// Agendamentos do semestre que consomem vaga (todos menos os cancelados).
  final int vagasOcupadas;

  /// Pessoas ainda na lista de espera (aguardando ou com vaga ofertada).
  final int pessoasNaFila;

  /// Atalho: o id usado para agendar é o de `instituicao_servico`.
  int get id => oferta.id;

  int get vagasRestantes => max(0, oferta.vagasSemestre - vagasOcupadas);

  /// Há vaga livre para qualquer paciente. Se já existe fila, quem está
  /// na fila tem prioridade, então o serviço continua em "lista de espera".
  bool get temVagaLivre => vagasRestantes > 0 && pessoasNaFila == 0;
}
