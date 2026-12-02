import 'dart:math';

import '../models/agendamento.dart';

/// O que foi lido de dentro de um QR Code de check-in.
class LeituraCheckin {
  const LeituraCheckin({required this.idAgendamento, required this.codigo});

  final int idAgendamento;
  final String codigo;
}

/// Monta e lê o texto que vai dentro do QR Code do check-in:
///
///     locus:checkin:<id_agendamento>:<codigo>
///
/// O `codigo` é aleatório: sem ele, daria para "adivinhar" o QR de outra
/// pessoa trocando só o número do agendamento. Nenhum dado pessoal vai no
/// QR. Veja docs/propostas/checkin-qrcode.md.
class CheckinQr {
  CheckinQr._();

  static const _prefixo = 'locus:checkin:';

  /// Letras e números sem os que se confundem (0/O, 1/I/L).
  static const _alfabeto = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  static const tamanhoCodigo = 8;

  /// Gera um código novo para um agendamento.
  static String novoCodigo([Random? aleatorio]) {
    final r = aleatorio ?? Random.secure();
    return String.fromCharCodes([
      for (var i = 0; i < tamanhoCodigo; i++)
        _alfabeto.codeUnitAt(r.nextInt(_alfabeto.length)),
    ]);
  }

  /// Texto do QR de um agendamento. Lança [StateError] se o agendamento
  /// não tiver código (ex.: veio do Supabase, que ainda não tem a coluna).
  static String conteudo(Agendamento agendamento) {
    final codigo = agendamento.codigoCheckin;
    if (codigo == null) {
      throw StateError('Este agendamento não tem código de check-in.');
    }
    return '$_prefixo${agendamento.id}:$codigo';
  }

  /// Lê o texto de um QR. Devolve `null` se não for um QR de check-in do
  /// Vitta (ex.: o QR de um site, de um boleto...).
  static LeituraCheckin? ler(String texto) {
    final limpo = texto.trim();
    if (!limpo.startsWith(_prefixo)) return null;

    final partes = limpo.substring(_prefixo.length).split(':');
    if (partes.length != 2) return null;

    final id = int.tryParse(partes[0]);
    final codigo = partes[1];
    final codigoValido =
        codigo.length == tamanhoCodigo &&
        codigo.split('').every(_alfabeto.contains);
    if (id == null || id <= 0 || !codigoValido) return null;

    return LeituraCheckin(idAgendamento: id, codigo: codigo);
  }
}
