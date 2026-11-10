import 'dart:convert';

import '../../models/agendamento.dart';
import '../../models/visoes/agendamento_detalhado.dart';
import '../agendamento_repository.dart';
import 'agendamento_detalhado_codec.dart';
import 'armazenamento_local.dart';
import 'cache_servico_repository.dart';

/// Parte 3 (modo offline): envolve qualquer AgendamentoRepository (mock
/// hoje, HTTPS depois) e guarda no celular a última lista de agendamentos
/// de cada paciente. Mesmo modelo do CacheServicoRepository (Parte 2).
///
/// - Com conexão: devolve os dados da origem e atualiza a cópia.
/// - Sem conexão: devolve a cópia salva e informa a data dela.
/// - Agendar, confirmar presença e cancelar continuam exigindo conexão,
///   porque só o servidor pode garantir a vaga e o prazo.
///
/// A cópia tem dados pessoais de saúde, então deve ser guardada em um
/// armazenamento criptografado (ArmazenamentoLocalSeguro).
class CacheAgendamentoRepository
    implements AgendamentoRepository, FonteComCopiaLocal {
  CacheAgendamentoRepository(
    this._origem,
    this._armazenamento, {
    DateTime Function()? relogio,
  }) : _agora = relogio ?? DateTime.now;

  /// Uma cópia por paciente: quem entra depois no mesmo aparelho não vê
  /// os agendamentos de outra pessoa.
  static String chave(int idUsuario) => 'cache_agendamentos_v1_$idUsuario';

  final AgendamentoRepository _origem;
  final ArmazenamentoLocal _armazenamento;
  final DateTime Function() _agora;
  DateTime? _copiaLocalDesde;

  @override
  DateTime? get copiaLocalDesde => _copiaLocalDesde;

  @override
  Future<List<AgendamentoDetalhado>> listarDoPaciente(int idUsuario) async {
    try {
      final agendamentos = await _origem.listarDoPaciente(idUsuario);
      _copiaLocalDesde = null;
      await _salvar(idUsuario, agendamentos);
      return agendamentos;
    } on Exception {
      final copia = await _lerCopia(idUsuario);
      if (copia == null) rethrow;
      _copiaLocalDesde = copia.salvoEm;
      return copia.agendamentos;
    }
  }

  // Demais operações: sempre na origem.

  @override
  Future<Agendamento> agendar({
    required int idUsuario,
    required int idServicoHorario,
    String? observacoes,
  }) => _origem.agendar(
    idUsuario: idUsuario,
    idServicoHorario: idServicoHorario,
    observacoes: observacoes,
  );

  @override
  Future<List<AgendamentoDetalhado>> listarDoServicoNoDia(
    int idInstituicaoServico,
    DateTime dia,
  ) => _origem.listarDoServicoNoDia(idInstituicaoServico, dia);

  @override
  Future<AgendamentoDetalhado> buscar(int idAgendamento) =>
      _origem.buscar(idAgendamento);

  @override
  Future<void> confirmarPresenca(int idAgendamento) =>
      _origem.confirmarPresenca(idAgendamento);

  @override
  Future<void> cancelar(int idAgendamento) => _origem.cancelar(idAgendamento);

  @override
  Future<void> marcarRealizado(int idAgendamento) =>
      _origem.marcarRealizado(idAgendamento);

  @override
  Future<void> marcarFalta(int idAgendamento) =>
      _origem.marcarFalta(idAgendamento);

  Future<void> _salvar(
    int idUsuario,
    List<AgendamentoDetalhado> agendamentos,
  ) async {
    try {
      final conteudo = jsonEncode({
        'salvo_em': _agora().toIso8601String(),
        'agendamentos': [
          for (final a in agendamentos) agendamentoDetalhadoParaJson(a),
        ],
      });
      await _armazenamento.gravar(chave(idUsuario), conteudo);
    } on Exception {
      // Falhar ao salvar a cópia não pode impedir o uso do app.
    }
  }

  Future<({DateTime salvoEm, List<AgendamentoDetalhado> agendamentos})?>
  _lerCopia(int idUsuario) async {
    try {
      final texto = await _armazenamento.ler(chave(idUsuario));
      if (texto == null) return null;
      final json = jsonDecode(texto) as Map<String, dynamic>;
      return (
        salvoEm: DateTime.parse(json['salvo_em'] as String),
        agendamentos: [
          for (final a in json['agendamentos'] as List)
            agendamentoDetalhadoDeJson(a as Map<String, dynamic>),
        ],
      );
    } on Object {
      // Cópia corrompida ou de formato antigo: tratamos como inexistente.
      return null;
    }
  }
}
