import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../providers/sessao_provider.dart';
import '../screens/auth/cadastro_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/comum/em_construcao_screen.dart';
import '../screens/comum/perfil_screen.dart';
import '../screens/demo/design_system_demo_screen.dart';
import '../widgets/abas_scaffold.dart';
import 'rotas.dart';

/// Cria o roteador do app.
///
/// - `redirect`: protege as telas. Sem login, tudo leva ao /login; logado,
///   cada perfil só acessa a própria área.
/// - `refreshListenable`: quando a sessão muda (login/logout), o redirect
///   roda de novo automaticamente.
/// - `StatefulShellRoute`: cria as abas inferiores; cada aba guarda sua
///   própria pilha de telas.
GoRouter criarRouter(SessaoProvider sessao) {
  return GoRouter(
    initialLocation: Rotas.login,
    refreshListenable: sessao,
    redirect: (context, state) {
      final rota = state.matchedLocation;
      final telaPublica = rota == Rotas.login || rota == Rotas.cadastro;

      if (!sessao.logado) return telaPublica ? null : Rotas.login;

      final inicio =
          sessao.isPrestador ? Rotas.prestadorAgenda : Rotas.pacienteInicio;
      if (telaPublica) return inicio;
      if (sessao.isPrestador && rota.startsWith('/paciente')) return inicio;
      if (!sessao.isPrestador && rota.startsWith('/prestador')) return inicio;
      return null; // pode seguir
    },
    routes: [
      GoRoute(
        path: Rotas.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: Rotas.cadastro,
        builder: (context, state) => const CadastroScreen(),
      ),
      GoRoute(
        path: Rotas.designSystem,
        builder: (context, state) => const DesignSystemDemoScreen(),
      ),

      // ------------------------- PACIENTE -------------------------
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AbasScaffold(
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
              label: 'Agendamentos',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Perfil',
            ),
          ],
        ),
        branches: [
          _aba(Rotas.pacienteInicio,
              const EmConstrucaoScreen(titulo: 'Início', etapa: 4)),
          _aba(Rotas.pacienteServicos,
              const EmConstrucaoScreen(titulo: 'Serviços', etapa: 4)),
          _aba(Rotas.pacienteAgendamentos,
              const EmConstrucaoScreen(titulo: 'Agendamentos', etapa: 6)),
          _aba(Rotas.pacientePerfil, const PerfilScreen()),
        ],
      ),

      // ------------------------ PRESTADOR -------------------------
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AbasScaffold(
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
        branches: [
          _aba(Rotas.prestadorAgenda,
              const EmConstrucaoScreen(titulo: 'Agenda', etapa: 7)),
          _aba(Rotas.prestadorListaEspera,
              const EmConstrucaoScreen(titulo: 'Lista de espera', etapa: 8)),
          _aba(Rotas.prestadorAvisos,
              const EmConstrucaoScreen(titulo: 'Avisos', etapa: 8)),
          _aba(Rotas.prestadorPerfil, const PerfilScreen()),
        ],
      ),
    ],
  );
}

/// Atalho para criar uma aba com uma tela raiz.
StatefulShellBranch _aba(String caminho, Widget tela) {
  return StatefulShellBranch(
    routes: [GoRoute(path: caminho, builder: (context, state) => tela)],
  );
}
