import '../lista_espera.dart';
import '../servico.dart';
import '../usuario.dart';

/// Objeto de tela (não é tabela): uma entrada da lista de espera com o
/// nome do serviço, o paciente e a posição na fila.
class ItemListaEspera {
  const ItemListaEspera({
    required this.entrada,
    required this.servico,
    required this.paciente,
    required this.posicao,
  });

  final ListaEspera entrada;
  final Servico servico;
  final Usuario paciente;

  /// 1 = primeiro da fila. 0 = não está mais na fila (atendido/desistiu).
  final int posicao;

  int get id => entrada.id;
}
