import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
import 'repositories/checkin_com_alerta.dart';
import 'repositories/checkin_repository.dart';
import 'repositories/chegada_repository.dart';
import 'repositories/lista_espera_repository.dart';
import 'repositories/mock/mock_agendamento_repository.dart';
import 'repositories/mock/mock_auth_repository.dart';
import 'repositories/mock/mock_aviso_repository.dart';
import 'repositories/documento_repository.dart';
import 'repositories/mock/mock_documento_repository.dart';
import 'services/lembretes.dart';
import 'repositories/mock/mock_checkin_repository.dart';
import 'repositories/mock/mock_chegada_repository.dart';
import 'repositories/mock/mock_lista_espera_repository.dart';
import 'repositories/mock/mock_servico_repository.dart';
import 'repositories/servico_repository.dart';
import 'repositories/sessao/armazenamento_sessao.dart';
import 'repositories/sessao/biometria.dart';
import 'repositories/supabase/supabase_agendamento_repository.dart';
import 'repositories/supabase/supabase_checkin_repository.dart';
import 'repositories/supabase/supabase_chegada_repository.dart';
import 'repositories/supabase/supabase_lista_espera_repository.dart';
import 'repositories/supabase/supabase_login_google_repository.dart';
import 'repositories/supabase/supabase_servico_repository.dart';
import 'services/monitor_alertas.dart';
import 'widgets/alertas_da_sessao.dart';
import 'widgets/monitor_inatividade.dart';

/// Ponto de entrada do app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Datas em português ("seg, 12 out").
  await initializeDateFormatting('pt_BR');
  Intl.defaultLocale = 'pt_BR';

  // ===================================================================
  // ÚNICO LUGAR QUE DECIDE DE ONDE VÊM OS DADOS.
  // Padrão: implementações MOCK (dados de exemplo em memória).
  // Com supabase.json, catálogo, agendamentos, lista de espera, check-in,
  // login com Google e alertas usam o Supabase
  // (lib/repositories/supabase/). As telas não mudam,
  // porque dependem só das interfaces (AuthRepository, ...).
  // ===================================================================
  // Parte 4: para mostrar o check-in por QR Code ao vivo, o atendimento do
  // João com o Lucas começa daqui a 15 minutos:
  //   flutter run --dart-define=DEMO_CHECKIN=true
  // (veja "Opções de demonstração" no README)
  const demoCheckin = bool.fromEnvironment('DEMO_CHECKIN');
  final banco = criarDadosDeExemplo(demoCheckin: demoCheckin);
  final AuthRepository authRepository = MockAuthRepository(banco);

  // Demonstração com banco real (Supabase): catálogo e agendamentos.
  // Só liga quando o endereço é informado; sem ele, tudo segue no mock.
  //   flutter run --dart-define-from-file=supabase.json
  // (veja supabase/LEIA-ME.md)
  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabaseChave = String.fromEnvironment('SUPABASE_KEY');
  const usarSupabase = supabaseUrl != '' && supabaseChave != '';
  if (usarSupabase) {
    await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseChave);
  }

  // Parte 2: cópia local do catálogo para funcionar sem internet.
  // Para demonstrar o modo offline:
  //   flutter run --dart-define=SIMULAR_OFFLINE=true
  const simularOffline = bool.fromEnvironment('SIMULAR_OFFLINE');
  final ServicoRepository servicoRepository = CacheServicoRepository(
    simularOffline
        ? const SemConexaoServicoRepository()
        : usarSupabase
        ? SupabaseServicoRepository(Supabase.instance.client, banco)
        : MockServicoRepository(banco),
    ArmazenamentoPreferencias(),
  );
  // Parte 3: copia local (criptografada) dos agendamentos do paciente.
  final AgendamentoRepository agendamentoRepository =
      CacheAgendamentoRepository(
        simularOffline
            ? const SemConexaoAgendamentoRepository()
            : usarSupabase
            ? SupabaseAgendamentoRepository(Supabase.instance.client, banco)
            : MockAgendamentoRepository(banco),
        ArmazenamentoLocalSeguro(),
      );
  // Parte 4: lista de espera. Com o Supabase, a fila fica na tabela
  // lista_espera e as regras nas funções do supabase/schema.sql.
  final ListaEsperaRepository listaEsperaRepository =
      usarSupabase && !simularOffline
      ? SupabaseListaEsperaRepository(Supabase.instance.client, banco)
      : MockListaEsperaRepository(banco);
  // Parte 4: check-in por QR Code. Com o Supabase, as regras ficam na
  // função fazer_checkin (supabase/schema.sql); o agendamento completo
  // é buscado pelo repositório de agendamentos.
  final CheckinRepository checkinBase = usarSupabase
      ? SupabaseCheckinRepository(
          Supabase.instance.client,
          agendamentoRepository,
          banco,
        )
      : MockCheckinRepository(banco);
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

  // Alertas com som e vibração (Parte 3, com o check-in da Parte 4):
  // "Cheguei à clínica" do paciente avisa o prestador, e o check-in
  // confirmado avisa o paciente com o tempo de espera.
  // - Com o Supabase: de um celular para o outro pelo Realtime (Broadcast),
  //   sem gravar nada novo no banco e sem migração.
  // - Demonstração num celular só (DEMO_ALERTAS): o "Cheguei à clínica"
  //   aparece no próximo atendimento a qualquer hora, o alerta do prestador
  //   toca aqui e o check-in é confirmado sozinho depois de 10 s. Não
  //   depende dos horários do banco nem da internet:
  //     flutter run --dart-define-from-file=supabase.json --dart-define=DEMO_ALERTAS=true
  //   (funciona também sem o supabase.json, com os dados de exemplo)
  const demoAlertas = bool.fromEnvironment('DEMO_ALERTAS');
  const comSupabase = usarSupabase && !simularOffline;
  final MonitorAlertas? monitorAlertas = comSupabase
      ? MonitorAlertas(
          Supabase.instance.client,
          agendamentoRepository,
          lembretes,
          banco,
        )
      : null;
  final CheckinRepository checkinRepository = monitorAlertas == null
      ? checkinBase
      : CheckinComAlerta(checkinBase, monitorAlertas);
  final ChegadaRepository chegadaRepository = monitorAlertas == null
      ? MockChegadaRepository(
          banco,
          alerta: lembretes,
          simularConfirmacao: demoAlertas,
        )
      : SupabaseChegadaRepository(
          monitorAlertas,
          alerta: lembretes,
          checkinDemo: checkinBase,
          simularConfirmacao: demoAlertas,
        );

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
    // Parte 1: login com Google (só com o Supabase; veja supabase/LEIA-ME.md).
    loginGoogle: usarSupabase && !simularOffline
        ? SupabaseLoginGoogleRepository(Supabase.instance.client, banco)
        : null,
    armazenamento: ArmazenamentoSessaoSeguro(),
    biometria: BiometriaDoAparelho(),
    tempoMaximoInativo: const Duration(minutes: minutosInatividade),
  );
  await sessao.restaurar();
  // Ninguém entrou (sessão vencida, ou esperando a digital): os lembretes
  // de quem usou o app por último não podem continuar tocando. Se o app foi
  // fechado à força, o provider do paciente não teve como cancelá-los. Quando
  // o paciente entrar, os lembretes dele são agendados de novo.
  if (!sessao.logado) await lembretes.cancelarTodos();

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
        Provider<CheckinRepository>.value(value: checkinRepository),
        Provider<ChegadaRepository?>.value(value: chegadaRepository),
        Provider<MonitorAlertas?>.value(value: monitorAlertas),
        Provider<AvisoRepository>.value(value: avisoRepository),
        ChangeNotifierProvider.value(value: sessao),
      ],
      child: const MonitorInatividade(
        child: AlertasDaSessao(child: LocusApp()),
      ),
    ),
  );
}
