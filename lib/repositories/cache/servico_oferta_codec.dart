import '../../models/instituicao_servico.dart';
import '../../models/profissional.dart';
import '../../models/servico.dart';
import '../../models/visoes/servico_oferta.dart';

/// Converte um ServicoOferta para JSON e de volta, para salvar a cópia
/// local do catálogo. Reaproveita o toJson/fromJson dos models, sem
/// alterá-los.
Map<String, dynamic> servicoOfertaParaJson(ServicoOferta s) => {
  'servico': s.servico.toJson(),
  'oferta': s.oferta.toJson(),
  'profissionais': [for (final p in s.profissionais) p.toJson()],
  'vagas_ocupadas': s.vagasOcupadas,
  'pessoas_na_fila': s.pessoasNaFila,
};

ServicoOferta servicoOfertaDeJson(Map<String, dynamic> json) => ServicoOferta(
  servico: Servico.fromJson(json['servico'] as Map<String, dynamic>),
  oferta: InstituicaoServico.fromJson(json['oferta'] as Map<String, dynamic>),
  profissionais: [
    for (final p in json['profissionais'] as List)
      Profissional.fromJson(p as Map<String, dynamic>),
  ],
  vagasOcupadas: json['vagas_ocupadas'] as int,
  pessoasNaFila: json['pessoas_na_fila'] as int,
);
