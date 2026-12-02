import 'dart:convert';

import '../../models/agendamento.dart';
import '../../models/enums.dart';
import '../../models/visoes/agendamento_detalhado.dart';
import '../../utils/formatadores.dart';
import '../../utils/regras_negocio.dart';
import '../agendamento_repository.dart';
import '../repository_exception.dart';
import 'agendamento_detalhado_codec.dart';
import 'armazenamento_local.dart';
import 'cache_servico_repository.dart';
import 'operacao_pendente.dart';
import 'sem_conexao_exception.dart';

/// Fonte de dados com fila de ações feitas sem conexão.
abstract interface class FonteComFilaOffline {
  /// Quantas ações esperam a conexão voltar.
  int get operacoesPendentes;

  /// A última ação (confirmar ou cancelar) foi guardada na fila?
  bool get ultimaAcaoFoiParaFila;

  /// Mensagens das ações da fila que o servidor recusou ao sincronizar.
  /// Devolve e limpa a lista.
  List<String> retirarFalhasSincronizacao();
}

/// Parte 3 (modo offline): envolve qualquer AgendamentoRepository (mock
/// hoje, HTTPS depois). Mesmo modelo do CacheServicoRepository (Parte 2).
///
/// - Com conexão: devolve os dados da origem e atualiza a cópia.
/// - Sem conexão: devolve a cópia salva e informa a data dela.
/// - Confirmar presença e cancelar sem conexão: a ação vai para uma fila,
///   a cópia já mostra o novo status, e a fila é enviada na próxima vez
///   que a conexão voltar. Se o servidor recusar (ex.: prazo vencido), a
///   pessoa é avisada.
/// - Agendar continua exigindo conexão: só o servidor garante a vaga.
///
/// A cópia e a fila têm dados pessoais de saúde, então devem ficar em um
/// armazenamento criptografado (ArmazenamentoLocalSeguro).
class CacheAgendamentoRepository
    implements AgendamentoRepository, FonteComCopiaLocal, FonteComFilaOffline {
  CacheAgendamentoRepository(
    this._origem,
    this._armazenamento, {
    DateTime Function()? relogio,
  }) : _agora = relogio ?? DateTime.now;

  /// Uma cópia e uma fila por paciente: quem entra depois no mesmo
  /// aparelho não vê os dados de outra pessoa.
  static String chave(int idUsuario) => 'cache_agendamentos_v1_$idUsuario';
  static String chaveFila(int idUsuario) => 'fila_agendamentos_v1_$idUsuario';

  final AgendamentoRepository _origem;
  final ArmazenamentoLocal _armazenamento;
  final DateTime Function() _agora;

  DateTime? _copiaLocalDesde;
  int? _usuarioAtual;
  int _pendentes = 0;
  bool _ultimaFoiParaFila = false;
  final List<String> _falhas = [];

  @override
  DateTime? get copiaLocalDesde => _copiaLocalDesde;

  @override
  int get operacoesPendentes => _pendentes;

  @override
  bool get ultimaAcaoFoiParaFila => _ultimaFoiParaFila;

  @override
  List<String> retirarFalhasSincronizacao() {
    final falhas = List<String>.of(_falhas);
    _falhas.clear();
    return falhas;
  }

  @override
  Future<List<AgendamentoDetalhado>> listarDoPaciente(int idUsuario) async {
    _usuarioAtual = idUsuario;
    try {
      // Antes de buscar a lista, envia o que ficou na fila.
      await _sincronizar(idUsuario);
      final agendamentos = await _origem.listarDoPaciente(idUsuario);
      _copiaLocalDesde = null;
      await _salvar(idUsuario, agendamentos);
      return agendamentos;
    } on Exception {
      final copia = await _lerCopia(idUsuario);
      if (copia == null) rethrow;
      _copiaLocalDesde = copia.salvoEm;
      return copia.agendamentos;
    } finally {
      _pendentes = (await _lerFila(idUsuario)).length;
    }
  }

  @override
  Future<void> confirmarPresenca(int idAgendamento) => _executarOuEnfileirar(
    idAgendamento,
    TipoOperacao.confirmarPresenca,
    () => _origem.confirmarPresenca(idAgendamento),
  );

  @override
  Future<void> cancelar(int idAgendamento) => _executarOuEnfileirar(
    idAgendamento,
    TipoOperacao.cancelar,
    () => _origem.cancelar(idAgendamento),
  );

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
  Future<void> marcarRealizado(int idAgendamento) =>
      _origem.marcarRealizado(idAgendamento);

  @override
  Future<void> marcarFalta(int idAgendamento) =>
      _origem.marcarFalta(idAgendamento);

  // ------------------------------------------------------------ fila

  /// Tenta enviar agora; sem conexão, guarda a ação na fila.
  Future<void> _executarOuEnfileirar(
    int idAgendamento,
    TipoOperacao tipo,
    Future<void> Function() enviar,
  ) async {
    _ultimaFoiParaFila = false;
    try {
      await enviar();
    } on SemConexaoException {
      await _enfileirar(idAgendamento, tipo);
      _ultimaFoiParaFila = true;
    }
  }

  Future<void> _enfileirar(int idAgendamento, TipoOperacao tipo) async {
    final idUsuario = _usuarioAtual;
    final copia = idUsuario == null ? null : await _lerCopia(idUsuario);
    final indice =
        copia?.agendamentos.indexWhere((a) => a.id == idAgendamento) ?? -1;
    if (idUsuario == null || copia == null || indice < 0) {
      // Sem a cópia não dá para conferir as regras: exige conexão.
      throw const SemConexaoException();
    }

    // Confere as regras com os dados da cópia antes de aceitar a ação.
    final atual = copia.agendamentos[indice];
    final agora = _agora();
    final permitido = switch (tipo) {
      TipoOperacao.confirmarPresenca => RegrasNegocio.podeConfirmarPresenca(
        atual.status,
        atual.inicio,
        agora,
      ),
      TipoOperacao.cancelar => RegrasNegocio.podeCancelar(
        atual.status,
        atual.inicio,
        agora,
      ),
    };
    if (!permitido) {
      throw RepositoryException(
        'Não é possível ${tipo.descricao} este agendamento agora.',
      );
    }

    // A cópia já passa a mostrar o novo status.
    final novoStatus = tipo == TipoOperacao.cancelar
        ? StatusAgendamento.cancelado
        : StatusAgendamento.confirmado;
    final lista = [...copia.agendamentos];
    lista[indice] = AgendamentoDetalhado(
      agendamento: atual.agendamento.copyWith(status: novoStatus),
      horario: atual.horario,
      servico: atual.servico,
      oferta: atual.oferta,
      profissional: atual.profissional,
      paciente: atual.paciente,
    );
    await _salvar(idUsuario, lista, salvoEm: copia.salvoEm);

    final fila = await _lerFila(idUsuario);
    fila.add(
      OperacaoPendente(
        idAgendamento: idAgendamento,
        tipo: tipo,
        criadaEm: agora,
      ),
    );
    await _gravarFila(idUsuario, fila);
    _pendentes = fila.length;
  }

  /// Envio da fila que está acontecendo agora, por usuário.
  final _sincronizando = <int, Future<void>>{};

  /// Envia as ações da fila. Se duas telas pedirem ao mesmo tempo (ex.:
  /// ficha do serviço e Meus agendamentos), a segunda espera o mesmo envio
  /// em vez de mandar as mesmas ações de novo.
  Future<void> _sincronizar(int idUsuario) {
    final emAndamento = _sincronizando[idUsuario];
    if (emAndamento != null) return emAndamento;
    // Chaves no corpo: `remove` devolve o próprio Future, e o whenComplete
    // ficaria esperando por ele mesmo.
    final envio = _enviarFila(idUsuario).whenComplete(() {
      _sincronizando.remove(idUsuario);
    });
    _sincronizando[idUsuario] = envio;
    return envio;
  }

  /// Envia as ações da fila, na ordem em que foram feitas. Sem conexão,
  /// para e mantém o restante para a próxima vez.
  Future<void> _enviarFila(int idUsuario) async {
    final fila = await _lerFila(idUsuario);
    if (fila.isEmpty) return;
    final copia = await _lerCopia(idUsuario);

    while (fila.isNotEmpty) {
      final op = fila.first;
      try {
        switch (op.tipo) {
          case TipoOperacao.confirmarPresenca:
            await _origem.confirmarPresenca(op.idAgendamento);
          case TipoOperacao.cancelar:
            await _origem.cancelar(op.idAgendamento);
        }
      } on SemConexaoException {
        rethrow; // a fila fica para a próxima vez
      } on RepositoryException catch (e) {
        // O servidor recusou (ex.: prazo vencido): avisa a pessoa.
        final detalhe = copia?.agendamentos
            .where((a) => a.id == op.idAgendamento)
            .firstOrNull;
        final qual = detalhe == null
            ? 'um agendamento'
            : '${detalhe.servico.nome} (${Formatadores.dataHora(detalhe.inicio)})';
        _falhas.add(
          'Não foi possível ${op.tipo.descricao} $qual: ${e.mensagem}',
        );
      }
      fila.removeAt(0);
      await _gravarFila(idUsuario, fila);
    }
  }

  Future<List<OperacaoPendente>> _lerFila(int idUsuario) async {
    try {
      final texto = await _armazenamento.ler(chaveFila(idUsuario));
      if (texto == null) return [];
      return [
        for (final o in jsonDecode(texto) as List)
          OperacaoPendente.fromJson(o as Map<String, dynamic>),
      ];
    } on Object {
      return [];
    }
  }

  Future<void> _gravarFila(int idUsuario, List<OperacaoPendente> fila) async {
    await _armazenamento.gravar(
      chaveFila(idUsuario),
      jsonEncode([for (final o in fila) o.toJson()]),
    );
  }

  // ----------------------------------------------------------- cópia

  Future<void> _salvar(
    int idUsuario,
    List<AgendamentoDetalhado> agendamentos, {
    DateTime? salvoEm,
  }) async {
    try {
      final conteudo = jsonEncode({
        'salvo_em': (salvoEm ?? _agora()).toIso8601String(),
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
