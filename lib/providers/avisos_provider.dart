import 'package:flutter/foundation.dart';

import '../models/aviso.dart';
import '../repositories/aviso_repository.dart';
import '../repositories/cache/cache_servico_repository.dart';
import '../repositories/repository_exception.dart';

/// Avisos do usuário logado (paciente ou prestador).
class AvisosProvider extends ChangeNotifier {
  AvisosProvider(this._repository, this._idUsuario);

  final AvisoRepository _repository;
  final int _idUsuario;

  List<Aviso> _avisos = [];
  bool _carregando = false;
  String? _erro;
  DateTime? _copiaLocalDesde;

  bool get carregando => _carregando;
  String? get erro => _erro;
  List<Aviso> get avisos => _avisos;
  int get naoLidos => _avisos.where((a) => !a.lido).length;

  /// Modo offline: data da cópia local em uso. `null` quando os avisos
  /// exibidos são atuais.
  DateTime? get copiaLocalDesde => _copiaLocalDesde;

  Future<void> carregar() async {
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      _avisos = await _repository.listar(_idUsuario);
      _copiaLocalDesde = switch (_repository) {
        final FonteComCopiaLocal fonte => fonte.copiaLocalDesde,
        _ => null,
      };
    } on RepositoryException catch (e) {
      _erro = e.mensagem;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  // Sem conexão, as marcações ficam guardadas e são enviadas depois.

  Future<void> marcarComoLido(Aviso aviso) async {
    if (aviso.lido) return;
    await _repository.marcarComoLido(aviso.id);
    await carregar();
  }

  Future<void> marcarTodosComoLidos() async {
    await _repository.marcarTodosComoLidos(_idUsuario);
    await carregar();
  }

  /// Vira `true` no [dispose] (ao sair da conta). Uma busca que termina
  /// depois disso não avisa as telas, que já foram fechadas.
  bool _descartado = false;

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_descartado) super.notifyListeners();
  }
}
