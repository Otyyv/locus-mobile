import 'package:flutter/foundation.dart';

import '../models/visoes/agendamento_detalhado.dart';
import '../models/visoes/item_lista_espera.dart';
import '../repositories/agendamento_repository.dart';
import '../repositories/lista_espera_repository.dart';
import '../repositories/repository_exception.dart';

/// Agendamentos e listas de espera do paciente logado
/// (usado no Início e na aba "Agendamentos").
class AgendamentosPacienteProvider extends ChangeNotifier {
  AgendamentosPacienteProvider(
    this._agendamentoRepository,
    this._listaEsperaRepository,
    this._idUsuario,
  );

  final AgendamentoRepository _agendamentoRepository;
  final ListaEsperaRepository _listaEsperaRepository;
  final int _idUsuario;

  List<AgendamentoDetalhado> _todos = [];
  List<ItemListaEspera> _filas = [];
  bool _carregando = false;
  String? _erro;

  bool get carregando => _carregando;
  String? get erro => _erro;
  bool get carregouAlgo => _todos.isNotEmpty || _filas.isNotEmpty;

  /// Ainda vão acontecer, do mais próximo para o mais distante.
  List<AgendamentoDetalhado> get proximos =>
      _todos.where((a) => a.isFuturo).toList();

  /// Já aconteceram ou foram cancelados, do mais recente para o mais antigo.
  List<AgendamentoDetalhado> get anteriores =>
      _todos.where((a) => !a.isFuturo).toList().reversed.toList();

  AgendamentoDetalhado? get proximo => proximos.firstOrNull;

  /// Listas de espera em que o paciente está, com a posição.
  List<ItemListaEspera> get filas => _filas;

  Future<void> carregar() async {
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      final resultados = await Future.wait<Object>([
        _agendamentoRepository.listarDoPaciente(_idUsuario),
        _listaEsperaRepository.listarDoPaciente(_idUsuario),
      ]);
      _todos = resultados[0] as List<AgendamentoDetalhado>;
      _filas = resultados[1] as List<ItemListaEspera>;
    } on RepositoryException catch (e) {
      _erro = e.mensagem;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  // As ações lançam RepositoryException; a tela mostra a mensagem.

  Future<void> confirmarPresenca(int idAgendamento) async {
    await _agendamentoRepository.confirmarPresenca(idAgendamento);
    await carregar();
  }

  Future<void> cancelar(int idAgendamento) async {
    await _agendamentoRepository.cancelar(idAgendamento);
    await carregar();
  }

  Future<void> sairDaFila(int idListaEspera) async {
    await _listaEsperaRepository.sair(idListaEspera);
    await carregar();
  }
}
