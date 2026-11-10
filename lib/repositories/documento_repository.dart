import 'dart:typed_data';

/// Documentos que o paciente envia antes da consulta (Parte 2).
/// Hoje: só o encaminhamento, em foto.
/// Erros são lançados como `RepositoryException`.
abstract interface class DocumentoRepository {
  /// Tamanho máximo aceito para a foto.
  static const tamanhoMaximoBytes = 5 * 1024 * 1024; // 5 MB

  /// Envia a foto do encaminhamento ligada a um agendamento.
  /// Na API, será um envio HTTPS (multipart) para o servidor.
  Future<void> enviarEncaminhamento({
    required int idAgendamento,
    required String nomeArquivo,
    required Uint8List bytes,
  });

  /// O agendamento já tem encaminhamento enviado?
  Future<bool> temEncaminhamento(int idAgendamento);
}
