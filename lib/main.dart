import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'data/dados_exemplo.dart';
import 'providers/sessao_provider.dart';
import 'repositories/agendamento_repository.dart';
import 'repositories/auth_repository.dart';
import 'repositories/aviso_repository.dart';
import 'repositories/cache/armazenamento_local.dart';
import 'repositories/cache/cache_servico_repository.dart';
import 'repositories/cache/cache_agendamento_repository.dart';
import 'repositories/cache/cache_aviso_repository.dart';
import 'repositories/cache/sem_conexao_aviso_repository.dart';
import 'repositories/cache/sem_conexao_agendamento_repository.dart';
import 'repositories/cache/sem_conexao_servico_repository.dart';
import 'repositories/lista_espera_repository.dart';
import 'repositories/mock/mock_agendamento_repository.dart';
import 'repositories/mock/mock_auth_repository.dart';
import 'repositories/mock/mock_aviso_repository.dart';
import 'repositories/documento_repository.dart';
import 'repositories/mock/mock_documento_repository.dart';
import 'services/lembretes.dart';
import 'repositories/mock/mock_lista_espera_repository.dart';
import 'repositories/mock/mock_servico_repository.dart';
import 'repositories/servico_repository.dart';
import 'repositories/sessao/armazenamento_sessao.dart';
import 'repositories/sessao/biometria.dart';
import 'widgets/monitor_inatividade.dart';

/// Ponto de entrada do app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Datas em português ("seg, 12 out").
  await initializeDateFormatting('pt_BR');
  Intl.defaultLocale = 'pt_BR';

  // ===================================================================
  // ÚNICO LUGAR QUE DECIDE DE ONDE VÊM OS DADOS.
  // Hoje: implementações MOCK (dados de exemplo em memória).
  // Quando a API Spring estiver pronta, crie as classes Http*Repository
  // em lib/repositories/http/ e troque-as aqui. As telas não mudam,
  // porque dependem só das interfaces (AuthRepository, ...).
  // ===================================================================
  final banco = criarDadosDeExemplo();
  final AuthRepository authRepository = MockAuthRepository(banco);
  // Parte 2: cópia local do catálogo para funcionar sem internet.
  // Para demonstrar o modo offline:
  //   flutter run --dart-define=SIMULAR_OFFLINE=true
  const simularOffline = bool.fromEnvironment('SIMULAR_OFFLINE');
  final ServicoRepository servicoRepository = CacheServicoRepository(
    simularOffline
        ? const SemConexaoServicoRepository()
        : MockServicoRepository(banco),
    ArmazenamentoPreferencias(),
  );
  // Parte 3: copia local (criptografada) dos agendamentos do paciente.
  final AgendamentoRepository agendamentoRepository =
      CacheAgendamentoRepository(
        simularOffline
            ? const SemConexaoAgendamentoRepository()
            : MockAgendamentoRepository(banco),
        ArmazenamentoLocalSeguro(),
      );
  final ListaEsperaRepository listaEsperaRepository = MockListaEsperaRepository(
    banco,
  );
  // Parte 3: copia local (criptografada) dos avisos.
  final AvisoRepository avisoRepository = CacheAvisoRepository(
    simularOffline
        ? const SemConexaoAvisoRepository()
        : MockAvisoRepository(banco),
    ArmazenamentoLocalSeguro(),
  );
  final DocumentoRepository documentoRepository = MockDocumentoRepository();

  // Parte 3: lembretes de consulta (notificacoes no celular).
  final lembretes = LembretesNotificacoes();
  await lembretes.iniciar();

  // Parte 1 (login seguro): sessão guardada com criptografia e saída
  // automática por inatividade. Para testar rápido:
  //   flutter run --dart-define=INATIVIDADE_MINUTOS=1
  const minutosInatividade = int.fromEnvironment(
    'INATIVIDADE_MINUTOS',
    defaultValue: 15,
  );
  final sessao = SessaoProvider(
    authRepository: authRepository,
    servicoRepository: servicoRepository,
    armazenamento: ArmazenamentoSessaoSeguro(),
    biometria: BiometriaDoAparelho(),
    tempoMaximoInativo: const Duration(minutes: minutosInatividade),
  );
  await sessao.restaurar();

  runApp(
    // MultiProvider deixa os repositórios e a sessão acessíveis em
    // qualquer tela com context.read<...>() / context.watch<...>().
    MultiProvider(
      providers: [
        Provider<Lembretes>.value(value: lembretes),
        Provider<DocumentoRepository>.value(value: documentoRepository),
        Provider<AuthRepository>.value(value: authRepository),
        Provider<ServicoRepository>.value(value: servicoRepository),
        Provider<AgendamentoRepository>.value(value: agendamentoRepository),
        Provider<ListaEsperaRepository>.value(value: listaEsperaRepository),
        Provider<AvisoRepository>.value(value: avisoRepository),
        ChangeNotifierProvider.value(value: sessao),
      ],
      child: const MonitorInatividade(child: LocusApp()),
    ),
  );
}
