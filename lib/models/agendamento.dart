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
    this.dataChegada,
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

  /// Quando o paciente avisou pelo app que chegou à clínica ("Cheguei").
  /// O check-in só fica confirmado quando o prestador lê o QR
  /// ([dataCheckin]). `null` = ainda não avisou.
  final DateTime? dataChegada;

  /// Já fez check-in?
  bool get fezCheckin => dataCheckin != null;

  /// Já avisou que chegou?
  bool get avisouChegada => dataChegada != null;

  // Os campos do check-in são copiados junto: mudar o status (ex.: marcar
  // "realizado") não pode apagar o horário em que o paciente chegou.
  Agendamento copyWith({
    StatusAgendamento? status,
    DateTime? dataCheckin,
    DateTime? dataChegada,
  }) => Agendamento(
    id: id,
    idUsuario: idUsuario,
    idServicoHorario: idServicoHorario,
    status: status ?? this.status,
    dataSolicitacao: dataSolicitacao,
    observacoes: observacoes,
    codigoCheckin: codigoCheckin,
    dataCheckin: dataCheckin ?? this.dataCheckin,
    dataChegada: dataChegada ?? this.dataChegada,
  );

  // Os campos do check-in podem faltar no JSON (banco atual e cópias
  // offline salvas antes deles existirem): nesse caso ficam `null`.
  factory Agendamento.fromJson(Map<String, dynamic> json) => Agendamento(
    id: json['id_agendamento'] as int,
    idUsuario: json['id_usuario'] as int,
    idServicoHorario: json['id_servico_horario'] as int,
    status: StatusAgendamento.fromJson(json['status'] as String),
    // No Supabase é `timestamptz` e chega em UTC: converte para a hora do
    // celular, senão um pedido feito depois das 21h em Recife aparece com
    // a data do dia seguinte.
    dataSolicitacao: DateTime.parse(json['data_solicitacao'] as String)
        .toLocal(),
    observacoes: json['observacoes'] as String?,
    codigoCheckin: json['codigo_checkin'] as String?,
    dataCheckin: json['data_checkin'] == null
        ? null
        : DateTime.parse(json['data_checkin'] as String),
    dataChegada: json['data_chegada'] == null
        ? null
        : DateTime.parse(json['data_chegada'] as String),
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
    'data_chegada': dataChegada?.toIso8601String(),
  };
}
