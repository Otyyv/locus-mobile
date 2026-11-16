import '../models/lista_espera.dart';
import '../models/visoes/item_lista_espera.dart';

/// Lista de espera dos serviços com vagas esgotadas.
abstract class ListaEsperaRepository {
  Future<ListaEspera> entrar({
    required int idUsuario,
    required int idInstituicaoServico,
  });

  /// Paciente sai da fila (status "desistiu").
  Future<void> sair(int idListaEspera);

  /// Filas em que o paciente está, com a posição em cada uma.
  Future<List<ItemListaEspera>> listarDoPaciente(int idUsuario);

  /// Fila de um serviço, em ordem (visão do prestador).
  Future<List<ItemListaEspera>> listarDoServico(int idInstituicaoServico);

  /// Prestador oferece a vaga ao primeiro da fila (ele recebe um aviso).
  Future<void> oferecerVagaAoPrimeiro(int idInstituicaoServico);

  /// Prestador tira um paciente da fila (ex.: desistiu pelo telefone ou não
  /// respondeu à vaga). O status vira "desistiu" e o paciente recebe um aviso.
  Future<void> removerDaFila(int idListaEspera);
}
