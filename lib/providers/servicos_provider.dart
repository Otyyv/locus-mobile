import 'package:flutter/foundation.dart';

import '../models/enums.dart';
import '../models/visoes/servico_oferta.dart';
import '../repositories/repository_exception.dart';
import '../repositories/servico_repository.dart';

/// Lista de serviços + filtros da aba "Serviços".
class ServicosProvider extends ChangeNotifier {
  ServicosProvider(this._repository);

  final ServicoRepository _repository;

  List<ServicoOferta> _servicos = [];
  bool _carregando = false;
  String? _erro;

  // Filtros: `null` significa "todos".
  Categoria? _categoria;
  TipoCusto? _custo;

  bool get carregando => _carregando;
  String? get erro => _erro;
  Categoria? get categoria => _categoria;
  TipoCusto? get custo => _custo;
  bool get temFiltro => _categoria != null || _custo != null;
  List<ServicoOferta> get todos => _servicos;

  /// Serviços que passam pelos filtros escolhidos.
  List<ServicoOferta> get filtrados => _servicos.where((s) {
        final okCategoria =
            _categoria == null || s.servico.categoria == _categoria;
        final okCusto = _custo == null || s.oferta.tipoCusto == _custo;
        return okCategoria && okCusto;
      }).toList();

  int quantidadePorCategoria(Categoria c) =>
      _servicos.where((s) => s.servico.categoria == c).length;

  Future<void> carregar() async {
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      _servicos = await _repository.listarServicos();
    } on RepositoryException catch (e) {
      _erro = e.mensagem;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  void filtrarCategoria(Categoria? categoria) {
    _categoria = categoria;
    notifyListeners();
  }

  void filtrarCusto(TipoCusto? custo) {
    _custo = custo;
    notifyListeners();
  }

  void limparFiltros() {
    _categoria = null;
    _custo = null;
    notifyListeners();
  }
}
