import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../services/lembretes.dart';

import '../../providers/agendamentos_paciente_provider.dart';
import '../../providers/avisos_provider.dart';
import '../../providers/servicos_provider.dart';
import '../../providers/sessao_provider.dart';
import '../../repositories/agendamento_repository.dart';
import '../../repositories/aviso_repository.dart';
import '../../repositories/lista_espera_repository.dart';
import '../../repositories/servico_repository.dart';
import '../../widgets/abas_scaffold.dart';

/// "Moldura" da área do paciente: abas inferiores + providers do paciente.
///
/// Os providers são criados aqui (e não no main.dart) porque pertencem ao
/// usuário logado: ao sair da conta esta tela é destruída e os dados do
/// paciente somem junto. No próximo login, tudo é criado do zero.
class PacienteShell extends StatelessWidget {
  const PacienteShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    // Lido só quando cada provider é criado (uma vez, ainda logado).
    int idUsuario(BuildContext c) => c.read<SessaoProvider>().usuario!.id;

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (c) => ServicosProvider(c.read<ServicoRepository>()),
        ),
        ChangeNotifierProvider(
          create: (c) => AgendamentosPacienteProvider(
            c.read<AgendamentoRepository>(),
            c.read<ListaEsperaRepository>(),
            idUsuario(c),
            lembretes: c.read<Lembretes>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (c) =>
              AvisosProvider(c.read<AvisoRepository>(), idUsuario(c)),
        ),
      ],
      child: AbasScaffold(
        navigationShell: navigationShell,
        destinos: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Início',
          ),
          NavigationDestination(
            icon: Icon(Icons.medical_services_outlined),
            selectedIcon: Icon(Icons.medical_services),
            label: 'Serviços',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_outlined),
            selectedIcon: Icon(Icons.event),
            label: 'Agenda',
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
