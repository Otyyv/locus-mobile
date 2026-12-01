import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/visoes/agendamento_detalhado.dart';
import '../models/visoes/item_lista_espera.dart';
import '../repositories/agendamento_repository.dart';
import '../repositories/cache/cache_agendamento_repository.dart';
import '../repositories/cache/cache_servico_repository.dart';
import '../repositories/lista_espera_repository.dart';
import '../repositories/repository_exception.dart';
import '../services/lembretes.dart';
import '../utils/lembretes_agendamento.dart';

/// Agendamentos e listas de espera do paciente logado
/// (usado no Início e na aba "Agendamentos").
class AgendamentosPacienteProvider extends ChangeNotifier {
  AgendamentosPacienteProvider(
    this._agendamentoRepository,
    this._listaEsperaRepository,
    this._idUsuario, {
    this._lembretes,
  });

  final AgendamentoRepository _agendamentoRepository;
  final ListaEsperaRepository _listaEsperaRepository;
  final int _idUsuario;

  /// Parte 3: notificações de lembrete no celular (opcional nos testes).
  final Lembretes? _lembretes;

  List<AgendamentoDetalhado> _todos = [];
  List<ItemListaEspera> _filas = [];
  bool _carregando = false;
  String? _erro;
  DateTime? _copiaLocalDesde;
  int _pendentes = 0;
  List<String> _falhasSincronizacao = [];
  bool _ultimaAcaoNaFila = false;

  /// Mensagem mostrada quando uma ação é guardada para depois.
  static const mensagemNaFila =
      'Sem conexão. A ação foi guardada e será enviada quando a internet '
      'voltar.';

  bool get carregando => _carregando;
  String? get erro => _erro;
  bool get carregouAlgo => _todos.isNotEmpty || _filas.isNotEmpty;

  /// Modo offline: data da cópia local em uso. `null` quando os
  /// agendamentos exibidos são atuais.
  DateTime? get copiaLocalDesde => _copiaLocalDesde;

  /// Ações (confirmar ou cancelar) feitas sem conexão, esperando envio.
  int get pendentes => _pendentes;

  /// Ações da fila que o servidor recusou na última sincronização.
  List<String> get falhasSincronizacao => _falhasSincronizacao;

  /// A última ação foi guardada na fila, por falta de conexão?
  bool get ultimaAcaoNaFila => _ultimaAcaoNaFila;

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
      // A pessoa saiu da conta enquanto a busca acontecia: não agenda os
      // lembretes dela (o dispose já cancelou todos).
      if (_descartado) return;
      _copiaLocalDesde = switch (_agendamentoRepository) {
        final FonteComCopiaLocal fonte => fonte.copiaLocalDesde,
        _ => null,
      };
      // Lembretes sempre de acordo com a lista atual (inclusive a cópia).
      unawaited(
        _lembretes?.reagendar(calcularLembretes(_todos, DateTime.now())),
      );
    } on RepositoryException catch (e) {
      _erro = e.mensagem;
    }
    if (_agendamentoRepository case final FonteComFilaOffline fila) {
      _pendentes = fila.operacoesPendentes;
      _falhasSincronizacao = fila.retirarFalhasSincronizacao();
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
  // Sem conexão, confirmar e cancelar vão para a fila (ultimaAcaoNaFila).

  Future<void> confirmarPresenca(int idAgendamento) async {
    _ultimaAcaoNaFila = false;
    await _agendamentoRepository.confirmarPresenca(idAgendamento);
    _ultimaAcaoNaFila = _foiParaFila();
    await carregar();
  }

  Future<void> cancelar(int idAgendamento) async {
    _ultimaAcaoNaFila = false;
    await _agendamentoRepository.cancelar(idAgendamento);
    _ultimaAcaoNaFila = _foiParaFila();
    await carregar();
  }

  Future<void> sairDaFila(int idListaEspera) async {
    _ultimaAcaoNaFila = false;
    await _listaEsperaRepository.sair(idListaEspera);
    await carregar();
  }

  bool _foiParaFila() => switch (_agendamentoRepository) {
    final FonteComFilaOffline fila => fila.ultimaAcaoFoiParaFila,
    _ => false,
  };

  /// O provider é destruído ao sair da conta: os lembretes desta pessoa
  /// não podem aparecer para quem entrar depois no mesmo celular.
  @override
  void dispose() {
    _descartado = true;
    unawaited(_lembretes?.cancelarTodos());
    super.dispose();
  }

  /// Vira `true` no [dispose]. Uma busca que termina depois disso não
  /// agenda lembretes nem avisa as telas (que já foram fechadas).
  bool _descartado = false;

  @override
  void notifyListeners() {
    if (!_descartado) super.notifyListeners();
  }
}
