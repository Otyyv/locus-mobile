import '../models/aviso.dart';

/// Avisos dentro do app (substituem as mensagens de WhatsApp).
abstract class AvisoRepository {
  /// Mais recentes primeiro.
  Future<List<Aviso>> listar(int idUsuario);

  Future<void> marcarComoLido(int idAviso);

  Future<void> marcarTodosComoLidos(int idUsuario);
}
