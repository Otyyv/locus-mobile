import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/enums.dart';
import '../../providers/servicos_provider.dart';
import '../../routes/rotas.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/estado_tela.dart';
import '../../widgets/locus_button.dart';
import '../../widgets/locus_filter_chip.dart';
import '../../widgets/servico_card.dart';

/// Aba "Serviços": lista com filtros por especialidade e por custo.
class ServicosScreen extends StatefulWidget {
  const ServicosScreen({super.key});

  @override
  State<ServicosScreen> createState() => _ServicosScreenState();
}

class _ServicosScreenState extends State<ServicosScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<ServicosProvider>();
      if (provider.todos.isEmpty) provider.carregar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ServicosProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Serviços')),
      body: Column(
        children: [
          // Filtros por especialidade
          _LinhaDeFiltros(
            children: [
              LocusFilterChip(
                label: 'Todas',
                selecionado: provider.categoria == null,
                onTap: () => provider.filtrarCategoria(null),
              ),
              for (final c in Categoria.values)
                LocusFilterChip(
                  label: c.label,
                  selecionado: provider.categoria == c,
                  onTap: () => provider.filtrarCategoria(c),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          // Filtros por custo
          _LinhaDeFiltros(
            children: [
              LocusFilterChip(
                label: 'Qualquer custo',
                selecionado: provider.custo == null,
                onTap: () => provider.filtrarCusto(null),
              ),
              for (final t in TipoCusto.values)
                LocusFilterChip(
                  label: t.label,
                  selecionado: provider.custo == t,
                  onTap: () => provider.filtrarCusto(t),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(child: _conteudo(provider)),
        ],
      ),
    );
  }

  Widget _conteudo(ServicosProvider provider) {
    if (provider.carregando && provider.todos.isEmpty) {
      return const EstadoCarregando();
    }
    if (provider.erro != null && provider.todos.isEmpty) {
      return EstadoErro(
        mensagem: provider.erro!,
        onTentarNovamente: provider.carregar,
      );
    }

    final lista = provider.filtrados;
    if (lista.isEmpty) {
      return EstadoVazio(
        icone: Icons.search_off,
        titulo: 'Nenhum serviço encontrado',
        mensagem: 'Não há serviços com os filtros escolhidos.',
        acao: LocusButton.secundario(
          label: 'Limpar filtros',
          expandido: false,
          onPressed: provider.limparFiltros,
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: provider.carregar,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        itemCount: lista.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, i) => ServicoCard(
          servico: lista[i],
          onTap: () => context.push(Rotas.servicoDetalhe(lista[i].id)),
        ),
      ),
    );
  }
}

/// Linha de chips com rolagem horizontal.
class _LinhaDeFiltros extends StatelessWidget {
  const _LinhaDeFiltros({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          for (final chip in children)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: chip,
            ),
        ],
      ),
    );
  }
}
