import 'enums.dart';

/// Tabela `servico_horario`: liga um serviço ofertado a um horário.
/// É o "slot" que o paciente reserva. Gera no máximo UM agendamento.
class ServicoHorario {
  const ServicoHorario({
    required this.id,
    required this.idInstituicaoServico,
    required this.idHorario,
    required this.idProfissional,
    required this.status,
  });

  final int id;
  final int idInstituicaoServico;
  final int idHorario;

  /// Profissional que vai atender (opcional).
  final int? idProfissional;
  final StatusServicoHorario status;

  ServicoHorario copyWith({StatusServicoHorario? status}) => ServicoHorario(
        id: id,
        idInstituicaoServico: idInstituicaoServico,
        idHorario: idHorario,
        idProfissional: idProfissional,
        status: status ?? this.status,
      );

  factory ServicoHorario.fromJson(Map<String, dynamic> json) => ServicoHorario(
        id: json['id_servico_horario'] as int,
        idInstituicaoServico: json['id_instituicao_servico'] as int,
        idHorario: json['id_horario'] as int,
        idProfissional: json['id_profissional'] as int?,
        status: StatusServicoHorario.fromJson(json['status'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id_servico_horario': id,
        'id_instituicao_servico': idInstituicaoServico,
        'id_horario': idHorario,
        'id_profissional': idProfissional,
        'status': status.json,
      };
}
