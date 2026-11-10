import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/enums.dart';
import '../../providers/servicos_provider.dart';
import '../../routes/rotas.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/estado_tela.dart';
import '../../widgets/locus_button.dart';
import '../../widgets/locus_card.dart';
import '../../widgets/locus_filter_chip.dart';
import '../../widgets/locus_search_field.dart';
import '../../widgets/servico_card.dart';

/// Aba "Serviços": busca por nome e filtros por especialidade e custo.
class ServicosScreen extends StatefulWidget {
  const ServicosScreen({super.key});

  @override
  State<ServicosScreen> createState() => _ServicosScreenState();
}

class _ServicosScreenState extends State<ServicosScreen> {
  final _busca = TextEditingController();

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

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

    // Mantém o campo igual ao provider (ex.: "Limpar filtros" ou o
    // atalho de especialidade do Início apagam a busca).
    if (_busca.text != provider.busca) _busca.text = provider.busca;

    return Scaffold(
      appBar: AppBar(title: const Text('Serviços')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: LocusSearchField(
              controller: _busca,
              dica: 'Buscar serviços...',
              onChanged: provider.buscar,
            ),
          ),
          // Filtros por especialidade, com a quantidade de resultados
          // de cada uma considerando a busca e o custo escolhidos.
          _LinhaDeFiltros(
            children: [
              LocusFilterChip(
                label: 'Todas (${provider.quantidadeComFiltrosAtuais(null)})',
                selecionado: provider.categoria == null,
                onTap: () => provider.filtrarCategoria(null),
              ),
              for (final c in Categoria.values)
                LocusFilterChip(
                  label: '${c.label} (${provider.quantidadeComFiltrosAtuais(c)})',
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
          // Parte 2 (modo offline): avisa quando a lista é a cópia salva.
          if (provider.copiaLocalDesde != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                0,
              ),
              child: LocusCard(
                child: Row(
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 20),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Sem conexão. Mostrando os serviços salvos em '
                        '${DateFormat("dd/MM 'às' HH:mm").format(provider.copiaLocalDesde!)}.',
                        style: AppTextStyles.legenda,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (provider.todos.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.sm,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      provider.filtrados.length == 1
                          ? '1 serviço encontrado'
                          : '${provider.filtrados.length} serviços encontrados',
                      style: AppTextStyles.legenda,
                    ),
                  ),
                  // Atalho para limpar tudo sem precisar zerar a lista.
                  if (provider.temFiltro)
                    TextButton(
                      onPressed: provider.limparFiltros,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      child: const Text('Limpar filtros'),
                    ),
                ],
              ),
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
      final termo = provider.busca.trim();
      return EstadoVazio(
        icone: Icons.search_off,
        titulo: 'Nenhum serviço encontrado',
        mensagem: termo.isEmpty
            ? 'Não há serviços com os filtros escolhidos.'
            : 'Nada encontrado para "$termo". '
                  'Tente outra palavra ou limpe os filtros.',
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
        // Fecha o teclado quando a pessoa rola a lista.
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
