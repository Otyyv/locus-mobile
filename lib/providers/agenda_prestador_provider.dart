import 'package:flutter/foundation.dart';

import '../models/visoes/agendamento_detalhado.dart';
import '../repositories/agendamento_repository.dart';
import '../repositories/repository_exception.dart';

/// Agenda do dia do prestador (atendimentos do serviço em que ele atua).
class AgendaPrestadorProvider extends ChangeNotifier {
  AgendaPrestadorProvider(this._repository, this._idOferta) : _dia = _hoje();

  final AgendamentoRepository _repository;
  final int _idOferta;

  DateTime _dia;
  List<AgendamentoDetalhado> _atendimentos = [];
  bool _carregando = false;
  String? _erro;

  DateTime get dia => _dia;
  List<AgendamentoDetalhado> get atendimentos => _atendimentos;
  bool get carregando => _carregando;
  String? get erro => _erro;

  static DateTime _hoje() {
    final agora = DateTime.now();
    return DateTime(agora.year, agora.month, agora.day);
  }

  Future<void> selecionarDia(DateTime dia) {
    _dia = dia;
    _atendimentos = []; // limpa o dia anterior enquanto carrega o novo
    return carregar();
  }

  Future<void> irParaHoje() => selecionarDia(_hoje());

  Future<void> carregar() async {
    final diaPedido = _dia;
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      final lista = await _repository.listarDoServicoNoDia(
        _idOferta,
        diaPedido,
      );
      // Se o usuário trocou de dia enquanto carregava, ignoramos a resposta
      // antiga para não mostrar o dia errado.
      if (diaPedido != _dia) return;
      _atendimentos = lista;
    } on RepositoryException catch (e) {
      // Erro de um dia que o usuário já trocou também é ignorado.
      if (diaPedido == _dia) _erro = e.mensagem;
    } finally {
      // Só encerra o "carregando" se esta ainda for a busca do dia atual.
      if (diaPedido == _dia) {
        _carregando = false;
        notifyListeners();
      }
    }
  }

  // Ações exclusivas do prestador. Lançam RepositoryException.

  Future<void> marcarRealizado(int idAgendamento) async {
    await _repository.marcarRealizado(idAgendamento);
    await carregar();
  }

  Future<void> marcarFalta(int idAgendamento) async {
    await _repository.marcarFalta(idAgendamento);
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
