import '../../data/mock_database.dart';
import '../../models/enums.dart';
import '../../models/instituicao.dart';
import '../../models/profissional.dart';
import '../../models/visoes/horario_vaga.dart';
import '../../models/visoes/servico_oferta.dart';
import '../repository_exception.dart';
import '../servico_repository.dart';

class MockServicoRepository implements ServicoRepository {
  MockServicoRepository(this._db);

  final MockDatabase _db;

  @override
  Future<Instituicao> buscarInstituicao() async {
    await _db.simularRede();
    return _db.instituicao;
  }

  @override
  Future<List<ServicoOferta>> listarServicos() async {
    await _db.simularRede();
    final lista = _db.ofertas.map(_db.montarOferta).toList();
    // Ordena por especialidade e depois por nome.
    lista.sort((a, b) {
      final porCategoria = a.servico.categoria.index.compareTo(
        b.servico.categoria.index,
      );
      return porCategoria != 0
          ? porCategoria
          : a.servico.nome.compareTo(b.servico.nome);
    });
    return lista;
  }

  @override
  Future<ServicoOferta> buscarServico(int idInstituicaoServico) async {
    await _db.simularRede();
    return _db.montarOferta(_db.oferta(idInstituicaoServico));
  }

  @override
  Future<List<HorarioVaga>> listarHorarios(int idInstituicaoServico) async {
    await _db.simularRede();
    final agora = DateTime.now();
    return _db.servicoHorarios
        .where((sh) => sh.idInstituicaoServico == idInstituicaoServico)
        .map(_db.montarHorarioVaga)
        .where((h) => h.inicio.isAfter(agora))
        .toList()
      ..sort((a, b) => a.inicio.compareTo(b.inicio));
  }

  @override
  Future<Profissional> buscarProfissionalDoUsuario(int idUsuario) async {
    await _db.simularRede();
    for (final p in _db.profissionais) {
      if (p.idUsuario == idUsuario) return p;
    }
    throw const RepositoryException(
      'Este usuário não está vinculado a nenhum serviço.',
    );
  }

  @override
  Future<void> abrirHorario(int idServicoHorario) async {
    await _db.simularRede();
    final sh = _db.servicoHorario(idServicoHorario);
    _validarFuturo(sh.idHorario);
    if (sh.status != StatusServicoHorario.cancelado) {
      throw const RepositoryException('Este horário já está aberto.');
    }
    _db.atualizarServicoHorario(
      sh.copyWith(status: StatusServicoHorario.disponivel),
    );
  }

  @override
  Future<void> fecharHorario(int idServicoHorario) async {
    await _db.simularRede();
    final sh = _db.servicoHorario(idServicoHorario);
    _validarFuturo(sh.idHorario);
    if (sh.status == StatusServicoHorario.reservado) {
      throw const RepositoryException(
        'Este horário já tem paciente agendado e não pode ser fechado.',
      );
    }
    if (sh.status == StatusServicoHorario.cancelado) {
      throw const RepositoryException('Este horário já está fechado.');
    }
    _db.atualizarServicoHorario(
      sh.copyWith(status: StatusServicoHorario.cancelado),
    );
  }

  void _validarFuturo(int idHorario) {
    if (!_db.horario(idHorario).inicio.isAfter(DateTime.now())) {
      throw const RepositoryException('Este horário já passou.');
    }
  }
}
