import '../../models/agendamento.dart';
import '../../models/horario_disponivel.dart';
import '../../models/instituicao_servico.dart';
import '../../models/profissional.dart';
import '../../models/servico.dart';
import '../../models/usuario.dart';
import '../../models/visoes/agendamento_detalhado.dart';

/// Converte um AgendamentoDetalhado para JSON e de volta, para salvar a
/// cópia local dos agendamentos. Reaproveita o toJson/fromJson dos models,
/// sem alterá-los.
Map<String, dynamic> agendamentoDetalhadoParaJson(AgendamentoDetalhado a) => {
  'agendamento': a.agendamento.toJson(),
  'horario': a.horario.toJson(),
  'servico': a.servico.toJson(),
  'oferta': a.oferta.toJson(),
  'profissional': a.profissional?.toJson(),
  'paciente': a.paciente.toJson(),
};

AgendamentoDetalhado agendamentoDetalhadoDeJson(Map<String, dynamic> json) {
  final profissional = json['profissional'] as Map<String, dynamic>?;
  return AgendamentoDetalhado(
    agendamento: Agendamento.fromJson(
      json['agendamento'] as Map<String, dynamic>,
    ),
    horario: HorarioDisponivel.fromJson(
      json['horario'] as Map<String, dynamic>,
    ),
    servico: Servico.fromJson(json['servico'] as Map<String, dynamic>),
    oferta: InstituicaoServico.fromJson(json['oferta'] as Map<String, dynamic>),
    profissional: profissional == null
        ? null
        : Profissional.fromJson(profissional),
    paciente: Usuario.fromJson(json['paciente'] as Map<String, dynamic>),
  );
}
