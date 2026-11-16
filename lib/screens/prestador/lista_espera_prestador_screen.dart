import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/enums.dart';
import '../../models/visoes/item_lista_espera.dart';
import '../../providers/avisos_provider.dart';
import '../../providers/lista_espera_prestador_provider.dart';
import '../../repositories/repository_exception.dart';
import '../../routes/rotas.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/formatadores.dart';
import '../../widgets/estado_tela.dart';
import '../../widgets/locus_button.dart';
import '../../widgets/locus_card.dart';
import '../../widgets/secao_titulo.dart';
import '../../widgets/status_chip.dart';

/// Aba "Lista de espera" do prestador: fila do serviço, em ordem, e a ação
/// de oferecer uma vaga ao primeiro que está aguardando.
class ListaEsperaPrestadorScreen extends StatefulWidget {
  const ListaEsperaPrestadorScreen({super.key});

  @override
  State<ListaEsperaPrestadorScreen> createState() =>
      _ListaEsperaPrestadorScreenState();
}

class _ListaEsperaPrestadorScreenState
    extends State<ListaEsperaPrestadorScreen> {
  bool _oferecendo = false;
  int? _removendo; // id da entrada da fila sendo removida

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<ListaEsperaPrestadorProvider>().carregar(),
    );
  }

  Future<void> _oferecerVaga(
    ListaEsperaPrestadorProvider provider,
    ItemListaEspera primeiro,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Oferecer vaga?'),
        content: Text(
          '${primeiro.paciente.nome} (${primeiro.posicao}º da fila) receberá '
          'um aviso no app e poderá escolher um dos horários livres.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Voltar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Oferecer vaga'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _oferecendo = true);
    final mensageiro = ScaffoldMessenger.of(context);
    final avisos = context.read<AvisosProvider>();
    try {
      await provider.oferecerVaga();
      mensageiro.showSnackBar(
        SnackBar(
          content: Text('Vaga oferecida a ${primeiro.paciente.primeiroNome}.'),
        ),
      );
      avisos.carregar();
    } on RepositoryException catch (e) {
      mensageiro.showSnackBar(SnackBar(content: Text(e.mensagem)));
    } finally {
      if (mounted) setState(() => _oferecendo = false);
    }
  }

  Future<void> _removerDaFila(
    ListaEsperaPrestadorProvider provider,
    ItemListaEspera item,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tirar da fila?'),
        content: Text(
          '${item.paciente.nome} (${item.posicao}º da fila) sairá da lista de '
          'espera e receberá um aviso no app. Quem está atrás sobe uma posição.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Voltar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.erro),
            child: const Text('Tirar da fila'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _removendo = item.id);
    final mensageiro = ScaffoldMessenger.of(context);
    try {
      await provider.removerDaFila(item);
      mensageiro.showSnackBar(
        SnackBar(content: Text('${item.paciente.primeiroNome} saiu da fila.')),
      );
    } on RepositoryException catch (e) {
      mensageiro.showSnackBar(SnackBar(content: Text(e.mensagem)));
    } finally {
      if (mounted) setState(() => _removendo = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ListaEsperaPrestadorProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Lista de espera')),
      body: _corpo(provider),
    );
  }

  Widget _corpo(ListaEsperaPrestadorProvider provider) {
    final servico = provider.servico;
    if (servico == null) {
      return provider.erro != null
          ? EstadoErro(
              mensagem: provider.erro!,
              onTentarNovamente: provider.carregar,
            )
          : const EstadoCarregando();
    }

    final primeiro = provider.proximoAReceberVaga;

    return RefreshIndicator(
      onRefresh: provider.carregar,
      child: ListView(
        padding: AppSpacing.tela,
        children: [
          // Resumo do serviço
          LocusCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(servico.servico.nome, style: AppTextStyles.subtitulo),
                const SizedBox(height: AppSpacing.sm),
                _Numero(
                  'Vagas do semestre',
                  '${servico.vagasOcupadas} de '
                      '${servico.oferta.vagasSemestre} ocupadas',
                ),
                _Numero('Pessoas na fila', '${provider.fila.length}'),
                _Numero(
                  'Horários livres (próximos dias)',
                  '${provider.horariosLivres}',
                ),
                const SizedBox(height: AppSpacing.md),
                if (provider.horariosLivres == 0) ...[
                  Text(
                    'Para oferecer uma vaga, abra um horário primeiro.',
                    style: AppTextStyles.legenda,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  LocusButton.secundario(
                    label: 'Abrir horários',
                    icone: Icons.edit_calendar_outlined,
                    onPressed: () => context.go(Rotas.prestadorHorarios),
                  ),
                ] else
                  LocusButton(
                    label: 'Oferecer vaga ao 1º da fila',
                    icone: Icons.campaign_outlined,
                    carregando: _oferecendo,
                    onPressed: primeiro == null || _removendo != null
                        ? null
                        : () => _oferecerVaga(provider, primeiro),
                  ),
              ],
            ),
          ),

          const SecaoTitulo('Fila (ordem de chegada)'),
          if (provider.fila.isEmpty)
            const EstadoVazio(
              icone: Icons.hourglass_empty,
              titulo: 'Ninguém na fila',
              mensagem:
                  'Quando as vagas esgotarem, os pacientes poderão '
                  'entrar na lista de espera pelo app.',
            )
          else
            for (final item in provider.fila)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _ItemFila(
                  item,
                  removendo: _removendo == item.id,
                  // Uma ação de cada vez: some o botão enquanto outra roda.
                  onRemover: _oferecendo || _removendo != null
                      ? null
                      : () => _removerDaFila(provider, item),
                ),
              ),
        ],
      ),
    );
  }
}

class _Numero extends StatelessWidget {
  const _Numero(this.rotulo, this.valor);

  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
      child: Row(
        children: [
          Expanded(child: Text(rotulo, style: AppTextStyles.legenda)),
          Text(valor, style: AppTextStyles.corpoForte),
        ],
      ),
    );
  }
}

class _ItemFila extends StatelessWidget {
  const _ItemFila(this.item, {required this.removendo, this.onRemover});

  final ItemListaEspera item;

  /// Mostra o "carregando" no lugar do botão de remover.
  final bool removendo;

  /// `null` deixa o botão desabilitado.
  final VoidCallback? onRemover;

  @override
  Widget build(BuildContext context) {
    final ofertada = item.entrada.status == StatusListaEspera.vagaOfertada;

    return LocusCard(
      destaque: ofertada,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: ofertada ? AppColors.verde : AppColors.superficieAlta,
              shape: BoxShape.circle,
            ),
            child: Text(
              '${item.posicao}º',
              style: AppTextStyles.subtitulo.copyWith(
                color: ofertada ? AppColors.textoSobreVerde : AppColors.texto,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.paciente.nome, style: AppTextStyles.corpoForte),
                Text(item.paciente.telefone, style: AppTextStyles.legenda),
                Text(
                  'Na fila desde ${Formatadores.data(item.entrada.dataEntrada)}',
                  style: AppTextStyles.legenda,
                ),
                const SizedBox(height: AppSpacing.xxs),
                ofertada
                    ? const StatusChip(
                        label: 'Vaga ofertada',
                        tom: StatusTom.sucesso,
                        icone: Icons.campaign_outlined,
                      )
                    : const StatusChip(
                        label: 'Aguardando',
                        tom: StatusTom.info,
                      ),
              ],
            ),
          ),
          if (removendo)
            const SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Tirar da fila',
              icon: const Icon(Icons.person_remove_outlined),
              color: AppColors.erro,
              onPressed: onRemover,
            ),
        ],
      ),
    );
  }
}
