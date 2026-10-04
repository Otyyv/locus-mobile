import 'package:flutter/foundation.dart';

import '../models/aviso.dart';
import '../repositories/aviso_repository.dart';
import '../repositories/repository_exception.dart';

/// Avisos do usuário logado (paciente ou prestador).
class AvisosProvider extends ChangeNotifier {
  AvisosProvider(this._repository, this._idUsuario);

  final AvisoRepository _repository;
  final int _idUsuario;

  List<Aviso> _avisos = [];
  bool _carregando = false;
  String? _erro;

  bool get carregando => _carregando;
  String? get erro => _erro;
  List<Aviso> get avisos => _avisos;
  int get naoLidos => _avisos.where((a) => !a.lido).length;

  Future<void> carregar() async {
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      _avisos = await _repository.listar(_idUsuario);
    } on RepositoryException catch (e) {
      _erro = e.mensagem;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  Future<void> marcarComoLido(Aviso aviso) async {
    if (aviso.lido) return;
    await _repository.marcarComoLido(aviso.id);
    await carregar();
  }

  Future<void> marcarTodosComoLidos() async {
    await _repository.marcarTodosComoLidos(_idUsuario);
    await carregar();
  }
}
