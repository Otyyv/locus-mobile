/// "Adicionar ao calendário" da tela de sucesso do agendamento (Parte 2).
///
/// A montagem do evento recebe só textos e datas, sem depender dos models.
/// Assim continua valendo quando os dados vierem da API.
///
/// LGPD: o calendário pessoal costuma sincronizar com a nuvem e aparecer em
/// notificações. Por isso o título é discreto, e o nome do serviço vai só
/// na descrição.
library;

import 'package:add_2_calendar/add_2_calendar.dart';

const tituloEventoAgendamento = 'Atendimento – Clínica-escola UNIT';

/// Duração usada quando o horário não informa a hora de fim.
const duracaoPadraoAtendimento = Duration(hours: 1);

/// Monta o evento do agendamento para o calendário do celular.
Event montarEventoAgendamento({
  required String servico,
  required String instituicao,
  required DateTime inicio,
  DateTime? fim,
  String? endereco,
  String? profissional,
}) {
  final descricao = StringBuffer()
    ..writeln('Serviço: $servico')
    ..writeln('Local: $instituicao');
  if (profissional != null && profissional.trim().isNotEmpty) {
    descricao.writeln('Profissional: ${profissional.trim()}');
  }
  descricao.write('Confirme sua presença pelo app Locus.');

  final temEndereco = endereco != null && endereco.trim().isNotEmpty;
  return Event(
    title: tituloEventoAgendamento,
    description: descricao.toString(),
    location: temEndereco ? '$instituicao – ${endereco.trim()}' : instituicao,
    startDate: inicio,
    endDate: fim ?? inicio.add(duracaoPadraoAtendimento),
  );
}

/// Abre a tela de "novo evento" do calendário do celular, já preenchida.
/// A pessoa confirma lá; o app não lê nem grava o calendário sozinho.
/// Devolve `false` se não houver app de calendário para abrir.
Future<bool> adicionarAoCalendario(Event evento) =>
    Add2Calendar.addEvent2Cal(evento);
