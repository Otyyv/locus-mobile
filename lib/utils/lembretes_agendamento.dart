import '../models/enums.dart';
import '../models/visoes/agendamento_detalhado.dart';
import 'formatadores.dart';
import 'regras_negocio.dart';

/// Um lembrete a ser mostrado como notificação no celular.
class LembreteAgendado {
  const LembreteAgendado({
    required this.id,
    required this.quando,
    required this.titulo,
    required this.texto,
  });

  final int id;
  final DateTime quando;
  final String titulo;
  final String texto;
}

/// Título discreto: a notificação aparece na tela de bloqueio, então não
/// mostra o nome do serviço de saúde (mesmo cuidado do calendário).
const tituloLembrete = 'Lembrete de atendimento – Clínica-escola UNIT';

/// Lembretes do dia do atendimento: 1 hora antes (o mesmo momento em que o
/// check-in abre) e 15 minutos antes.
const lembreteNoDia = Duration(hours: 1);
const lembreteUltimoAviso = Duration(minutes: 15);

/// O lembrete da véspera toca 2 horas ANTES do fim do prazo para cancelar
/// (24h antes do atendimento). Se tocasse em cima do prazo, chegaria tarde:
/// o Android atrasa um pouco as notificações para economizar bateria.
const margemLembreteVespera = Duration(hours: 2);

/// Parte 3: calcula os lembretes dos agendamentos ativos e futuros.
///
/// - Quando a confirmação de presença abre (48h antes), se ainda não
///   foi confirmada.
/// - Na véspera (26h antes), 2 horas antes do fim do prazo para cancelar.
/// - No dia: 1 hora antes (quando o check-in abre) e 15 minutos antes.
///
/// Todos tocam o som e a vibração dos alertas do Vitta.
///
/// Função pura (recebe o "agora"), para ser testada sem o celular.
List<LembreteAgendado> calcularLembretes(
  List<AgendamentoDetalhado> agendamentos,
  DateTime agora,
) {
  final lembretes = <LembreteAgendado>[];
  for (final a in agendamentos) {
    if (!a.status.isAtivo || !a.inicio.isAfter(agora)) continue;
    final quando =
        '${Formatadores.dataCurta(a.inicio)} às ${Formatadores.hora(a.inicio)}';
    // Ids de notificação precisam caber em 32 bits.
    final base = (a.id % 100000000) * 10;

    final abreConfirmacao = a.inicio.subtract(
      RegrasNegocio.janelaConfirmacaoPresenca,
    );
    if (a.status == StatusAgendamento.agendado &&
        abreConfirmacao.isAfter(agora)) {
      lembretes.add(
        LembreteAgendado(
          id: base + 1,
          quando: abreConfirmacao,
          titulo: tituloLembrete,
          texto:
              'A confirmação de presença do seu atendimento de $quando já '
              'está aberta. Confirme pelo app Vitta.',
        ),
      );
    }

    final prazoCancelar = a.inicio.subtract(
      RegrasNegocio.antecedenciaMinimaCancelamento,
    );
    final vespera = prazoCancelar.subtract(margemLembreteVespera);
    if (vespera.isAfter(agora)) {
      lembretes.add(
        LembreteAgendado(
          id: base + 2,
          quando: vespera,
          titulo: tituloLembrete,
          texto:
              'Seu atendimento é amanhã, $quando. Se não puder ir, cancele '
              'pelo app até as ${Formatadores.hora(prazoCancelar)} de hoje '
              'para liberar a vaga.',
        ),
      );
    }

    // No dia do atendimento: quando o check-in abre (1 hora antes)...
    final umaHoraAntes = a.inicio.subtract(lembreteNoDia);
    if (umaHoraAntes.isAfter(agora)) {
      lembretes.add(
        LembreteAgendado(
          id: base + 3,
          quando: umaHoraAntes,
          titulo: tituloLembrete,
          texto:
              'Seu atendimento começa em 1 hora, às '
              '${Formatadores.hora(a.inicio)}. Ao chegar à clínica, toque em '
              '"Cheguei à clínica" no app.',
        ),
      );
    }

    // ...e o último aviso, 15 minutos antes.
    final ultimoAviso = a.inicio.subtract(lembreteUltimoAviso);
    if (ultimoAviso.isAfter(agora)) {
      lembretes.add(
        LembreteAgendado(
          id: base + 4,
          quando: ultimoAviso,
          titulo: tituloLembrete,
          texto:
              'Seu atendimento começa em 15 minutos, às '
              '${Formatadores.hora(a.inicio)}.',
        ),
      );
    }
  }
  return lembretes;
}
