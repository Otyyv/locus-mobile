import 'enums.dart';

/// Tabela `profissional`: estudante ou docente supervisor que atende
/// em um serviço (`id_instituicao_servico`).
class Profissional {
  const Profissional({
    required this.id,
    required this.idInstituicaoServico,
    required this.idUsuario,
    required this.nome,
    required this.tipoVinculo,
    required this.registroProfissional,
  });

  final int id;
  final int idInstituicaoServico;

  /// Liga o profissional a um login. `null` se ele não usa o app.
  final int? idUsuario; // proposta: ainda não está no banco
  final String nome;
  final TipoVinculo tipoVinculo;

  /// Ex.: "CRP 02/12345" (docente) ou "Matrícula 202210345" (estudante).
  final String registroProfissional;

  factory Profissional.fromJson(Map<String, dynamic> json) => Profissional(
        id: json['id_profissional'] as int,
        idInstituicaoServico: json['id_instituicao_servico'] as int,
        idUsuario: json['id_usuario'] as int?,
        nome: json['nome'] as String,
        tipoVinculo: TipoVinculo.fromJson(json['tipo_vinculo'] as String),
        registroProfissional: json['registro_profissional'] as String,
      );

  Map<String, dynamic> toJson() => {
        'id_profissional': id,
        'id_instituicao_servico': idInstituicaoServico,
        'id_usuario': idUsuario,
        'nome': nome,
        'tipo_vinculo': tipoVinculo.json,
        'registro_profissional': registroProfissional,
      };
}
