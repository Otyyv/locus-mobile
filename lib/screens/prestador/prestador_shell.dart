import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/agenda_prestador_provider.dart';
import '../../providers/avisos_provider.dart';
import '../../providers/lista_espera_prestador_provider.dart';
import '../../providers/sessao_provider.dart';
import '../../repositories/agendamento_repository.dart';
import '../../repositories/aviso_repository.dart';
import '../../repositories/lista_espera_repository.dart';
import '../../repositories/servico_repository.dart';
import '../../widgets/abas_scaffold.dart';

/// "Moldura" da área do prestador: abas inferiores + providers do prestador.
/// (Mesma ideia do PacienteShell: os dados somem ao sair da conta.)
class PrestadorShell extends StatelessWidget {
  const PrestadorShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (c) => AgendaPrestadorProvider(
            c.read<AgendamentoRepository>(),
            // O prestador vê a agenda do serviço em que atua.
            c.read<SessaoProvider>().servicoDoPrestador!.id,
          ),
        ),
        ChangeNotifierProvider(
          create: (c) => ListaEsperaPrestadorProvider(
            c.read<ListaEsperaRepository>(),
            c.read<ServicoRepository>(),
            c.read<SessaoProvider>().servicoDoPrestador!.id,
          ),
        ),
        ChangeNotifierProvider(
          create: (c) => AvisosProvider(
            c.read<AvisoRepository>(),
            c.read<SessaoProvider>().usuario!.id,
          ),
        ),
      ],
      child: AbasScaffold(
        navigationShell: navigationShell,
        destinos: const [
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Agenda',
          ),
          NavigationDestination(
            icon: Icon(Icons.hourglass_empty),
            selectedIcon: Icon(Icons.hourglass_full),
            label: 'Lista de espera',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_outlined),
            selectedIcon: Icon(Icons.notifications),
            label: 'Avisos',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}
