import 'package:flutter_test/flutter_test.dart';
import 'package:locus_mobile/utils/busca_texto.dart';

void main() {
  group('normalizarBusca', () {
    test('tira acentos e deixa minúsculo', () {
      expect(normalizarBusca('Estética FACIAL'), 'estetica facial');
    });

    test('remove espaços sobrando', () {
      expect(normalizarBusca('  fisio    adulto  '), 'fisio adulto');
    });

    test('troca ç e ñ', () {
      expect(normalizarBusca('Avaliação Niño'), 'avaliacao nino');
    });
  });

  group('correspondeBusca', () {
    const texto = 'Fisioterapia ortopédica Atendimento para adultos';

    test('busca vazia aceita tudo', () {
      expect(correspondeBusca(texto, ''), isTrue);
      expect(correspondeBusca(texto, '   '), isTrue);
    });

    test('ignora acentos e maiúsculas', () {
      expect(correspondeBusca(texto, 'ORTOPEDICA'), isTrue);
    });

    test('aceita palavras fora de ordem', () {
      expect(correspondeBusca(texto, 'adultos fisio'), isTrue);
    });

    test('exige todas as palavras', () {
      expect(correspondeBusca(texto, 'fisio criança'), isFalse);
    });

    test('aceita pedaço de palavra', () {
      expect(correspondeBusca(texto, 'fisio'), isTrue);
    });
  });
}
