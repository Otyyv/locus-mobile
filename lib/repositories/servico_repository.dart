import '../models/instituicao.dart';
import '../models/profissional.dart';
import '../models/visoes/horario_vaga.dart';
import '../models/visoes/servico_oferta.dart';

/// Serviços ofertados, horários e profissionais.
abstract class ServicoRepository {
  Future<Instituicao> buscarInstituicao();

  Future<List<ServicoOferta>> listarServicos();

  Future<ServicoOferta> buscarServico(int idInstituicaoServico);

  /// Todos os horários futuros do serviço (livres, reservados e fechados).
  /// A tela decide o que pode ser escolhido.
  Future<List<HorarioVaga>> listarHorarios(int idInstituicaoServico);

  /// Profissional ligado ao usuário logado (perfil prestador).
  Future<Profissional> buscarProfissionalDoUsuario(int idUsuario);

  /// Prestador: reabre um horário fechado (cancelado -> disponivel).
  Future<void> abrirHorario(int idServicoHorario);

  /// Prestador: fecha um horário livre (disponivel -> cancelado).
  Future<void> fecharHorario(int idServicoHorario);
}
