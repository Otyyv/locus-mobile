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

    final posicao = _db.fila(idInstituicaoServico).length;
    _db.criarAviso(
      idUsuario,
      TipoAviso.listaEspera,
      'Você entrou na lista de espera de ${oferta.servico.nome}. '
      'Sua posição: $posicaoº. Avisaremos quando abrir uma vaga.',
    );
    _db.avisarProfissionais(
      idInstituicaoServico,
      TipoAviso.listaEspera,
      'Novo paciente na lista de espera de ${oferta.servico.nome}: '
      '${_db.usuario(idUsuario).nome}.',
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

    final nomeServico = _db
        .servico(_db.oferta(entrada.idInstituicaoServico).idServico)
        .nome;
    _db.criarAviso(
      entrada.idUsuario,
      TipoAviso.listaEspera,
      'Você saiu da lista de espera de $nomeServico. Se ainda tiver '
      'interesse, entre na fila de novo pelo app.',
    );
  }
}
