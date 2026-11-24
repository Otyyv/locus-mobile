import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/visoes/escolha_horario.dart';
import '../providers/sessao_provider.dart';
import '../screens/auth/cadastro_screen.dart';
import '../screens/auth/desbloqueio_screen.dart';
import '../screens/comum/editar_perfil_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/comum/avisos_screen.dart';
import '../screens/comum/perfil_screen.dart';
import '../screens/demo/design_system_demo_screen.dart';
import '../screens/paciente/agendamento_sucesso_screen.dart';
import '../screens/paciente/agendamentos_screen.dart';
import '../screens/paciente/confirmar_agendamento_screen.dart';
import '../screens/paciente/horarios_screen.dart';
import '../screens/paciente/inicio_screen.dart';
import '../screens/paciente/paciente_shell.dart';
import '../screens/paciente/servico_detalhe_screen.dart';
import '../screens/paciente/servicos_screen.dart';
import '../screens/prestador/agenda_screen.dart';
import '../screens/prestador/atendimento_detalhe_screen.dart';
import '../screens/prestador/horarios_prestador_screen.dart';
import '../screens/prestador/ler_checkin_screen.dart';
import '../screens/prestador/lista_espera_prestador_screen.dart';
import '../screens/prestador/prestador_shell.dart';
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

      // Login seguro: sessao guardada esperando a digital.
      if (sessao.aguardandoDesbloqueio) {
        return rota == Rotas.desbloquear ? null : Rotas.desbloquear;
      }
      if (!sessao.logado) return telaPublica ? null : Rotas.login;

      final inicio = sessao.isPrestador
          ? Rotas.prestadorAgenda
          : Rotas.pacienteInicio;
      if (telaPublica || rota == Rotas.desbloquear) return inicio;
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
        path: Rotas.editarPerfil,
        builder: (context, state) => const EditarPerfilScreen(),
      ),
      GoRoute(
        path: Rotas.desbloquear,
        builder: (context, state) => const DesbloqueioScreen(),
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
        builder: (context, state, navigationShell) =>
            PacienteShell(navigationShell: navigationShell),
        branches: [
          // Aba Início (+ tela de avisos)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Rotas.pacienteInicio,
                builder: (context, state) => const InicioScreen(),
                routes: [
                  GoRoute(
                    path: 'avisos', // /paciente/inicio/avisos
                    builder: (context, state) => const AvisosScreen(),
                  ),
                ],
              ),
            ],
          ),
          // Aba Serviços (+ ficha do serviço + horários)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Rotas.pacienteServicos,
                builder: (context, state) => const ServicosScreen(),
                routes: [
                  GoRoute(
                    path: ':id', // /paciente/servicos/13
                    builder: (context, state) => ServicoDetalheScreen(
                      idOferta: int.parse(state.pathParameters['id']!),
                    ),
                    routes: [
                      GoRoute(
                        path: 'horarios', // /paciente/servicos/13/horarios
                        builder: (context, state) => HorariosScreen(
                          idOferta: int.parse(state.pathParameters['id']!),
                        ),
                        routes: [
                          GoRoute(
                            path: 'confirmar',
                            builder: (context, state) => _comEscolha(
                              state,
                              (escolha) =>
                                  ConfirmarAgendamentoScreen(escolha: escolha),
                            ),
                          ),
                        ],
                      ),
                      GoRoute(
                        path: 'sucesso', // /paciente/servicos/13/sucesso
                        builder: (context, state) => _comEscolha(
                          state,
                          (escolha) =>
                              AgendamentoSucessoScreen(escolha: escolha),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          _aba(Rotas.pacienteAgendamentos, const AgendamentosScreen()),
          _aba(Rotas.pacientePerfil, const PerfilScreen()),
        ],
      ),

      // ------------------------ PRESTADOR -------------------------
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            PrestadorShell(navigationShell: navigationShell),
        branches: [
          // Aba Agenda (+ detalhe do atendimento + horários)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Rotas.prestadorAgenda,
                builder: (context, state) => const AgendaScreen(),
                routes: [
                  GoRoute(
                    path: 'atendimento/:id', // /prestador/agenda/atendimento/5
                    builder: (context, state) => AtendimentoDetalheScreen(
                      idAgendamento: int.parse(state.pathParameters['id']!),
                    ),
                  ),
                  GoRoute(
                    path: 'horarios', // /prestador/agenda/horarios
                    builder: (context, state) =>
                        const HorariosPrestadorScreen(),
                  ),
                  GoRoute(
                    path: 'checkin', // /prestador/agenda/checkin (Parte 4)
                    builder: (context, state) => const LerCheckinScreen(),
                  ),
                ],
              ),
            ],
          ),
          _aba(Rotas.prestadorListaEspera, const ListaEsperaPrestadorScreen()),
          _aba(Rotas.prestadorAvisos, const AvisosScreen()),
          _aba(Rotas.prestadorPerfil, const PerfilScreen()),
        ],
      ),
    ],
  );
}

/// Telas de confirmação/sucesso recebem a escolha pelo `extra`. Se ela não
/// existir (ex.: app reiniciado nessa tela), voltamos para a ficha.
Widget _comEscolha(
  GoRouterState state,
  Widget Function(EscolhaHorario escolha) tela,
) {
  final escolha = state.extra;
  if (escolha is EscolhaHorario) return tela(escolha);
  return ServicoDetalheScreen(idOferta: int.parse(state.pathParameters['id']!));
}

/// Atalho para criar uma aba com uma tela raiz.
StatefulShellBranch _aba(String caminho, Widget tela) {
  return StatefulShellBranch(
    routes: [GoRoute(path: caminho, builder: (context, state) => tela)],
  );
}
