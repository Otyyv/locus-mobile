import 'dart:typed_data';

/// Foto escolhida pelo paciente (câmera ou galeria), ainda no aparelho.
/// Guarda os bytes para mostrar a miniatura e enviar depois.
class FotoAnexada {
  const FotoAnexada({required this.nome, required this.bytes});

  final String nome;
  final Uint8List bytes;

  /// Tamanho em KB, para mostrar ao paciente.
  int get tamanhoKb => (bytes.lengthInBytes / 1024).ceil();
}
