import 'package:intl/intl.dart';

import '../models/enums.dart';
import '../models/instituicao_servico.dart';

/// Funções de formatação em português (datas, horas e valores).
/// Requer `initializeDateFormatting('pt_BR')`, chamado no main.dart.
class Formatadores {
  Formatadores._();

  static const _locale = 'pt_BR';

  /// "12/10"
  static String dataCurta(DateTime d) => DateFormat('dd/MM', _locale).format(d);

  /// "12/10/2026"
  static String data(DateTime d) => DateFormat('dd/MM/yyyy', _locale).format(d);

  /// "seg, 12 out"
  static String dataComDiaSemana(DateTime d) =>
      DateFormat('EEE, dd MMM', _locale).format(d).replaceAll('.', '');

  /// "segunda-feira, 12 de outubro"
  static String dataPorExtenso(DateTime d) =>
      DateFormat("EEEE, d 'de' MMMM", _locale).format(d);

  /// "seg" (para a faixa de datas)
  static String diaSemanaCurto(DateTime d) =>
      DateFormat('EEE', _locale).format(d).replaceAll('.', '');

  /// "out"
  static String mesCurto(DateTime d) =>
      DateFormat('MMM', _locale).format(d).replaceAll('.', '');

  /// "14:00"
  static String hora(DateTime d) => DateFormat('HH:mm', _locale).format(d);

  /// "12/10 às 14:00"
  static String dataHora(DateTime d) => '${dataCurta(d)} às ${hora(d)}';

  /// "R$ 25,00"
  static String moeda(double valor) =>
      NumberFormat.currency(locale: _locale, symbol: r'R$').format(valor);

  /// "Gratuito" ou "Preço social • R$ 25,00"
  static String custo(InstituicaoServico oferta) {
    if (oferta.tipoCusto == TipoCusto.gratuito || oferta.valor == null) {
      return oferta.tipoCusto.label;
    }
    return '${oferta.tipoCusto.label} • ${moeda(oferta.valor!)}';
  }

  /// "há 5 min", "há 2 h", "ontem", "12/10"
  static String tempoRelativo(DateTime d) {
    final diferenca = DateTime.now().difference(d);
    if (diferenca.inMinutes < 1) return 'agora';
    if (diferenca.inMinutes < 60) return 'há ${diferenca.inMinutes} min';
    if (diferenca.inHours < 24) return 'há ${diferenca.inHours} h';
    if (diferenca.inDays == 1) return 'ontem';
    return dataCurta(d);
  }

  /// Mesmo dia do calendário (ignora a hora).
  static bool mesmoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
