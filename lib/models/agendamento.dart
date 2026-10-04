import 'enums.dart';

/// Tabela `agendamento`: o paciente (`id_usuario`) reservou um
/// `servico_horario`.
class Agendamento {
  const Agendamento({
    required this.id,
    required this.idUsuario,
    required this.idServicoHorario,
    required this.status,
    required this.dataSolicitacao,
    this.observacoes,
  });

  final int id;
  final int idUsuario;
  final int idServicoHorario;
  final StatusAgendamento status; // o valor "falta" é proposta
  final DateTime dataSolicitacao;
  final String? observacoes;

  Agendamento copyWith({StatusAgendamento? status}) => Agendamento(
        id: id,
        idUsuario: idUsuario,
        idServicoHorario: idServicoHorario,
        status: status ?? this.status,
        dataSolicitacao: dataSolicitacao,
        observacoes: observacoes,
      );

  factory Agendamento.fromJson(Map<String, dynamic> json) => Agendamento(
        id: json['id_agendamento'] as int,
        idUsuario: json['id_usuario'] as int,
        idServicoHorario: json['id_servico_horario'] as int,
        status: StatusAgendamento.fromJson(json['status'] as String),
        dataSolicitacao: DateTime.parse(json['data_solicitacao'] as String),
        observacoes: json['observacoes'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id_agendamento': id,
        'id_usuario': idUsuario,
        'id_servico_horario': idServicoHorario,
        'status': status.json,
        'data_solicitacao': dataSolicitacao.toIso8601String(),
        'observacoes': observacoes,
      };
}
