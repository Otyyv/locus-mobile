import '../models/enums.dart';
import '../models/usuario.dart';
import '../models/visoes/agendamento_detalhado.dart';
import 'formatadores.dart';
import 'regras_negocio.dart';

/// Um alerta para tocar agora no celular (som e vibração do Vitta).
class AlertaAtendimento {
  const AlertaAtendimento({
    required this.id,
    required this.titulo,
    required this.texto,
  });

  final int id;
  final String titulo;
  final String texto;
}

/// Títulos discretos: o alerta aparece na tela de bloqueio, então não
/// mostram o nome do serviço de saúde (mesmo cuidado dos lembretes).
const tituloChegadaPrestador = 'Paciente chegou – Clínica-escola UNIT';
const tituloCheckinConfirmado = 'Check-in confirmado – Clínica-escola UNIT';

/// Quanto falta para o atendimento começar, em texto para o paciente.
///
/// - 12 minutos antes: "Seu atendimento começa em 12 min (às 14:00)."
/// - Na hora ou atrasado: "Seu atendimento começa em instantes."
String tempoDeEspera(DateTime inicio, DateTime agora) {
  final minutos = (inicio.difference(agora).inSeconds / 60).ceil();
  if (minutos <= 0) return 'Seu atendimento começa em instantes.';
  final hora = Formatadores.hora(inicio);
  if (minutos < 60) {
    return 'Seu atendimento começa em $minutos min (às $hora).';
  }
  if (minutos >= 24 * 60) {
    return 'Seu atendimento é em ${Formatadores.dataCurta(inicio)}, '
        'às $hora.';
  }
  final h = minutos ~/ 60;
  final m = minutos % 60;
  final duracao = m == 0 ? '${h}h' : '${h}h${m.toString().padLeft(2, '0')}';
  return 'Seu atendimento começa em $duracao (às $hora).';
}

/// Texto do alerta (e do aviso) para o prestador quando o paciente toca
/// em "Cheguei".
String textoChegadaPrestador(AgendamentoDetalhado a) =>
    '${a.paciente.primeiroNome} chegou para o atendimento das '
    '${Formatadores.hora(a.inicio)}. Leia o QR Code para confirmar o '
    'check-in.';

/// Texto do alerta para o paciente quando o prestador confirma o check-in.
String textoCheckinConfirmado(AgendamentoDetalhado a, DateTime agora) =>
    'Sua chegada foi confirmada. ${tempoDeEspera(a.inicio, agora)}';

/// Mensagem quando o atendimento não tem o código do QR (não deveria
/// acontecer: todo agendamento ganha um código).
const mensagemChegadaInvalida =
    'Não foi possível avisar a chegada. Atualize a tela e tente de novo.';

/// Por que o "Cheguei" foi recusado (mesma janela do check-in: de 1 hora
/// antes até 30 minutos depois do início).
String motivoChegadaRecusada(
  StatusAgendamento status,
  DateTime inicio,
  DateTime agora,
) {
  if (!status.isAtivo) {
    return 'Este atendimento está como "${status.label}".';
  }
  final abertura = inicio.subtract(RegrasNegocio.checkinAbreAntes);
  if (agora.isBefore(abertura)) {
    return 'Você pode avisar a chegada a partir das '
        '${Formatadores.hora(abertura)} de ${Formatadores.dataCurta(abertura)}.';
  }
  return 'O horário deste atendimento já passou.';
}

// ---------------------------------------------------------------------
// Alertas entre dois celulares (Supabase Realtime, "Broadcast").
//
// O Broadcast manda uma mensagem curta de um celular para os outros que
// estão "ouvindo" o mesmo canal. Não grava nada no banco e não precisa de
// migração. A mensagem leva só o tipo e o número do agendamento; quem
// recebe busca o atendimento no banco e confere se é mesmo dele.
// ---------------------------------------------------------------------

/// Nome do evento das mensagens de alerta.
const eventoAlerta = 'alerta';

/// Canal ouvido pelos prestadores de um serviço ("paciente chegou").
String canalDoServico(int idInstituicaoServico) =>
    'vitta-servico-$idInstituicaoServico';

/// Canal ouvido pelo celular de um paciente ("check-in confirmado").
String canalDoPaciente(int idUsuario) => 'vitta-paciente-$idUsuario';

/// Tipos de mensagem.
const tipoChegada = 'chegada';
const tipoCheckin = 'checkin';

Map<String, dynamic> mensagemAlerta(String tipo, int idAgendamento) => {
  'tipo': tipo,
  'id_agendamento': idAgendamento,
};

/// Lê uma mensagem recebida. Aceita o formato com o conteúdo dentro de
/// "payload" (como o Supabase entrega) ou direto. `null` se não for nossa.
({String tipo, int idAgendamento})? lerMensagemAlerta(
  Map<String, dynamic> recebido,
) {
  final dentro = recebido['payload'];
  final m = dentro is Map ? dentro : recebido;
  final tipo = m['tipo'];
  final id = m['id_agendamento'];
  if (tipo is! String || id is! int) return null;
  if (tipo != tipoChegada && tipo != tipoCheckin) return null;
  return (tipo: tipo, idAgendamento: id);
}

/// Decide se uma mudança no agendamento gera alerta para quem está usando
/// o app. Função pura, para ser testada sem o celular e sem o banco.
///
/// - [chegadaNova]: o paciente acabou de tocar em "Cheguei".
/// - [checkinNovo]: o prestador acabou de ler o QR (check-in confirmado).
/// - [idOfertaPrestador]: o serviço em que o prestador logado atende.
AlertaAtendimento? alertaParaMudanca({
  required AgendamentoDetalhado atendimento,
  required bool chegadaNova,
  required bool checkinNovo,
  required Usuario usuario,
  int? idOfertaPrestador,
  required DateTime agora,
}) {
  // Ids das notificações precisam caber em 32 bits e não podem bater com
  // os dos lembretes (que terminam em 1 a 4).
  final base = (atendimento.id % 100000000) * 10;

  if (usuario.tipoUsuario.isPrestador) {
    final doMeuServico =
        idOfertaPrestador != null && atendimento.oferta.id == idOfertaPrestador;
    if (doMeuServico && chegadaNova && !checkinNovo) {
      return AlertaAtendimento(
        id: base + 7,
        titulo: tituloChegadaPrestador,
        texto: textoChegadaPrestador(atendimento),
      );
    }
    return null;
  }

  if (atendimento.paciente.id == usuario.id && checkinNovo) {
    return AlertaAtendimento(
      id: base + 8,
      titulo: tituloCheckinConfirmado,
      texto: textoCheckinConfirmado(atendimento, agora),
    );
  }
  return null;
}
