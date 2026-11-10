import 'package:flutter/foundation.dart';

import '../models/visoes/agendamento_detalhado.dart';
import '../models/visoes/item_lista_espera.dart';
import '../repositories/agendamento_repository.dart';
import '../repositories/cache/cache_servico_repository.dart';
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
  DateTime? _copiaLocalDesde;

  bool get carregando => _carregando;
  String? get erro => _erro;
  bool get carregouAlgo => _todos.isNotEmpty || _filas.isNotEmpty;

  /// Modo offline: data da cópia local em uso. `null` quando os
  /// agendamentos exibidos são atuais.
  DateTime? get copiaLocalDesde => _copiaLocalDesde;

  /// Ainda vão acontecer, do mais próximo para o mais distante.
  List<AgendamentoDetalhado> get proximos =>
      _todos.where((a) => a.isFuturo).toList();

  /// Já aconteceram ou foram cancelados, do mais recente para o mais antigo.
  List<AgendamentoDetalhado> get anteriores =>
      _todos.where((a) => !a.isFuturo).toList().reversed.toList();

  AgendamentoDetalhado? get proximo => proximos.firstOrNull;

  /// Listas de espera em que o paciente está, com a posição.
  List<ItemListaEspera> get filas => _filas;

  /// Carrega agendamentos e listas de espera ao mesmo tempo. Uma falha nas
  /// listas de espera não impede de mostrar os agendamentos (inclusive a
  /// cópia local, quando não há conexão).
  Future<void> carregar() async {
    _carregando = true;
    _erro = null;
    notifyListeners();
    await Future.wait([_carregarAgendamentos(), _carregarFilas()]);
    _carregando = false;
    notifyListeners();
  }

  Future<void> _carregarAgendamentos() async {
    try {
      _todos = await _agendamentoRepository.listarDoPaciente(_idUsuario);
      _copiaLocalDesde = switch (_agendamentoRepository) {
        final FonteComCopiaLocal fonte => fonte.copiaLocalDesde,
        _ => null,
      };
    } on RepositoryException catch (e) {
      _erro = e.mensagem;
    }
  }

  Future<void> _carregarFilas() async {
    try {
      _filas = await _listaEsperaRepository.listarDoPaciente(_idUsuario);
    } on RepositoryException catch (e) {
      _erro ??= e.mensagem;
    }
  }

  // As ações lançam RepositoryException; a tela mostra a mensagem.
  // Sem conexão, elas falham com a mensagem de falta de internet.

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
