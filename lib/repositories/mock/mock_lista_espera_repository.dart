import '../../data/mock_database.dart';
import '../../models/enums.dart';
import '../../models/lista_espera.dart';
import '../../models/visoes/item_lista_espera.dart';
import '../lista_espera_repository.dart';
import '../repository_exception.dart';

class MockListaEsperaRepository implements ListaEsperaRepository {
  MockListaEsperaRepository(this._db);

  final MockDatabase _db;

  @override
  Future<ListaEspera> entrar({
    required int idUsuario,
    required int idInstituicaoServico,
  }) async {
    await _db.simularRede();

    // Regra: não pode entrar duas vezes na mesma lista.
    final jaNaFila = _db
        .fila(idInstituicaoServico)
        .any((e) => e.idUsuario == idUsuario);
    if (jaNaFila) {
      throw const RepositoryException(
        'Você já está na lista de espera deste serviço.',
      );
    }

    final temAtivo = _db.agendamentos.any(
      (a) =>
          a.idUsuario == idUsuario &&
          a.status.isAtivo &&
          _db.ofertaDoAgendamento(a) == idInstituicaoServico,
    );
    if (temAtivo) {
      throw const RepositoryException(
        'Você já tem um agendamento ativo neste serviço.',
      );
    }

    final oferta = _db.montarOferta(_db.oferta(idInstituicaoServico));
    if (oferta.temVagaLivre) {
      throw const RepositoryException(
        'Este serviço tem vagas disponíveis. Escolha um horário.',
      );
    }

    final entrada = ListaEspera(
      id: _db.novoId(),
      idUsuario: idUsuario,
      idInstituicaoServico: idInstituicaoServico,
      dataEntrada: DateTime.now(),
      status: StatusListaEspera.aguardando,
    );
    _db.listaEspera.add(entrada);

    _db.avisarEntradaNaFila(
      idUsuario,
      idInstituicaoServico,
      _db.fila(idInstituicaoServico).length,
    );
    return entrada;
  }

  @override
  Future<void> sair(int idListaEspera) async {
    await _db.simularRede();
    final entrada = _db.entradaFila(idListaEspera);
    if (!entrada.status.isNaFila) {
      throw const RepositoryException('Você não está mais nesta fila.');
    }
    _db.atualizarEntradaFila(
      entrada.copyWith(status: StatusListaEspera.desistiu),
    );
    _passarVagaAdiante(entrada);
  }

  /// Quem saiu já tinha recebido a vaga: ela passa para o próximo da fila
  /// (mesma regra de sair_lista_espera no supabase/schema.sql).
  void _passarVagaAdiante(ListaEspera saiu) {
    if (saiu.status == StatusListaEspera.vagaOfertada) {
      _db.ofertarVagaAoPrimeiroDaFila(saiu.idInstituicaoServico);
    }
  }

  @override
  Future<List<ItemListaEspera>> listarDoPaciente(int idUsuario) async {
    await _db.simularRede();
    return _db.listaEspera
        .where((e) => e.idUsuario == idUsuario && e.status.isNaFila)
        .map(_db.montarItemFila)
        .toList();
  }

  @override
  Future<List<ItemListaEspera>> listarDoServico(
    int idInstituicaoServico,
  ) async {
    await _db.simularRede();
    return _db.fila(idInstituicaoServico).map(_db.montarItemFila).toList();
  }

  @override
  Future<void> oferecerVagaAoPrimeiro(int idInstituicaoServico) async {
    await _db.simularRede();

    // Só faz sentido oferecer se existe horário livre para o paciente escolher.
    final agora = DateTime.now();
    final temHorarioLivre = _db.servicoHorarios.any(
      (sh) =>
          sh.idInstituicaoServico == idInstituicaoServico &&
          sh.status == StatusServicoHorario.disponivel &&
          _db.horario(sh.idHorario).inicio.isAfter(agora),
    );
    if (!temHorarioLivre) {
      throw const RepositoryException(
        'Não há horários livres. Abra um horário antes de oferecer a vaga.',
      );
    }

    final avisado = _db.ofertarVagaAoPrimeiroDaFila(idInstituicaoServico);
    if (avisado == null) {
      throw const RepositoryException(
        'Não há pacientes aguardando nesta lista.',
      );
    }
  }

  @override
  Future<void> removerDaFila(int idListaEspera) async {
    await _db.simularRede();
    final entrada = _db.entradaFila(idListaEspera);
    if (!entrada.status.isNaFila) {
      throw const RepositoryException('Este paciente não está mais na fila.');
    }

    _db.atualizarEntradaFila(
      entrada.copyWith(status: StatusListaEspera.desistiu),
    );

    _db.avisarSaidaDaFila(entrada.idUsuario, entrada.idInstituicaoServico);
    _passarVagaAdiante(entrada);
  }
}
