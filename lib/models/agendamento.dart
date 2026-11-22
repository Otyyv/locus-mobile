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
    this.codigoCheckin,
    this.dataCheckin,
  });

  final int id;
  final int idUsuario;
  final int idServicoHorario;
  final StatusAgendamento status; // o valor "falta" é proposta
  final DateTime dataSolicitacao;
  final String? observacoes;

  // proposta: ainda não está no banco
  /// Código aleatório que vai dentro do QR Code do check-in
  /// (veja docs/propostas/checkin-qrcode.md).
  final String? codigoCheckin;

  // proposta: ainda não está no banco
  /// Quando o paciente chegou na clínica (check-in). `null` = ainda não.
  final DateTime? dataCheckin;

  /// Já fez check-in?
  bool get fezCheckin => dataCheckin != null;

  // Os campos do check-in são copiados junto: mudar o status (ex.: marcar
  // "realizado") não pode apagar o horário em que o paciente chegou.
  Agendamento copyWith({StatusAgendamento? status, DateTime? dataCheckin}) =>
      Agendamento(
        id: id,
        idUsuario: idUsuario,
        idServicoHorario: idServicoHorario,
        status: status ?? this.status,
        dataSolicitacao: dataSolicitacao,
        observacoes: observacoes,
        codigoCheckin: codigoCheckin,
        dataCheckin: dataCheckin ?? this.dataCheckin,
      );

  // Os campos do check-in podem faltar no JSON (banco atual e cópias
  // offline salvas antes deles existirem): nesse caso ficam `null`.
  factory Agendamento.fromJson(Map<String, dynamic> json) => Agendamento(
    id: json['id_agendamento'] as int,
    idUsuario: json['id_usuario'] as int,
    idServicoHorario: json['id_servico_horario'] as int,
    status: StatusAgendamento.fromJson(json['status'] as String),
    dataSolicitacao: DateTime.parse(json['data_solicitacao'] as String),
    observacoes: json['observacoes'] as String?,
    codigoCheckin: json['codigo_checkin'] as String?,
    dataCheckin: json['data_checkin'] == null
        ? null
        : DateTime.parse(json['data_checkin'] as String),
  );

  Map<String, dynamic> toJson() => {
    'id_agendamento': id,
    'id_usuario': idUsuario,
    'id_servico_horario': idServicoHorario,
    'status': status.json,
    'data_solicitacao': dataSolicitacao.toIso8601String(),
    'observacoes': observacoes,
    'codigo_checkin': codigoCheckin,
    'data_checkin': dataCheckin?.toIso8601String(),
  };
}
