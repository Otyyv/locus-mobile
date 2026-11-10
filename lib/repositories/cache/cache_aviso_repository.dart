import 'dart:convert';

import '../../models/aviso.dart';
import '../aviso_repository.dart';
import '../repository_exception.dart';
import 'armazenamento_local.dart';
import 'cache_servico_repository.dart';
import 'sem_conexao_exception.dart';

/// Parte 3 (modo offline): envolve qualquer AvisoRepository (mock hoje,
/// HTTPS depois) e guarda no celular os últimos avisos de cada usuário.
/// Mesmo modelo do CacheAgendamentoRepository.
///
/// - Com conexão: devolve os avisos da origem e atualiza a cópia.
/// - Sem conexão: devolve a cópia salva e informa a data dela.
/// - "Marcar como lido" sem conexão: a cópia já mostra o aviso como lido
///   e a marcação é enviada quando a conexão voltar.
///
/// Os avisos citam serviços de saúde, então a cópia deve ficar em um
/// armazenamento criptografado (ArmazenamentoLocalSeguro).
class CacheAvisoRepository implements AvisoRepository, FonteComCopiaLocal {
  CacheAvisoRepository(
    this._origem,
    this._armazenamento, {
    DateTime Function()? relogio,
  }) : _agora = relogio ?? DateTime.now;

  static String chave(int idUsuario) => 'cache_avisos_v1_$idUsuario';
  static String chaveFila(int idUsuario) => 'fila_avisos_v1_$idUsuario';

  /// Na fila, este valor no lugar do id significa "marcar todos".
  static const _todos = -1;

  final AvisoRepository _origem;
  final ArmazenamentoLocal _armazenamento;
  final DateTime Function() _agora;

  DateTime? _copiaLocalDesde;
  int? _usuarioAtual;

  @override
  DateTime? get copiaLocalDesde => _copiaLocalDesde;

  @override
  Future<List<Aviso>> listar(int idUsuario) async {
    _usuarioAtual = idUsuario;
    try {
      await _sincronizar(idUsuario);
      final avisos = await _origem.listar(idUsuario);
      _copiaLocalDesde = null;
      await _salvar(idUsuario, avisos);
      return avisos;
    } on Exception {
      final copia = await _lerCopia(idUsuario);
      if (copia == null) rethrow;
      _copiaLocalDesde = copia.salvoEm;
      return copia.avisos;
    }
  }

  @override
  Future<void> marcarComoLido(int idAviso) async {
    try {
      await _origem.marcarComoLido(idAviso);
    } on SemConexaoException {
      await _guardarParaDepois(idAviso);
    }
  }

  @override
  Future<void> marcarTodosComoLidos(int idUsuario) async {
    _usuarioAtual = idUsuario;
    try {
      await _origem.marcarTodosComoLidos(idUsuario);
    } on SemConexaoException {
      await _guardarParaDepois(_todos);
    }
  }

  /// Sem conexão: atualiza a cópia e guarda a marcação na fila.
  Future<void> _guardarParaDepois(int idAviso) async {
    final idUsuario = _usuarioAtual;
    final copia = idUsuario == null ? null : await _lerCopia(idUsuario);
    if (idUsuario == null || copia == null) {
      throw const SemConexaoException();
    }
    final avisos = [
      for (final a in copia.avisos)
        (idAviso == _todos || a.id == idAviso) ? a.copyWith(lido: true) : a,
    ];
    await _salvar(idUsuario, avisos, salvoEm: copia.salvoEm);

    final fila = await _lerFila(idUsuario);
    fila.add(idAviso);
    await _gravarFila(idUsuario, fila);
  }

  /// Envia as marcações guardadas. Sem conexão, para e tenta depois.
  Future<void> _sincronizar(int idUsuario) async {
    final fila = await _lerFila(idUsuario);
    while (fila.isNotEmpty) {
      final id = fila.first;
      try {
        if (id == _todos) {
          await _origem.marcarTodosComoLidos(idUsuario);
        } else {
          await _origem.marcarComoLido(id);
        }
      } on SemConexaoException {
        rethrow; // a fila fica para a próxima vez
      } on RepositoryException {
        // Aviso que não existe mais: não há o que marcar.
      }
      fila.removeAt(0);
      await _gravarFila(idUsuario, fila);
    }
  }

  Future<List<int>> _lerFila(int idUsuario) async {
    try {
      final texto = await _armazenamento.ler(chaveFila(idUsuario));
      if (texto == null) return [];
      return [for (final id in jsonDecode(texto) as List) id as int];
    } on Object {
      return [];
    }
  }

  Future<void> _gravarFila(int idUsuario, List<int> fila) =>
      _armazenamento.gravar(chaveFila(idUsuario), jsonEncode(fila));

  Future<void> _salvar(
    int idUsuario,
    List<Aviso> avisos, {
    DateTime? salvoEm,
  }) async {
    try {
      await _armazenamento.gravar(
        chave(idUsuario),
        jsonEncode({
          'salvo_em': (salvoEm ?? _agora()).toIso8601String(),
          'avisos': [for (final a in avisos) a.toJson()],
        }),
      );
    } on Exception {
      // Falhar ao salvar a cópia não pode impedir o uso do app.
    }
  }

  Future<({DateTime salvoEm, List<Aviso> avisos})?> _lerCopia(
    int idUsuario,
  ) async {
    try {
      final texto = await _armazenamento.ler(chave(idUsuario));
      if (texto == null) return null;
      final json = jsonDecode(texto) as Map<String, dynamic>;
      return (
        salvoEm: DateTime.parse(json['salvo_em'] as String),
        avisos: [
          for (final a in json['avisos'] as List)
            Aviso.fromJson(a as Map<String, dynamic>),
        ],
      );
    } on Object {
      // Cópia corrompida ou de formato antigo: tratamos como inexistente.
      return null;
    }
  }
}
