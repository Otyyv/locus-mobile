/// Ação feita sem conexão, guardada para ser enviada quando a internet
/// voltar (fila de operações pendentes do modo offline).
enum TipoOperacao {
  confirmarPresenca('confirmar presença'),
  cancelar('cancelar');

  const TipoOperacao(this.descricao);

  /// Texto usado nas mensagens ("Não foi possível cancelar ...").
  final String descricao;
}

class OperacaoPendente {
  const OperacaoPendente({
    required this.idAgendamento,
    required this.tipo,
    required this.criadaEm,
  });

  final int idAgendamento;
  final TipoOperacao tipo;
  final DateTime criadaEm;

  factory OperacaoPendente.fromJson(Map<String, dynamic> json) =>
      OperacaoPendente(
        idAgendamento: json['id_agendamento'] as int,
        tipo: TipoOperacao.values.byName(json['tipo'] as String),
        criadaEm: DateTime.parse(json['criada_em'] as String),
      );

  Map<String, dynamic> toJson() => {
    'id_agendamento': idAgendamento,
    'tipo': tipo.name,
    'criada_em': criadaEm.toIso8601String(),
  };
}
