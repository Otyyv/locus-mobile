import 'enums.dart';

/// Tabela `servico`: o serviço em si (ex.: "Limpeza de pele"),
/// independente de qual instituição o oferece.
class Servico {
  const Servico({
    required this.id,
    required this.nome,
    required this.categoria,
    required this.descricao,
    required this.orientacoes,
  });

  final int id;
  final String nome;
  final Categoria categoria;
  final String descricao;

  /// Orientações para o dia do atendimento (ex.: "venha sem maquiagem").
  final String orientacoes; // proposta: ainda não está no banco

  factory Servico.fromJson(Map<String, dynamic> json) => Servico(
        id: json['id_servico'] as int,
        nome: json['nome'] as String,
        categoria: Categoria.fromJson(json['categoria'] as String),
        descricao: json['descricao'] as String,
        orientacoes: json['orientacoes'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id_servico': id,
        'nome': nome,
        'categoria': categoria.json,
        'descricao': descricao,
        'orientacoes': orientacoes,
      };
}
