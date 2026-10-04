import 'enums.dart';

/// Tabela `instituicao_servico`: um serviço ofertado por uma instituição,
/// com custo, público e limite de vagas. É a "oferta" que o paciente agenda.
class InstituicaoServico {
  const InstituicaoServico({
    required this.id,
    required this.idInstituicao,
    required this.idServico,
    required this.tipoCusto,
    required this.valor,
    required this.publicoAtendido,
    required this.formaContato,
    required this.vagasSemestre,
  });

  final int id;
  final int idInstituicao;
  final int idServico;
  final TipoCusto tipoCusto;

  /// Valor em reais. `null` quando o serviço é gratuito.
  final double? valor;
  final String publicoAtendido;
  final String formaContato;

  /// Limite de agendamentos no semestre.
  final int vagasSemestre; // proposta: ainda não está no banco

  factory InstituicaoServico.fromJson(Map<String, dynamic> json) =>
      InstituicaoServico(
        id: json['id_instituicao_servico'] as int,
        idInstituicao: json['id_instituicao'] as int,
        idServico: json['id_servico'] as int,
        tipoCusto: TipoCusto.fromJson(json['tipo_custo'] as String),
        valor: (json['valor'] as num?)?.toDouble(),
        publicoAtendido: json['publico_atendido'] as String,
        formaContato: json['forma_contato'] as String,
        vagasSemestre: json['vagas_semestre'] as int,
      );

  Map<String, dynamic> toJson() => {
        'id_instituicao_servico': id,
        'id_instituicao': idInstituicao,
        'id_servico': idServico,
        'tipo_custo': tipoCusto.json,
        'valor': valor,
        'publico_atendido': publicoAtendido,
        'forma_contato': formaContato,
        'vagas_semestre': vagasSemestre,
      };
}
