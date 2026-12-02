import 'package:flutter/foundation.dart';

import '../models/enums.dart';
import '../models/visoes/horario_vaga.dart';
import '../models/visoes/item_lista_espera.dart';
import '../models/visoes/servico_oferta.dart';
import '../repositories/lista_espera_repository.dart';
import '../repositories/repository_exception.dart';
import '../repositories/servico_repository.dart';

/// Lista de espera do serviço do prestador + situação das vagas.
class ListaEsperaPrestadorProvider extends ChangeNotifier {
  ListaEsperaPrestadorProvider(
    this._listaEsperaRepository,
    this._servicoRepository,
    this._idOferta,
  );

  final ListaEsperaRepository _listaEsperaRepository;
  final ServicoRepository _servicoRepository;
  final int _idOferta;

  List<ItemListaEspera> _fila = [];
  ServicoOferta? _servico;
  int _horariosLivres = 0;
  bool _carregando = false;
  String? _erro;

  List<ItemListaEspera> get fila => _fila;
  ServicoOferta? get servico => _servico;
  int get horariosLivres => _horariosLivres;
  bool get carregando => _carregando;
  String? get erro => _erro;

  /// Primeiro da fila que ainda está só aguardando (sem vaga ofertada).
  ItemListaEspera? get proximoAReceberVaga => _fila
      .where((i) => i.entrada.status == StatusListaEspera.aguardando)
      .firstOrNull;

  Future<void> carregar() async {
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      final resultados = await Future.wait<Object>([
        _listaEsperaRepository.listarDoServico(_idOferta),
        _servicoRepository.buscarServico(_idOferta),
        _servicoRepository.listarHorarios(_idOferta),
      ]);
      _fila = resultados[0] as List<ItemListaEspera>;
      _servico = resultados[1] as ServicoOferta;
      final horarios = resultados[2] as List<HorarioVaga>;
      _horariosLivres = horarios.where((h) => h.livre).length;
    } on RepositoryException catch (e) {
      _erro = e.mensagem;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  /// Oferece a vaga ao 1º da fila (ele recebe um aviso). Lança
  /// RepositoryException se não houver horário livre ou ninguém aguardando.
  Future<void> oferecerVaga() async {
    await _listaEsperaRepository.oferecerVagaAoPrimeiro(_idOferta);
    await carregar();
  }

  /// Tira o paciente da fila (ele recebe um aviso). Lança
  /// RepositoryException se ele já não estiver mais na fila.
  Future<void> removerDaFila(ItemListaEspera item) async {
    await _listaEsperaRepository.removerDaFila(item.id);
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
