import 'package:flutter/foundation.dart';

import '../models/enums.dart';
import '../models/visoes/servico_oferta.dart';
import '../repositories/repository_exception.dart';
import '../repositories/servico_repository.dart';

/// Lista de serviços + busca e filtros da aba "Serviços".
class ServicosProvider extends ChangeNotifier {
  ServicosProvider(this._repository);

  final ServicoRepository _repository;

  List<ServicoOferta> _servicos = [];
  bool _carregando = false;
  String? _erro;

  // Filtros: `null` (ou texto vazio) significa "todos".
  String _busca = '';
  Categoria? _categoria;
  TipoCusto? _custo;

  bool get carregando => _carregando;
  String? get erro => _erro;
  String get busca => _busca;
  Categoria? get categoria => _categoria;
  TipoCusto? get custo => _custo;
  bool get temFiltro =>
      _busca.isNotEmpty || _categoria != null || _custo != null;
  List<ServicoOferta> get todos => _servicos;

  /// Serviços que passam pela busca e pelos filtros escolhidos.
  List<ServicoOferta> get filtrados {
    final termo = _semAcento(_busca.trim().toLowerCase());
    return _servicos.where((s) {
      final okCategoria =
          _categoria == null || s.servico.categoria == _categoria;
      final okCusto = _custo == null || s.oferta.tipoCusto == _custo;
      // A busca procura no nome, na especialidade e na descrição.
      final texto = _semAcento(
        '${s.servico.nome} ${s.servico.categoria.label} ${s.servico.descricao}'
            .toLowerCase(),
      );
      final okBusca = termo.isEmpty || texto.contains(termo);
      return okCategoria && okCusto && okBusca;
    }).toList();
  }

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

  void buscar(String texto) {
    _busca = texto;
    notifyListeners();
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
    _busca = '';
    _categoria = null;
    _custo = null;
    notifyListeners();
  }

  /// "estética" -> "estetica", para a busca ignorar acentos.
  static String _semAcento(String texto) {
    const de = 'áàâãäéèêëíìîïóòôõöúùûüç';
    const para = 'aaaaaeeeeiiiiooooouuuuc';
    final buffer = StringBuffer();
    for (final letra in texto.split('')) {
      final i = de.indexOf(letra);
      buffer.write(i == -1 ? letra : para[i]);
    }
    return buffer.toString();
  }
}
