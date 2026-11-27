import 'package:locus_mobile/data/mock_database.dart';
import 'package:locus_mobile/models/enums.dart';
import 'package:locus_mobile/models/horario_disponivel.dart';
import 'package:locus_mobile/models/servico_horario.dart';

// Funções usadas por mais de um arquivo de teste.

/// Agora, sem segundos (os horários do app só têm hora e minuto).
DateTime agoraSemSegundos() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day, n.hour, n.minute);
}

/// Cria um horário LIVRE (disponível, sem paciente) no serviço [idOferta],
/// começando em [inicio], e devolve o id dele. Serve para os testes não
/// dependerem de haver horário livre na hora em que rodam.
int criarHorarioLivre(MockDatabase db, int idOferta, DateTime inicio) {
  String hora(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:'
      '${d.minute.toString().padLeft(2, '0')}';
  final horario = HorarioDisponivel(
    id: db.novoId(),
    data: DateTime(inicio.year, inicio.month, inicio.day),
    horaInicio: hora(inicio),
    horaFim: hora(inicio.add(const Duration(hours: 1))),
  );
  db.horarios.add(horario);
  final vaga = ServicoHorario(
    id: db.novoId(),
    idInstituicaoServico: idOferta,
    idHorario: horario.id,
    idProfissional: null,
    status: StatusServicoHorario.disponivel,
  );
  db.servicoHorarios.add(vaga);
  return vaga.id;
}

/// Muda o horário do agendamento [idAgendamento] para começar em [inicio].
///
/// Cria um horário novo só para ele (os outros serviços que usam o
/// horário antigo não mudam). Serve para testar regras que dependem da
/// hora, como a janela do check-in, sem depender do dia em que o teste roda.
void moverAtendimento(MockDatabase db, int idAgendamento, DateTime inicio) {
  String hora(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:'
      '${d.minute.toString().padLeft(2, '0')}';
  final novoHorario = HorarioDisponivel(
    id: db.novoId(),
    data: DateTime(inicio.year, inicio.month, inicio.day),
    horaInicio: hora(inicio),
    horaFim: hora(inicio.add(const Duration(hours: 1))),
  );
  db.horarios.add(novoHorario);

  final agendamento = db.agendamento(idAgendamento);
  final sh = db.servicoHorario(agendamento.idServicoHorario);
  db.atualizarServicoHorario(
    ServicoHorario(
      id: sh.id,
      idInstituicaoServico: sh.idInstituicaoServico,
      idHorario: novoHorario.id,
      idProfissional: sh.idProfissional,
      status: sh.status,
    ),
  );
}
