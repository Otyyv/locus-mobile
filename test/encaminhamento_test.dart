import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:locus_mobile/models/visoes/foto_anexada.dart';
import 'package:locus_mobile/repositories/documento_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_documento_repository.dart';
import 'package:locus_mobile/repositories/repository_exception.dart';

void main() {
  late MockDocumentoRepository repositorio;

  setUp(() => repositorio = MockDocumentoRepository(atraso: Duration.zero));

  test('foto enviada fica ligada ao agendamento', () async {
    await repositorio.enviarEncaminhamento(
      idAgendamento: 10,
      nomeArquivo: 'encaminhamento.jpg',
      bytes: Uint8List.fromList([1, 2, 3]),
    );
    expect(await repositorio.temEncaminhamento(10), isTrue);
    expect(await repositorio.temEncaminhamento(11), isFalse);
  });

  test('foto vazia é recusada', () async {
    await expectLater(
      repositorio.enviarEncaminhamento(
        idAgendamento: 10,
        nomeArquivo: 'vazia.jpg',
        bytes: Uint8List(0),
      ),
      throwsA(isA<RepositoryException>()),
    );
    expect(await repositorio.temEncaminhamento(10), isFalse);
  });

  test('foto acima de 5 MB é recusada', () async {
    await expectLater(
      repositorio.enviarEncaminhamento(
        idAgendamento: 10,
        nomeArquivo: 'grande.jpg',
        bytes: Uint8List(DocumentoRepository.tamanhoMaximoBytes + 1),
      ),
      throwsA(isA<RepositoryException>()),
    );
  });

  test('enviar de novo substitui a foto anterior', () async {
    for (final nome in ['primeira.jpg', 'segunda.jpg']) {
      await repositorio.enviarEncaminhamento(
        idAgendamento: 10,
        nomeArquivo: nome,
        bytes: Uint8List.fromList([1]),
      );
    }
    expect(await repositorio.temEncaminhamento(10), isTrue);
  });

  test('tamanho em KB arredonda para cima', () {
    final foto = FotoAnexada(nome: 'x.jpg', bytes: Uint8List(1500));
    expect(foto.tamanhoKb, 2);
  });
}
