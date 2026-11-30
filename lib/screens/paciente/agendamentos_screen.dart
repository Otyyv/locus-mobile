import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/enums.dart';
import '../../models/visoes/agendamento_detalhado.dart';
import '../../models/visoes/item_lista_espera.dart';
import '../../providers/agendamentos_paciente_provider.dart';
import '../../providers/avisos_provider.dart';
import '../../providers/servicos_provider.dart';
import '../../repositories/chegada_repository.dart';
import '../../repositories/repository_exception.dart';
import '../../routes/rotas.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/formatadores.dart';
import '../../utils/regras_negocio.dart';
import '../../widgets/agendamento_card.dart';
import '../../widgets/aviso_agendamentos_salvos.dart';
import '../../widgets/estado_tela.dart';
import '../../widgets/locus_button.dart';
import '../../widgets/locus_card.dart';
import '../../widgets/status_chip.dart';
import 'checkin_qr_sheet.dart';

/// Aba "Agendamentos": próximos (com ações), anteriores e listas de espera.
class AgendamentosScreen extends StatefulWidget {
  const AgendamentosScreen({super.key});

  @override
  State<AgendamentosScreen> createState() => _AgendamentosScreenState();
}

class _AgendamentosScreenState extends State<AgendamentosScreen> {
  /// Ação em andamento, ex.: "cancelar-1042" (mostra "carregando" no botão certo).
  String? _processando;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<AgendamentosPacienteProvider>().carregar(),
    );
  }

  /// Executa uma ação, mostra o resultado e atualiza as outras telas.
  Future<void> _executar(
    String chave,
    Future<void> Function() acao,
    String sucesso,
  ) async {
    setState(() => _processando = chave);
    final mensageiro = ScaffoldMessenger.of(context);
    final agenda = context.read<AgendamentosPacienteProvider>();
    try {
      await acao();
      mensageiro.showSnackBar(
        SnackBar(
          content: Text(
            agenda.ultimaAcaoNaFila
                ? AgendamentosPacienteProvider.mensagemNaFila
                : sucesso,
          ),
        ),
      );
      if (mounted) {
        context.read<AvisosProvider>().carregar();
        context.read<ServicosProvider>().carregar();
      }
    } on RepositoryException catch (e) {
      mensageiro.showSnackBar(SnackBar(content: Text(e.mensagem)));
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Future<bool> _perguntar(String titulo, String mensagem, String acao) async {
    final resposta = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titulo),
        content: Text(mensagem),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Voltar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(acao),
          ),
        ],
      ),
    );
    return resposta ?? false;
  }

  Future<void> _confirmarPresenca(AgendamentoDetalhado a) {
    final provider = context.read<AgendamentosPacienteProvider>();
    return _executar(
      'confirmar-${a.id}',
      () => provider.confirmarPresenca(a.id),
      'Presença confirmada. Até lá!',
    );
  }

  Future<void> _cancelar(AgendamentoDetalhado a) async {
    final provider = context.read<AgendamentosPacienteProvider>();
    final ok = await _perguntar(
      'Cancelar agendamento?',
      '${a.servico.nome} em ${Formatadores.dataHora(a.inicio)}.\n\n'
          'O horário será liberado para outra pessoa.',
      'Cancelar agendamento',
    );
    if (!ok) return;
    await _executar(
      'cancelar-${a.id}',
      () => provider.cancelar(a.id),
      'Agendamento cancelado.',
    );
  }

  Future<void> _sairDaFila(ItemListaEspera item) async {
    final provider = context.read<AgendamentosPacienteProvider>();
    final ok = await _perguntar(
      'Sair da lista de espera?',
      'Você perderá sua posição na fila de ${item.servico.nome}.',
      'Sair da fila',
    );
    if (!ok) return;
    await _executar(
      'fila-${item.id}',
      () => provider.sairDaFila(item.id),
      'Você saiu da lista de espera.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AgendamentosPacienteProvider>();

    // DefaultTabController liga as sub-abas (TabBar) ao conteúdo (TabBarView).
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Agendamentos'),
          bottom: TabBar(
            tabs: [
              Tab(text: 'Próximos (${provider.proximos.length})'),
              const Tab(text: 'Anteriores'),
              Tab(text: 'Espera (${provider.filas.length})'),
            ],
          ),
        ),
        body: Column(
          children: [
            const AvisoAgendamentosSalvos(
              margem: EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                0,
              ),
            ),
            Expanded(child: _corpo(provider)),
          ],
        ),
      ),
    );
  }

  Widget _corpo(AgendamentosPacienteProvider provider) {
    if (provider.carregando && !provider.carregouAlgo) {
      return const EstadoCarregando();
    }
    if (provider.erro != null && !provider.carregouAlgo) {
      return EstadoErro(
        mensagem: provider.erro!,
        onTentarNovamente: provider.carregar,
      );
    }

    return TabBarView(
      children: [
        _lista(
          provider,
          vazio: const EstadoVazio(
            icone: Icons.event_available,
            titulo: 'Nenhum atendimento marcado',
            mensagem: 'Escolha um serviço na aba Serviços para agendar.',
          ),
          itens: [
            for (final a in provider.proximos)
              AgendamentoCard(agendamento: a, acoes: _acoesProximo(a)),
          ],
        ),
        _lista(
          provider,
          vazio: const EstadoVazio(
            icone: Icons.history,
            titulo: 'Sem histórico',
            mensagem: 'Seus atendimentos anteriores aparecerão aqui.',
          ),
          itens: [
            // O check-in vale até 30 min depois do início: quem está
            // atrasado já vê o atendimento aqui, e o botão também aparece.
            for (final a in provider.anteriores)
              AgendamentoCard(agendamento: a, acoes: _checkin(a)),
          ],
        ),
        _lista(
          provider,
          vazio: const EstadoVazio(
            icone: Icons.hourglass_empty,
            titulo: 'Você não está em nenhuma fila',
            mensagem:
                'Quando um serviço estiver sem vagas, você pode entrar '
                'na lista de espera pela ficha do serviço.',
          ),
          itens: [for (final item in provider.filas) _filaCard(item)],
        ),
      ],
    );
  }

  Widget _lista(
    AgendamentosPacienteProvider provider, {
    required Widget vazio,
    required List<Widget> itens,
  }) {
    return RefreshIndicator(
      onRefresh: provider.carregar,
      child: itens.isEmpty
          // ListView para o "puxar para atualizar" funcionar mesmo vazio.
          ? ListView(children: [vazio])
          : ListView.separated(
              padding: AppSpacing.tela,
              itemCount: itens.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (_, i) => itens[i],
            ),
    );
  }

  /// Botões e dicas de um agendamento futuro, conforme as regras de prazo.
  Widget _acoesProximo(AgendamentoDetalhado a) {
    final aberturaConfirmacao = a.inicio.subtract(
      RegrasNegocio.janelaConfirmacaoPresenca,
    );
    final horasCancelamento =
        RegrasNegocio.antecedenciaMinimaCancelamento.inHours;
    final checkin = _checkin(a);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (checkin != null) ...[
          checkin,
          const SizedBox(height: AppSpacing.xs),
        ],
        if (a.podeConfirmarPresenca) ...[
          LocusButton(
            label: 'Confirmar presença',
            icone: Icons.check_circle_outline,
            carregando: _processando == 'confirmar-${a.id}',
            onPressed: () => _confirmarPresenca(a),
          ),
          const SizedBox(height: AppSpacing.xs),
        ] else if (a.status == StatusAgendamento.agendado)
          _Dica(
            'A confirmação de presença abre em '
            '${Formatadores.dataHora(aberturaConfirmacao)}.',
          ),
        if (a.podeCancelar)
          LocusButton.secundario(
            label: 'Cancelar agendamento',
            carregando: _processando == 'cancelar-${a.id}',
            onPressed: () => _cancelar(a),
          )
        else
          _Dica(
            'Cancelamento pelo app só até $horasCancelamento horas antes. '
            'Se não puder ir, avise a clínica.',
          ),
      ],
    );
  }

  /// Check-in por QR Code (Parte 4): o botão que mostra o QR, dentro da
  /// janela de horário, ou a hora em que o paciente já fez o check-in.
  /// `null` quando não há nada para mostrar.
  Widget? _checkin(AgendamentoDetalhado a) {
    final chegou = a.agendamento.dataCheckin;
    if (chegou != null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: StatusChip(
          // Texto curto: a etiqueta não quebra linha e não pode "vazar"
          // em celulares pequenos ou com a letra aumentada.
          label: 'Check-in às ${Formatadores.hora(chegou)}',
          tom: StatusTom.sucesso,
          icone: Icons.how_to_reg,
        ),
      );
    }
    final chegada = _chegada();
    final noHorario = CheckinQrSheet.disponivel(a, DateTime.now());
    // Demonstração (DEMO_ALERTAS): "Cheguei" no próximo atendimento, a
    // qualquer hora, para mostrar os alertas sem depender dos horários.
    final demonstracao =
        chegada != null &&
        chegada.demonstracao &&
        a.status.isAtivo &&
        Provider.of<AgendamentosPacienteProvider>(
              context,
              listen: false,
            ).proximo?.id ==
            a.id;
    if (!noHorario && !demonstracao) return null;
    if (chegada == null) {
      // Sem o "Cheguei" (ex.: testes de outras telas): como antes.
      return LocusButton(
        label: 'Fazer check-in',
        icone: Icons.qr_code_2,
        onPressed: () => CheckinQrSheet.mostrar(context, a),
      );
    }
    final avisou = a.agendamento.dataChegada ?? chegada.chegadaAvisada(a.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Alertas: "Cheguei" avisa o prestador (com som e vibração no
        // celular dele). Ele confirma lendo o QR do "Fazer check-in".
        if (avisou != null)
          Align(
            alignment: Alignment.centerLeft,
            child: StatusChip(
              // Texto curto, como o do check-in: a etiqueta não quebra linha.
              label: 'Cheguei às ${Formatadores.hora(avisou)}',
              tom: StatusTom.info,
              icone: Icons.notifications_active_outlined,
            ),
          )
        else
          LocusButton(
            label: 'Cheguei à clínica',
            icone: Icons.place_outlined,
            carregando: _processando == 'chegada-${a.id}',
            onPressed: () => _avisarChegada(chegada, a),
          ),
        if (noHorario) ...[
          const SizedBox(height: AppSpacing.xs),
          LocusButton.secundario(
            label: 'Fazer check-in',
            icone: Icons.qr_code_2,
            onPressed: () => CheckinQrSheet.mostrar(context, a),
          ),
        ],
      ],
    );
  }

  /// O "Cheguei à clínica" está disponível? `null` nos testes que não o
  /// fornecem.
  ChegadaRepository? _chegada() {
    try {
      return Provider.of<ChegadaRepository?>(context, listen: false);
    } on ProviderNotFoundException {
      return null;
    }
  }

  /// "Cheguei": avisa o prestador. Não usa o [_executar] porque a mensagem
  /// de sucesso é outra e não mexe na lista de espera.
  Future<void> _avisarChegada(
    ChegadaRepository chegada,
    AgendamentoDetalhado a,
  ) async {
    setState(() => _processando = 'chegada-${a.id}');
    final mensageiro = ScaffoldMessenger.of(context);
    final agenda = context.read<AgendamentosPacienteProvider>();
    try {
      await chegada.avisarChegada(a);
      await agenda.carregar();
      mensageiro.showSnackBar(
        const SnackBar(
          content: Text(
            'Avisamos o profissional que você chegou. '
            'Mostre o QR quando ele pedir.',
          ),
        ),
      );
    } on RepositoryException catch (e) {
      mensageiro.showSnackBar(SnackBar(content: Text(e.mensagem)));
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Widget _filaCard(ItemListaEspera item) {
    final vagaOfertada = item.entrada.status == StatusListaEspera.vagaOfertada;
    final idOferta = item.entrada.idInstituicaoServico;

    return LocusCard(
      destaque: vagaOfertada,
      onTap: () => context.go(Rotas.servicoDetalhe(idOferta)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // Posição em destaque
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: vagaOfertada ? AppColors.verde : AppColors.infoSuave,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Text(
                  '${item.posicao}º',
                  style: AppTextStyles.titulo.copyWith(
                    color: vagaOfertada
                        ? AppColors.textoSobreVerde
                        : AppColors.info,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.servico.nome, style: AppTextStyles.corpoForte),
                    Text(
                      'Na fila desde '
                      '${Formatadores.data(item.entrada.dataEntrada)}',
                      style: AppTextStyles.legenda,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    vagaOfertada
                        ? const StatusChip(
                            label: 'Vaga liberada para você!',
                            tom: StatusTom.sucesso,
                            icone: Icons.celebration_outlined,
                          )
                        : const StatusChip(
                            label: 'Aguardando vaga',
                            tom: StatusTom.info,
                            icone: Icons.hourglass_empty,
                          ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (vagaOfertada) ...[
            LocusButton(
              label: 'Escolher horário',
              onPressed: () => context.go(Rotas.servicoDetalhe(idOferta)),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          LocusButton.secundario(
            label: 'Sair da lista de espera',
            carregando: _processando == 'fila-${item.id}',
            onPressed: () => _sairDaFila(item),
          ),
        ],
      ),
    );
  }
}

/// Texto pequeno explicando por que um botão não aparece.
class _Dica extends StatelessWidget {
  const _Dica(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            size: 16,
            color: AppColors.textoSecundario,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(child: Text(texto, style: AppTextStyles.legenda)),
        ],
      ),
    );
  }
}
