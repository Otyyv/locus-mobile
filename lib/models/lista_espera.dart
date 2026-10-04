import 'enums.dart';

// proposta: ainda não está no banco (entidade inteira)
/// Tabela `lista_espera`: paciente aguardando vaga em um serviço.
/// A ordem da fila é definida por `data_entrada`.
class ListaEspera {
  const ListaEspera({
    required this.id,
    required this.idUsuario,
    required this.idInstituicaoServico,
    required this.dataEntrada,
    required this.status,
  });

  final int id;
  final int idUsuario;
  final int idInstituicaoServico;
  final DateTime dataEntrada;
  final StatusListaEspera status;

  ListaEspera copyWith({StatusListaEspera? status}) => ListaEspera(
        id: id,
        idUsuario: idUsuario,
        idInstituicaoServico: idInstituicaoServico,
        dataEntrada: dataEntrada,
        status: status ?? this.status,
      );

  factory ListaEspera.fromJson(Map<String, dynamic> json) => ListaEspera(
        id: json['id_lista_espera'] as int,
        idUsuario: json['id_usuario'] as int,
        idInstituicaoServico: json['id_instituicao_servico'] as int,
        dataEntrada: DateTime.parse(json['data_entrada'] as String),
        status: StatusListaEspera.fromJson(json['status'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id_lista_espera': id,
        'id_usuario': idUsuario,
        'id_instituicao_servico': idInstituicaoServico,
        'data_entrada': dataEntrada.toIso8601String(),
        'status': status.json,
      };
}
