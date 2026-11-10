import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/enums.dart';
import '../../models/visoes/agendamento_detalhado.dart';
import '../../providers/agendamentos_paciente_provider.dart';
import '../../providers/avisos_provider.dart';
import '../../providers/servicos_provider.dart';
import '../../providers/sessao_provider.dart';
import '../../repositories/repository_exception.dart';
import '../../routes/rotas.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/formatadores.dart';
import '../../widgets/aviso_tile.dart';
import '../../widgets/aviso_agendamentos_salvos.dart';
import '../../widgets/categoria_icone.dart';
import '../../widgets/locus_button.dart';
import '../../widgets/locus_card.dart';
import '../../widgets/locus_logo.dart';
import '../../widgets/secao_titulo.dart';
import '../../widgets/status_chip.dart';

/// Aba "Início" do paciente: saudação, próximo agendamento,
/// especialidades e avisos recentes.
class InicioScreen extends StatefulWidget {
  const InicioScreen({super.key});

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  @override
  void initState() {
    super.initState();
    // Espera a tela ser desenhada antes de buscar os dados (o provider
    // avisa mudanças, e isso não pode acontecer no meio do desenho).
    WidgetsBinding.instance.addPostFrameCallback((_) => _carregar());
  }

  Future<void> _carregar() async {
    await Future.wait([
      context.read<AgendamentosPacienteProvider>().carregar(),
      context.read<AvisosProvider>().carregar(),
      context.read<ServicosProvider>().carregar(),
    ]);
  }

  void _abrirEspecialidade(Categoria categoria) {
    final servicos = context.read<ServicosProvider>();
    servicos.limparFiltros();
    servicos.filtrarCategoria(categoria);
    context.go(Rotas.pacienteServicos); // troca para a aba Serviços
  }

  @override
  Widget build(BuildContext context) {
    final usuario = context.watch<SessaoProvider>().usuario;
    final avisos = context.watch<AvisosProvider>();
    final servicos = context.watch<ServicosProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const LocusLogo(tamanho: 22),
        actions: [
          IconButton(
            tooltip: 'Avisos',
            onPressed: () => context.push(Rotas.pacienteAvisos),
            icon: Badge(
              isLabelVisible: avisos.naoLidos > 0,
              label: Text('${avisos.naoLidos}'),
              backgroundColor: AppColors.verde,
              textColor: AppColors.textoSobreVerde,
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
        ],
      ),
      // Puxar a tela para baixo recarrega os dados.
      body: RefreshIndicator(
        onRefresh: _carregar,
        child: ListView(
          padding: AppSpacing.tela,
          children: [
            Text(
              'Olá, ${usuario?.primeiroNome ?? ''}!',
              style: AppTextStyles.tituloGrande,
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Atendimentos gratuitos ou a preço social nas '
              'clínicas-escola da UNIT-PE.',
              style: AppTextStyles.legenda,
            ),

            const AvisoAgendamentosSalvos(
              margem: EdgeInsets.only(top: AppSpacing.md),
            ),
            const SecaoTitulo('Próximo agendamento'),
            const _ProximoAgendamento(),

            const SecaoTitulo('Especialidades'),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true, // a grade fica dentro da lista
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: AppSpacing.sm,
              crossAxisSpacing: AppSpacing.sm,
              childAspectRatio: 1.5,
              children: [
                for (final c in Categoria.values)
                  _EspecialidadeCard(
                    categoria: c,
                    quantidade: servicos.quantidadePorCategoria(c),
                    onTap: () => _abrirEspecialidade(c),
                  ),
              ],
            ),

            SecaoTitulo(
              'Avisos recentes',
              acao: 'Ver todos',
              onAcao: () => context.push(Rotas.pacienteAvisos),
            ),
            if (avisos.carregando && avisos.avisos.isEmpty)
              const Center(child: CircularProgressIndicator())
            else if (avisos.avisos.isEmpty)
              Text('Nenhum aviso por enquanto.', style: AppTextStyles.legenda)
            else
              for (final aviso in avisos.avisos.take(3))
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: AvisoTile(
                    aviso: aviso,
                    onTap: () => avisos.marcarComoLido(aviso),
                  ),
                ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// Cartão do próximo agendamento, com "Confirmar presença" quando possível.
class _ProximoAgendamento extends StatefulWidget {
  const _ProximoAgendamento();

  @override
  State<_ProximoAgendamento> createState() => _ProximoAgendamentoState();
}

class _ProximoAgendamentoState extends State<_ProximoAgendamento> {
  bool _confirmando = false;

  Future<void> _confirmar(AgendamentoDetalhado agendamento) async {
    setState(() => _confirmando = true);
    final mensageiro = ScaffoldMessenger.of(context);
    final agenda = context.read<AgendamentosPacienteProvider>();
    try {
      await agenda.confirmarPresenca(agendamento.id);
      mensageiro.showSnackBar(
        SnackBar(
          content: Text(
            agenda.ultimaAcaoNaFila
                ? AgendamentosPacienteProvider.mensagemNaFila
                : 'Presença confirmada. Até lá!',
          ),
        ),
      );
    } on RepositoryException catch (e) {
      mensageiro.showSnackBar(SnackBar(content: Text(e.mensagem)));
    } finally {
      if (mounted) setState(() => _confirmando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AgendamentosPacienteProvider>();
    final proximo = provider.proximo;

    if (provider.carregando && proximo == null) {
      return const LocusCard(
        child: SizedBox(
          height: 80,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (proximo == null) {
      return LocusCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Você não tem atendimentos marcados.',
              style: AppTextStyles.corpo,
            ),
            const SizedBox(height: AppSpacing.sm),
            LocusButton.secundario(
              label: 'Ver serviços',
              onPressed: () => context.go(Rotas.pacienteServicos),
            ),
          ],
        ),
      );
    }

    return LocusCard(
      destaque: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CategoriaAvatar(proximo.servico.categoria, tamanho: 40),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  proximo.servico.nome,
                  style: AppTextStyles.subtitulo,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _InfoLinha(
            Icons.calendar_today_outlined,
            '${Formatadores.dataComDiaSemana(proximo.inicio)} • '
            '${Formatadores.hora(proximo.inicio)}',
          ),
          if (proximo.profissional != null)
            _InfoLinha(
              Icons.person_outline,
              '${proximo.profissional!.nome} '
              '(${proximo.profissional!.tipoVinculo.label.toLowerCase()})',
            ),
          const SizedBox(height: AppSpacing.sm),
          StatusChip.agendamento(proximo.status),
          if (proximo.podeConfirmarPresenca) ...[
            const SizedBox(height: AppSpacing.md),
            LocusButton(
              label: 'Confirmar presença',
              icone: Icons.check_circle_outline,
              carregando: _confirmando,
              onPressed: () => _confirmar(proximo),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoLinha extends StatelessWidget {
  const _InfoLinha(this.icone, this.texto);

  final IconData icone;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
      child: Row(
        children: [
          Icon(icone, size: 16, color: AppColors.textoSecundario),
          const SizedBox(width: AppSpacing.xs),
          Expanded(child: Text(texto, style: AppTextStyles.corpo)),
        ],
      ),
    );
  }
}

class _EspecialidadeCard extends StatelessWidget {
  const _EspecialidadeCard({
    required this.categoria,
    required this.quantidade,
    required this.onTap,
  });

  final Categoria categoria;
  final int quantidade;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LocusCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(categoria.icone, color: AppColors.verde, size: 28),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(categoria.label, style: AppTextStyles.corpoForte),
              Text(
                quantidade == 1 ? '1 serviço' : '$quantidade serviços',
                style: AppTextStyles.legenda,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
