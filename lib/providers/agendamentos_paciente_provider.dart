import 'package:flutter/foundation.dart';

import '../models/visoes/agendamento_detalhado.dart';
import '../repositories/agendamento_repository.dart';
import '../repositories/repository_exception.dart';

/// Agendamentos do paciente logado (Início e aba "Agendamentos").
class AgendamentosPacienteProvider extends ChangeNotifier {
  AgendamentosPacienteProvider(this._repository, this._idUsuario);

  final AgendamentoRepository _repository;
  final int _idUsuario;

  List<AgendamentoDetalhado> _todos = [];
  bool _carregando = false;
  String? _erro;

  bool get carregando => _carregando;
  String? get erro => _erro;

  /// Ainda vão acontecer, do mais próximo para o mais distante.
  List<AgendamentoDetalhado> get proximos =>
      _todos.where((a) => a.isFuturo).toList();

  /// Já aconteceram ou foram cancelados, do mais recente para o mais antigo.
  List<AgendamentoDetalhado> get anteriores =>
      _todos.where((a) => !a.isFuturo).toList().reversed.toList();

  AgendamentoDetalhado? get proximo => proximos.firstOrNull;

  Future<void> carregar() async {
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      _todos = await _repository.listarDoPaciente(_idUsuario);
    } on RepositoryException catch (e) {
      _erro = e.mensagem;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  // As ações lançam RepositoryException; a tela mostra a mensagem.

  Future<void> confirmarPresenca(int idAgendamento) async {
    await _repository.confirmarPresenca(idAgendamento);
    await carregar();
  }

  Future<void> cancelar(int idAgendamento) async {
    await _repository.cancelar(idAgendamento);
    await carregar();
  }
}
