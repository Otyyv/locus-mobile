import '../enums.dart';
import '../horario_disponivel.dart';
import '../profissional.dart';
import '../servico_horario.dart';

/// Objeto de tela (não é tabela): um slot de atendimento de um serviço
/// (ServicoHorario + HorarioDisponivel + profissional).
class HorarioVaga {
  const HorarioVaga({
    required this.servicoHorario,
    required this.horario,
    required this.profissional,
  });

  final ServicoHorario servicoHorario;
  final HorarioDisponivel horario;
  final Profissional? profissional;

  int get id => servicoHorario.id;
  StatusServicoHorario get status => servicoHorario.status;
  DateTime get inicio => horario.inicio;

  /// Pode ser escolhido pelo paciente: está disponível e ainda não passou.
  bool get livre =>
      status == StatusServicoHorario.disponivel &&
      inicio.isAfter(DateTime.now());
}
