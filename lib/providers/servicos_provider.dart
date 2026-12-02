import 'package:flutter/foundation.dart';

import '../models/enums.dart';
import '../models/visoes/servico_oferta.dart';
import '../repositories/cache/cache_servico_repository.dart';
import '../repositories/repository_exception.dart';
import '../repositories/servico_repository.dart';
import '../utils/busca_texto.dart';

/// Lista de serviços + busca e filtros da aba "Serviços".
class ServicosProvider extends ChangeNotifier {
  ServicosProvider(this._repository);

  final ServicoRepository _repository;

  List<ServicoOferta> _servicos = [];
  bool _carregando = false;
  String? _erro;
  DateTime? _copiaLocalDesde;

  // Filtros: `null` (ou texto vazio) significa "todos".
  String _busca = '';
  Categoria? _categoria;
  TipoCusto? _custo;

  bool get carregando => _carregando;
  String? get erro => _erro;

  /// Quando a lista vem da cópia salva no celular (sem conexão), guarda a
  /// data dessa cópia. `null` = dados atualizados.
  DateTime? get copiaLocalDesde => _copiaLocalDesde;
  String get busca => _busca;
  Categoria? get categoria => _categoria;
  TipoCusto? get custo => _custo;
  bool get temFiltro =>
      _busca.trim().isNotEmpty || _categoria != null || _custo != null;
  List<ServicoOferta> get todos => _servicos;

  /// Serviços que passam pela busca e pelos filtros escolhidos.
  List<ServicoOferta> get filtrados => _servicos.where(_passa).toList();

  /// Total de serviços da categoria, sem considerar busca nem custo.
  int quantidadePorCategoria(Categoria c) =>
      _servicos.where((s) => s.servico.categoria == c).length;

  /// Quantos serviços da categoria aparecem com a busca e o custo atuais.
  /// Usado nos chips, ex.: "Psicologia (3)". `null` = todas as categorias.
  int quantidadeComFiltrosAtuais(Categoria? c) => _servicos
      .where((s) => _passa(s, ignorarCategoria: true))
      .where((s) => c == null || s.servico.categoria == c)
      .length;

  bool _passa(ServicoOferta s, {bool ignorarCategoria = false}) {
    final okCategoria =
        ignorarCategoria ||
        _categoria == null ||
        s.servico.categoria == _categoria;
    final okCusto = _custo == null || s.oferta.tipoCusto == _custo;
    // A busca procura no nome, na especialidade e na descrição.
    // Cada palavra digitada precisa aparecer, em qualquer ordem.
    final okBusca = correspondeBusca(
      '${s.servico.nome} ${s.servico.categoria.label} ${s.servico.descricao}',
      _busca,
    );
    return okCategoria && okCusto && okBusca;
  }

  Future<void> carregar() async {
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      _servicos = await _repository.listarServicos();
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
