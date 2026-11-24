import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/enums.dart';
import '../../providers/agenda_prestador_provider.dart';
import '../../providers/sessao_provider.dart';
import '../../routes/rotas.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/formatadores.dart';
import '../../widgets/agendamento_card.dart';
import '../../widgets/estado_tela.dart';
import '../../widgets/faixa_datas.dart';
import '../../widgets/status_chip.dart';

/// Aba "Agenda" do prestador: atendimentos do dia escolhido.
class AgendaScreen extends StatefulWidget {
  const AgendaScreen({super.key});

  /// Quantos dias para trás e para frente aparecem na faixa de datas.
  static const diasAntes = 14;
  static const diasDepois = 14;

  @override
  State<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends State<AgendaScreen> {
  late final List<DateTime> _dias;

  // Abre a faixa de datas já rolada até "hoje" (deixando 1 dia à esquerda).
  final _rolagem = ScrollController(
    initialScrollOffset: (AgendaScreen.diasAntes - 1) * FaixaDatas.larguraItem,
  );

  @override
  void initState() {
    super.initState();
    final agora = DateTime.now();
    _dias = [
      for (var i = -AgendaScreen.diasAntes; i <= AgendaScreen.diasDepois; i++)
        DateTime(agora.year, agora.month, agora.day + i),
    ];
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<AgendaPrestadorProvider>().carregar(),
    );
  }

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  void _irParaHoje(AgendaPrestadorProvider agenda) {
    agenda.irParaHoje();
    _rolagem.animateTo(
      (AgendaScreen.diasAntes - 1) * FaixaDatas.larguraItem,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  /// Abre a câmera e, na volta, recarrega a agenda para mostrar quem chegou.
  Future<void> _lerCheckin(AgendaPrestadorProvider agenda) async {
    await context.push(Rotas.prestadorCheckin);
    if (mounted) agenda.carregar();
  }

  @override
  Widget build(BuildContext context) {
    final agenda = context.watch<AgendaPrestadorProvider>();
    final servico = context.watch<SessaoProvider>().servicoDoPrestador;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Agenda'),
            if (servico != null)
              Text(servico.servico.nome, style: AppTextStyles.legenda),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => _irParaHoje(agenda),
            child: const Text('Hoje'),
          ),
          IconButton(
            tooltip: 'Ler QR Code (check-in)',
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () => _lerCheckin(agenda),
          ),
          IconButton(
            tooltip: 'Horários de atendimento',
            icon: const Icon(Icons.edit_calendar_outlined),
            onPressed: () => context.push(Rotas.prestadorHorarios),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FaixaDatas(
            dias: _dias,
            selecionado: agenda.dia,
            controller: _rolagem,
            onSelecionar: agenda.selecionarDia,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: Text(
              Formatadores.dataPorExtenso(agenda.dia),
              style: AppTextStyles.corpoForte,
            ),
          ),
          if (agenda.atendimentos.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Text(_resumo(agenda), style: AppTextStyles.legenda),
            ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(child: _lista(agenda)),
        ],
      ),
    );
  }

  /// Ex.: "4 atendimentos • 1 confirmado • 1 aguardando registro"
  String _resumo(AgendaPrestadorProvider agenda) {
    final lista = agenda.atendimentos
        .where((a) => a.status != StatusAgendamento.cancelado)
        .toList();
    final confirmados = lista
        .where((a) => a.status == StatusAgendamento.confirmado && a.isFuturo)
        .length;
    final pendentes = lista.where((a) => a.podeRegistrarAtendimento).length;
    final chegaram = lista
        .where((a) => a.agendamento.fezCheckin && a.status.isAtivo)
        .length;

    final partes = [
      lista.length == 1 ? '1 atendimento' : '${lista.length} atendimentos',
      if (confirmados > 0)
        confirmados == 1 ? '1 confirmado' : '$confirmados confirmados',
      if (chegaram > 0) chegaram == 1 ? '1 chegou' : '$chegaram chegaram',
      if (pendentes > 0) '$pendentes aguardando registro',
    ];
    return partes.join(' • ');
  }

  Widget _lista(AgendaPrestadorProvider agenda) {
    if (agenda.carregando && agenda.atendimentos.isEmpty) {
      return const EstadoCarregando();
    }
    if (agenda.erro != null) {
      return EstadoErro(
        mensagem: agenda.erro!,
        onTentarNovamente: agenda.carregar,
      );
    }

    return RefreshIndicator(
      onRefresh: agenda.carregar,
      child: agenda.atendimentos.isEmpty
          ? ListView(
              children: const [
                EstadoVazio(
                  icone: Icons.event_available,
                  titulo: 'Nenhum atendimento neste dia',
                  mensagem: 'Escolha outra data na faixa acima.',
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.lg,
              ),
              itemCount: agenda.atendimentos.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, i) {
                final a = agenda.atendimentos[i];
                final chegou = a.agendamento.dataCheckin;
                return AgendamentoCard(
                  agendamento: a,
                  mostrarPaciente: true,
                  // Check-in por QR Code: mostra a hora em que o paciente
                  // chegou, no espaço de "ações" do cartão.
                  acoes: chegou == null
                      ? null
                      : Align(
                          alignment: Alignment.centerLeft,
                          child: StatusChip(
                            label: 'Chegou às ${Formatadores.hora(chegou)}',
                            tom: StatusTom.sucesso,
                            icone: Icons.how_to_reg,
                          ),
                        ),
                  onTap: () => context.push(Rotas.prestadorAtendimento(a.id)),
                );
              },
            ),
    );
  }
}
