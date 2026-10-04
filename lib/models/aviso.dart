import 'enums.dart';

// proposta: ainda não está no banco (entidade inteira)
/// Tabela `aviso`: notificação exibida dentro do app (substitui as
/// mensagens que hoje são enviadas por WhatsApp).
class Aviso {
  const Aviso({
    required this.id,
    required this.idUsuario,
    required this.tipo,
    required this.mensagem,
    required this.lido,
    required this.dataCriacao,
  });

  final int id;
  final int idUsuario;
  final TipoAviso tipo;
  final String mensagem;
  final bool lido;
  final DateTime dataCriacao;

  Aviso copyWith({bool? lido}) => Aviso(
        id: id,
        idUsuario: idUsuario,
        tipo: tipo,
        mensagem: mensagem,
        lido: lido ?? this.lido,
        dataCriacao: dataCriacao,
      );

  factory Aviso.fromJson(Map<String, dynamic> json) => Aviso(
        id: json['id_aviso'] as int,
        idUsuario: json['id_usuario'] as int,
        tipo: TipoAviso.fromJson(json['tipo'] as String),
        mensagem: json['mensagem'] as String,
        lido: json['lido'] as bool,
        dataCriacao: DateTime.parse(json['data_criacao'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id_aviso': id,
        'id_usuario': idUsuario,
        'tipo': tipo.json,
        'mensagem': mensagem,
        'lido': lido,
        'data_criacao': dataCriacao.toIso8601String(),
      };
}
