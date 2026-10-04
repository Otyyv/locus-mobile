/// Tabela `horario_disponivel`: um intervalo de tempo genérico
/// (ex.: 12/10 das 14:00 às 15:00). Vários serviços podem usar o mesmo.
class HorarioDisponivel {
  const HorarioDisponivel({
    required this.id,
    required this.data,
    required this.horaInicio,
    required this.horaFim,
  });

  final int id;

  /// Apenas a data (hora zerada).
  final DateTime data;

  /// Horas no formato "HH:mm" (ex.: "14:00").
  final String horaInicio;
  final String horaFim;

  /// Data + hora de início juntas, útil para comparar com "agora".
  DateTime get inicio => _juntar(data, horaInicio);
  DateTime get fim => _juntar(data, horaFim);

  static DateTime _juntar(DateTime data, String hora) {
    final partes = hora.split(':');
    return DateTime(
      data.year,
      data.month,
      data.day,
      int.parse(partes[0]),
      int.parse(partes[1]),
    );
  }

  factory HorarioDisponivel.fromJson(Map<String, dynamic> json) =>
      HorarioDisponivel(
        id: json['id_horario'] as int,
        data: DateTime.parse(json['data'] as String), // "2026-10-12"
        // A API Spring pode mandar "14:00:00"; guardamos só "14:00".
        horaInicio: (json['hora_inicio'] as String).substring(0, 5),
        horaFim: (json['hora_fim'] as String).substring(0, 5),
      );

  Map<String, dynamic> toJson() => {
        'id_horario': id,
        'data': data.toIso8601String().substring(0, 10),
        'hora_inicio': horaInicio,
        'hora_fim': horaFim,
      };
}
