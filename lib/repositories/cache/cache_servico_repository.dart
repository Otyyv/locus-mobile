import 'dart:convert';

import '../../models/instituicao.dart';
import '../../models/profissional.dart';
import '../../models/visoes/horario_vaga.dart';
import '../../models/visoes/servico_oferta.dart';
import '../servico_repository.dart';
import 'armazenamento_local.dart';
import 'servico_oferta_codec.dart';

/// Fonte de dados que pode estar servindo uma cópia local.
abstract interface class FonteComCopiaLocal {
  /// Data da cópia local em uso. `null` quando os dados são atuais.
  DateTime? get copiaLocalDesde;
}

/// Parte 2 (modo offline): envolve qualquer ServicoRepository (mock hoje,
/// HTTP depois) e guarda no celular a última lista de serviços recebida.
///
/// - Com conexão: devolve os dados da origem e atualiza a cópia.
/// - Sem conexão: devolve a cópia salva e informa a data dela.
/// - Horários e ações do prestador continuam exigindo conexão, porque
///   uma vaga só pode ser confirmada pelo servidor.
class CacheServicoRepository implements ServicoRepository, FonteComCopiaLocal {
  CacheServicoRepository(this._origem, this._armazenamento);

  static const chave = 'cache_servicos_v1';
  static const chaveInstituicao = 'cache_instituicao_v1';

  final ServicoRepository _origem;
  final ArmazenamentoLocal _armazenamento;
  DateTime? _copiaLocalDesde;

  @override
  DateTime? get copiaLocalDesde => _copiaLocalDesde;

  @override
  Future<List<ServicoOferta>> listarServicos() async {
    try {
      final servicos = await _origem.listarServicos();
      _copiaLocalDesde = null;
      await _salvar(servicos);
      return servicos;
    } on Exception {
      final copia = await _lerCopia();
      if (copia == null) rethrow;
      _copiaLocalDesde = copia.salvoEm;
      return copia.servicos;
    }
  }

  @override
  Future<ServicoOferta> buscarServico(int idInstituicaoServico) async {
    try {
      return await _origem.buscarServico(idInstituicaoServico);
    } on Exception {
      final copia = await _lerCopia();
      if (copia != null) {
        for (final s in copia.servicos) {
          if (s.id == idInstituicaoServico) return s;
        }
      }
      rethrow;
    }
  }

  /// Dados da clínica (nome, endereço): usados na ficha do serviço e no
  /// evento de calendário. Também ficam salvos para funcionar sem conexão.
  @override
  Future<Instituicao> buscarInstituicao() async {
    try {
      final instituicao = await _origem.buscarInstituicao();
      try {
        await _armazenamento.gravar(
          chaveInstituicao,
          jsonEncode(instituicao.toJson()),
        );
      } on Exception {
        // Falhar ao salvar a cópia não pode impedir o uso do app.
      }
      return instituicao;
    } on Exception {
      try {
        final texto = await _armazenamento.ler(chaveInstituicao);
        if (texto != null) {
          return Instituicao.fromJson(jsonDecode(texto) as Map<String, dynamic>);
        }
      } on Object {
        // Cópia corrompida: segue para o erro original.
      }
      rethrow;
    }
  }

  // Demais operações: sempre na origem.

  @override
  Future<List<HorarioVaga>> listarHorarios(int idInstituicaoServico) =>
      _origem.listarHorarios(idInstituicaoServico);

  @override
  Future<Profissional> buscarProfissionalDoUsuario(int idUsuario) =>
      _origem.buscarProfissionalDoUsuario(idUsuario);

  @override
  Future<void> abrirHorario(int idServicoHorario) =>
      _origem.abrirHorario(idServicoHorario);

  @override
  Future<void> fecharHorario(int idServicoHorario) =>
      _origem.fecharHorario(idServicoHorario);

  Future<void> _salvar(List<ServicoOferta> servicos) async {
    try {
      final conteudo = jsonEncode({
        'salvo_em': DateTime.now().toIso8601String(),
        'servicos': [for (final s in servicos) servicoOfertaParaJson(s)],
      });
      await _armazenamento.gravar(chave, conteudo);
    } on Exception {
      // Falhar ao salvar a cópia não pode impedir o uso do app.
    }
  }

  Future<({DateTime salvoEm, List<ServicoOferta> servicos})?>
  _lerCopia() async {
    try {
      final texto = await _armazenamento.ler(chave);
      if (texto == null) return null;
      final json = jsonDecode(texto) as Map<String, dynamic>;
      return (
        salvoEm: DateTime.parse(json['salvo_em'] as String),
        servicos: [
          for (final s in json['servicos'] as List)
            servicoOfertaDeJson(s as Map<String, dynamic>),
        ],
      );
    } on Object {
      // Cópia corrompida ou de formato antigo: tratamos como inexistente.
      return null;
    }
  }
}
