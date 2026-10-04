import '../../utils/regras_negocio.dart';
import '../agendamento.dart';
import '../enums.dart';
import '../horario_disponivel.dart';
import '../instituicao_servico.dart';
import '../profissional.dart';
import '../servico.dart';
import '../usuario.dart';

/// Objeto de tela (não é tabela): um agendamento com os dados relacionados
/// (serviço, horário, profissional e paciente) já "juntados".
class AgendamentoDetalhado {
  const AgendamentoDetalhado({
    required this.agendamento,
    required this.horario,
    required this.servico,
    required this.oferta,
    required this.profissional,
    required this.paciente,
  });

  final Agendamento agendamento;
  final HorarioDisponivel horario;
  final Servico servico;
  final InstituicaoServico oferta;
  final Profissional? profissional;
  final Usuario paciente;

  int get id => agendamento.id;
  StatusAgendamento get status => agendamento.status;
  DateTime get inicio => horario.inicio;

  /// Ainda vai acontecer (para separar "Próximos" de "Anteriores").
  bool get isFuturo => status.isAtivo && inicio.isAfter(DateTime.now());

  // As regras ficam em RegrasNegocio; aqui só aplicamos ao "agora".
  bool get podeCancelar =>
      RegrasNegocio.podeCancelar(status, inicio, DateTime.now());
  bool get podeConfirmarPresenca =>
      RegrasNegocio.podeConfirmarPresenca(status, inicio, DateTime.now());
  bool get podeRegistrarAtendimento =>
      RegrasNegocio.podeRegistrarAtendimento(status, inicio, DateTime.now());
}
