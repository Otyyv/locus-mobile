import 'horario_vaga.dart';
import 'servico_oferta.dart';

/// Objeto de tela (não é tabela): o que o paciente escolheu na tela de
/// horários. É passado para as telas de confirmação e de sucesso.
class EscolhaHorario {
  const EscolhaHorario({required this.servico, required this.horario});

  final ServicoOferta servico;
  final HorarioVaga horario;
}
