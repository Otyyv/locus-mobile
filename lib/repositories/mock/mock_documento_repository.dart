import 'dart:typed_data';

import '../documento_repository.dart';
import '../repository_exception.dart';

/// Versão de demonstração: guarda as fotos na memória do app.
/// Quando a API existir, a versão HTTPS envia para o servidor.
class MockDocumentoRepository implements DocumentoRepository {
  MockDocumentoRepository({this.atraso = const Duration(milliseconds: 600)});

  /// Simula o tempo de envio pela rede.
  final Duration atraso;

  final _encaminhamentos = <int, ({String nome, Uint8List bytes})>{};

  @override
  Future<void> enviarEncaminhamento({
    required int idAgendamento,
    required String nomeArquivo,
    required Uint8List bytes,
  }) async {
    await Future<void>.delayed(atraso);
    if (bytes.isEmpty) {
      throw const RepositoryException('A foto está vazia. Tente de novo.');
    }
    if (bytes.lengthInBytes > DocumentoRepository.tamanhoMaximoBytes) {
      throw const RepositoryException(
        'A foto passou de 5 MB. Tire outra foto.',
      );
    }
    _encaminhamentos[idAgendamento] = (nome: nomeArquivo, bytes: bytes);
  }

  @override
  Future<bool> temEncaminhamento(int idAgendamento) async =>
      _encaminhamentos.containsKey(idAgendamento);
}
