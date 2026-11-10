import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/avisos_provider.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/aviso_avisos_salvos.dart';
import '../../widgets/aviso_tile.dart';
import '../../widgets/estado_tela.dart';

/// Lista de avisos (paciente e prestador). Substitui as mensagens que
/// hoje são enviadas por WhatsApp. Nesta fase são gerados pelo próprio
/// app (sem notificação push).
class AvisosScreen extends StatefulWidget {
  const AvisosScreen({super.key});

  @override
  State<AvisosScreen> createState() => _AvisosScreenState();
}

class _AvisosScreenState extends State<AvisosScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<AvisosProvider>().carregar(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AvisosProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Avisos'),
        actions: [
          if (provider.naoLidos > 0)
            IconButton(
              tooltip: 'Marcar todos como lidos',
              icon: const Icon(Icons.done_all),
              onPressed: provider.marcarTodosComoLidos,
            ),
        ],
      ),
      body: Column(
        children: [
          const AvisoAvisosSalvos(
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
    );
  }

  Widget _corpo(AvisosProvider provider) {
    if (provider.carregando && provider.avisos.isEmpty) {
      return const EstadoCarregando();
    }
    if (provider.erro != null && provider.avisos.isEmpty) {
      return EstadoErro(
        mensagem: provider.erro!,
        onTentarNovamente: provider.carregar,
      );
    }

    return RefreshIndicator(
      onRefresh: provider.carregar,
      child: provider.avisos.isEmpty
          ? ListView(
              children: const [
                EstadoVazio(
                  icone: Icons.notifications_none,
                  titulo: 'Nenhum aviso',
                  mensagem:
                      'Confirmações, lembretes e vagas liberadas '
                      'aparecerão aqui.',
                ),
              ],
            )
          : ListView.separated(
              padding: AppSpacing.tela,
              itemCount: provider.avisos.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
              itemBuilder: (context, i) {
                final aviso = provider.avisos[i];
                return AvisoTile(
                  aviso: aviso,
                  onTap: () => provider.marcarComoLido(aviso),
                );
              },
            ),
    );
  }
}
