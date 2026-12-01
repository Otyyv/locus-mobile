# Vitta — divisão do app entre 4 pessoas

Na divisão inicial, o app tinha 81 arquivos Dart, com umas 9.500 linhas. A divisão é por **funcionalidade**: cada pessoa fica dona de um pedaço que vai da tela até os dados. Assim cada uma consegue mexer no seu pedaço sem pisar no código das outras.

```
                ┌──────────────────────────────────────────┐
                │ 1. BASE: tema, widgets, login, rotas     │  ← todos usam
                └──────────────────────────────────────────┘
        ┌────────────────────┬────────────────────┬────────────────────┐
        │ 2. CATÁLOGO E      │ 3. ACOMPANHAMENTO  │ 4. PRESTADOR E     │
        │    AGENDAMENTO     │    DO PACIENTE     │    LISTA DE ESPERA │
        │ (paciente marca)   │ (depois de marcar) │ (quem atende)      │
        └────────────────────┴────────────────────┴────────────────────┘
```

| Parte | Tamanho na divisão inicial | Telas |
|---|---|---|
| 1. Base, acesso e design system | ~2.560 linhas | Login, Cadastro, Desbloqueio com digital, Perfil, Editar perfil |
| 2. Catálogo e agendamento | ~2.090 linhas | Serviços, Ficha do serviço, Horários, Confirmação (com envio do encaminhamento), Sucesso |
| 3. Acompanhamento do paciente | ~2.160 linhas + testes | Início, Meus agendamentos, Avisos (com funcionamento offline e lembretes) |
| 4. Prestador e lista de espera | ~2.720 linhas (1.060 são dados de exemplo) | Agenda, Atendimento, Horários do prestador, Lista de espera |

---

## Parte 1 — Base, acesso e design system

**É o "chão" do app.** Cuida do visual, da navegação e do login seguro.

**Arquivos:**
- `lib/main.dart`: onde os repositórios são ligados. É o único lugar que decide se os dados vêm do mock ou do Supabase.
- `lib/app.dart`
- `lib/routes/app_router.dart` e `lib/routes/rotas.dart`: todas as rotas e a proteção por login, perfil e desbloqueio.
- `lib/theme/`: cores, espaçamentos, textos e tema.
- `lib/screens/auth/`: `login_screen.dart`, `cadastro_screen.dart` e `desbloqueio_screen.dart`.
- `lib/screens/comum/perfil_screen.dart` e `lib/screens/comum/editar_perfil_screen.dart`
- `lib/providers/sessao_provider.dart`: guarda quem está logado, a sessão salva, a inatividade e a biometria.
- `lib/repositories/auth_repository.dart`, `lib/repositories/repository_exception.dart` e `lib/repositories/mock/mock_auth_repository.dart`
- `lib/repositories/sessao/`: `armazenamento_sessao.dart` (sessão criptografada) e `biometria.dart` (digital).
- `lib/models/usuario.dart`
- `lib/utils/validadores.dart`: inclui a regra de senha forte.
- **Widgets compartilhados** em `lib/widgets/`: `locus_button`, `locus_text_field`, `locus_card`, `locus_logo`, `locus_filter_chip`, `locus_search_field`, `status_chip`, `estado_tela`, `mensagem_erro`, `abas_scaffold`, `fundo_brilho`, `secao_titulo` e `monitor_inatividade`.
- **Android:** `android/app/build.gradle.kts` (com o *core library desugaring*, exigido pelas notificações), `android/app/src/main/AndroidManifest.xml`, `MainActivity.kt` (precisa ser `FlutterFragmentActivity` por causa da biometria), os ícones em `android/app/src/main/res/mipmap-*`, o ícone de notificação em `res/drawable-*/ic_notificacao.png` e o `res/raw/keep.xml`, que impede o Android de descartar esse ícone.
- **Testes:** `test/login_seguro_test.dart`, `test/biometria_test.dart` e `test/editar_perfil_test.dart`.

**Feito:**
- ✅ Ícone do app com a identidade do Vitta (PR #3).
- ✅ Login seguro: senha forte, sessão criptografada no aparelho e saída após 15 min sem uso (PR #6).
- ✅ Login com a digital (PR #7).
- ✅ Editar perfil: nome, telefone e troca de senha (PR #8).
- ✅ Login com Google para pacientes, pelo Supabase (veja `supabase/LEIA-ME.md`, seção 6).

**Próximas tarefas:**
- Manter o design system atualizado com o Figma.

---

## Parte 2 — Catálogo e agendamento (paciente)

**É o caminho do paciente até marcar a consulta.**

**Arquivos:**
- `lib/screens/paciente/`: `servicos_screen.dart`, `servico_detalhe_screen.dart`, `horarios_screen.dart`, `confirmar_agendamento_screen.dart` e `agendamento_sucesso_screen.dart`.
- `lib/providers/servicos_provider.dart`: lista, busca, filtros e aviso de cópia local.
- `lib/repositories/servico_repository.dart` e `lib/repositories/mock/mock_servico_repository.dart`
- `lib/repositories/cache/`: `armazenamento_local.dart`, `servico_oferta_codec.dart`, `cache_servico_repository.dart` e `sem_conexao_servico_repository.dart` (funcionamento offline).
- `lib/repositories/documento_repository.dart` e `lib/repositories/mock/mock_documento_repository.dart`: envio do encaminhamento.
- `lib/models/`: `servico`, `instituicao`, `instituicao_servico`, `profissional`, `horario_disponivel` e `servico_horario`.
- `lib/models/visoes/`: `servico_oferta`, `horario_vaga`, `escolha_horario` e `foto_anexada`.
- **Widgets:** `servico_card`, `categoria_icone`, `faixa_datas`, `horario_item`, `lista_verificacao` e `anexo_encaminhamento`.
- `lib/utils/busca_texto.dart`: busca de texto (sem acento, várias palavras).
- `lib/utils/calendario_agendamento.dart`: monta o evento do calendário.
- **Testes:** `test/busca_texto_test.dart`, `test/calendario_agendamento_test.dart`, `test/cache_servico_repository_test.dart` e `test/encaminhamento_test.dart`.

**Feito:**
- ✅ Melhorar busca e filtros (PR #1).
- ✅ "Adicionar ao calendário do celular" na tela de sucesso (PR #4).
- ✅ Funcionamento offline do catálogo (PR #5).
- ✅ Enviar a foto do encaminhamento pela câmera ou galeria antes da consulta (PR #9).

**Próximas tarefas:**
- A definir pela dona da parte. (A integração com a API Spring Boot saiu dos planos; o catálogo já tem o `SupabaseServicoRepository`.)

---

## Parte 3 — Acompanhamento do paciente

**É tudo que acontece depois de marcar:** consultar, confirmar presença, cancelar e receber avisos. Esta parte também é **dona das regras de negócio e dos testes**.

**Arquivos:**
- `lib/screens/paciente/paciente_shell.dart`: abas do paciente.
- `lib/screens/paciente/inicio_screen.dart` e `lib/screens/paciente/agendamentos_screen.dart`
- `lib/screens/comum/avisos_screen.dart`
- `lib/providers/agendamentos_paciente_provider.dart` e `lib/providers/avisos_provider.dart`
- `lib/repositories/agendamento_repository.dart`, `lib/repositories/aviso_repository.dart` e os mocks `mock_agendamento_repository.dart` e `mock_aviso_repository.dart`
- `lib/models/`: `agendamento`, `aviso` e `enums`.
- `lib/models/visoes/agendamento_detalhado.dart`
- `lib/utils/regras_negocio.dart`: 24h para cancelar, 48h para confirmar etc.
- `lib/utils/formatadores.dart`
- `lib/utils/lembretes_agendamento.dart` e `lib/services/lembretes.dart`: lembretes de consulta (notificações no celular).
- **Alertas com som e vibração** (junto com o check-in da Parte 4): `lib/utils/alertas_atendimento.dart`, `lib/services/monitor_alertas.dart`, `lib/repositories/chegada_repository.dart`, `lib/repositories/checkin_com_alerta.dart`, `mock_chegada_repository.dart`, `supabase_chegada_repository.dart` e o widget `alertas_da_sessao`.
- `lib/repositories/cache/` (offline do paciente): `cache_agendamento_repository.dart`, `agendamento_detalhado_codec.dart`, `operacao_pendente.dart` (fila), `sem_conexao_exception.dart`, `sem_conexao_agendamento_repository.dart`, `cache_aviso_repository.dart` e `sem_conexao_aviso_repository.dart`.
- **Widgets:** `agendamento_card`, `aviso_tile`, `aviso_agendamentos_salvos` e `aviso_avisos_salvos`.
- **Testes:** `test/regras_e_repositorios_test.dart`, `test/cache_agendamento_repository_test.dart`, `test/fila_offline_test.dart`, `test/cache_aviso_repository_test.dart` `test/lembretes_test.dart` e `test/alertas_atendimento_test.dart`.

**Feito:**
- ✅ Rótulo da aba "Agenda" sem quebrar linha em telas menores (PR #2, feito pela Parte 2 com revisão desta parte).
- ✅ Agendamentos disponíveis sem conexão, com cópia criptografada por paciente (PR #11).
- ✅ Confirmar presença e cancelar sem conexão: fila de operações enviada quando a conexão volta (PR #12).
- ✅ Avisos disponíveis sem conexão, inclusive "marcar como lido" (PR #13).
- ✅ Lembretes de consulta por notificação no celular: quando a confirmação abre (48h antes) e na véspera (24h antes) (PR #14).
- ✅ Alertas com som e vibração: lembretes 1h e 15 min antes, "Cheguei à clínica" e check-in confirmado com o tempo de espera (PR #41).

**Próximas tarefas:**
- **Notificações enviadas pelo servidor** (push), como a vaga liberada com "Aceitar/Recusar". Precisam da API e de um serviço de push, então a equipe tem que aprovar.
- Manter os testes passando e criar testes para cada regra nova.

---

## Parte 4 — Prestador e lista de espera

**É o lado de quem atende**, mais a fila de espera e os dados de exemplo.

**Arquivos:**
- `lib/screens/prestador/`: `prestador_shell.dart`, `agenda_screen.dart`, `atendimento_detalhe_screen.dart`, `horarios_prestador_screen.dart`, `lista_espera_prestador_screen.dart` e `ler_checkin_screen.dart` (leitura do QR com a câmera).
- `lib/providers/agenda_prestador_provider.dart` e `lib/providers/lista_espera_prestador_provider.dart`
- `lib/repositories/lista_espera_repository.dart` e `lib/repositories/mock/mock_lista_espera_repository.dart`
- `lib/models/lista_espera.dart` e `lib/models/visoes/item_lista_espera.dart`
- `lib/data/mock_database.dart` e `lib/data/dados_exemplo.dart`: o "banco" em memória e os dados de exemplo (inclusive o modo demonstração do check-in, `DEMO_CHECKIN`).
- **Check-in por QR Code:** `lib/repositories/checkin_repository.dart`, `lib/repositories/mock/mock_checkin_repository.dart`, `lib/utils/checkin_qr.dart` (monta e lê o texto do QR) e `lib/screens/paciente/checkin_qr_sheet.dart` (painel com o QR do paciente; fica na pasta do paciente, mas é da Parte 4).
- **Testes:** `test/lista_espera_prestador_test.dart` (fila do serviço, oferta de vaga, `ListaEsperaPrestadorProvider` e espelho dos horários), `test/agenda_prestador_test.dart` (`AgendaPrestadorProvider`), `test/telas_prestador_test.dart` (testes de tela), `test/checkin_test.dart` (check-in) `test/checkin_paciente_test.dart` (check-in na tela do paciente e o roteiro da demonstração de ponta a ponta) e `test/demo_checkin_test.dart` (modo demonstração). Ajudantes compartilhados em `test/ajudantes_teste.dart`.

**Feito:**
- ✅ Testes da lista de espera do prestador.
- ✅ Tirar paciente da fila: o prestador remove quem desistiu ou não respondeu, e o paciente recebe um aviso.
- ✅ Com o Supabase ligado, abrir e fechar horário também é copiado para o mock (`espelharStatusHorario`). (Com a lista de espera no Supabase, o banco é que confere os horários livres.)
- ✅ Atendimento e Horários não tentam se atualizar depois de fechados (`mounted`), e os primeiros testes de tela do projeto.
- ✅ Agenda: o erro de um dia que o prestador já trocou não aparece mais na tela, e testes do `AgendaPrestadorProvider` (PR #25).
- ✅ Testes de tela para marcar falta, realizado e abrir/fechar horário (PR #26).
- ✅ Check-in por QR Code, passo 1: regra da janela (1h antes até 30 min depois), campos `codigo_checkin` e `data_checkin` (proposta), `CheckinRepository` com o mock e testes. Ainda sem tela e sem pacote novo.
- ✅ Check-in por QR Code, passo 3: tela que lê o QR com a câmera (`mobile_scanner`), botão na Agenda, etiqueta "Chegou às..." no cartão e linha "Check-in" no detalhe do atendimento. A permissão de câmera já vem no pacote (não mexe no `AndroidManifest.xml`).
- ✅ Check-in por QR Code, passo 2: botão "Fazer check-in" em Meus agendamentos (só dentro da janela, também em "Anteriores" para quem está atrasado) e painel com o QR (`qr_flutter`). Funciona sem internet, com a cópia offline dos agendamentos. Depois do check-in, mostra "Check-in às..." (PR #31).
- ✅ Modo demonstração do check-in (`DEMO_CHECKIN`) e o roteiro da apresentação em `docs/DEMONSTRACAO.md` (PR #32).
- ✅ Check-in por QR Code, passo 4: função `fazer_checkin` no Supabase, `SupabaseCheckinRepository` e a migração `supabase/migracoes/001_checkin.sql`, que já rodou no banco do grupo (PR #37).
- ✅ Lista de espera no Supabase: tabela `lista_espera`, funções da fila no `supabase/schema.sql`, `SupabaseListaEsperaRepository` e a migração `supabase/migracoes/003_lista_espera.sql`. As funções `agendar` e `cancelar_agendamento` do banco passaram a usar a fila. Os avisos continuam no mock.

**Próximas tarefas:**
- Rodar o `seed.sql` de novo no banco do grupo, para a lista de espera ganhar os dados de exemplo (a migração 003 já rodou em 29/11).
- Manter os dados de exemplo coerentes com o banco do time. Os campos que ainda não existem levam `// proposta: ainda não está no banco`.

---

## Arquivos que mais de uma pessoa vai precisar mexer

Cada um tem **um dono**. Quem precisar mudar algo nele combina com o dono antes, ou deixa o dono revisar.

| Arquivo | Dono | Quando os outros precisam mexer |
|---|---|---|
| `lib/routes/app_router.dart` e `rotas.dart` | Parte 1 | Toda tela nova precisa de rota. |
| `lib/repositories/supabase/` | Dono da parte de cada repositório | Cada arquivo segue a parte do repositório mock equivalente (ex.: `supabase_checkin_repository.dart` é da Parte 4). O `supabase_login_google_repository.dart` e o `login_google_repository.dart` são da Parte 1. |
| `lib/main.dart` | Parte 1 | Na hora de ligar um repositório novo ou trocar um mock pelo repositório do Supabase. |
| `lib/widgets/` compartilhados | Parte 1 | Para criar uma variação de botão, card etc. |
| `android/app/src/main/AndroidManifest.xml` e `android/app/build.gradle.kts` | Parte 1 | Para declarar uma permissão, uma intenção ou um ajuste de compilação que um pacote exija (ex.: calendário, notificações). |
| `pubspec.yaml` e `pubspec.lock` | Todos | Só depois que o grupo aprovar o pacote. Em conflito, mantenha as duas dependências e rode `flutter pub get`. |
| `lib/models/enums.dart` | Parte 3 | Para criar um status novo. |
| `lib/utils/regras_negocio.dart` | Parte 3 | Para criar uma regra nova. Ela vem acompanhada de teste. |
| `mock_agendamento_repository.dart` | Parte 3 | A Parte 2 cria agendamento por ele e a Parte 4 marca realizado ou falta. |
| `lib/data/` | Parte 4 | Para acrescentar dados de exemplo. |
| `lib/repositories/cache/` | Partes 2 e 3 | Catálogo (Parte 2); agendamentos, fila e avisos (Parte 3). Mudanças no `armazenamento_local.dart` afetam as duas. |

## Pacotes aprovados pelo grupo

| Pacote | Versão | Para que serve | Parte |
|---|---|---|---|
| `provider` | 6.1.5 | Estado das telas (`ChangeNotifier`) | base |
| `go_router` | 18.0.2 | Navegação, abas e proteção por login e perfil | base |
| `google_fonts` | 9.0.0 | Fontes Sora e Inter | base |
| `intl` | 0.20.3 | Datas e horários em português | base |
| `add_2_calendar` | 3.1.1 | Abrir o calendário do celular com a consulta preenchida | 2 |
| `shared_preferences` | 2.5.6 | Guardar a cópia local do catálogo (offline) | 2 |
| `flutter_secure_storage` | 11.2.0 | Guardar criptografados a sessão e as cópias de agendamentos e avisos (Keystore do Android) | 1 e 3 |
| `local_auth` | 3.0.2 | Desbloquear o app com a digital | 1 |
| `image_picker` | 1.2.4 | Tirar foto ou escolher da galeria o encaminhamento | 2 |
| `flutter_local_notifications` | 21.0.0 (fixa) | Lembretes de consulta no celular. A 23 exigiria Android SDK 37; o projeto usa o 36 | 3 |
| `timezone` | 0.11.2 | Agendar os lembretes no fuso de Recife | 3 |
| `supabase_flutter` | 2.18.3 | Banco real da apresentação no app (catálogo, agendamentos, check-in e lista de espera), ver `supabase/LEIA-ME.md` | demonstração |
| `mobile_scanner` | 7.5.0 | Ler o QR Code do check-in com a câmera (usa o ML Kit do Google; já traz a permissão de câmera) | 4 |
| `qr_flutter` | 4.1.0 | Desenhar o QR Code do check-in na tela do paciente (só Dart, sem câmera nem internet) | 4 |

## Opções para demonstração

| Comando | O que faz |
|---|---|
| `flutter run --dart-define=SIMULAR_OFFLINE=true` | Simula a falta de internet no catálogo, nos agendamentos e nos avisos. Rode antes uma vez com conexão, para salvar as cópias. |
| `flutter run --dart-define=INATIVIDADE_MINUTOS=1` | Encerra a sessão após 1 minuto sem uso, em vez de 15. |
| `flutter run --dart-define=LEMBRETE_TESTE=true` | Agenda um lembrete de teste para 1 minuto depois de abrir a agenda. |
| `flutter run --dart-define=DEMO_ALERTAS=true` | Alertas com som e vibração num celular só: o "Cheguei à clínica" aparece no próximo atendimento a qualquer hora e o check-in é confirmado sozinho 10 s depois. Funciona com ou sem o `supabase.json`. |
| `flutter run --dart-define=DEMO_CHECKIN=true` | O atendimento do João com o Lucas começa 15 minutos depois de abrir o app, para mostrar o check-in por QR Code ao vivo. Roteiro em `docs/DEMONSTRACAO.md`. |

## Como trabalhar sem atrapalhar os outros

1. **Usem Git e GitHub.** Cada pessoa trabalha numa *branch* com o nome da sua parte, por exemplo `parte2-calendario`, e junta na `main` por *pull request*. Para trazer o que entrou na `main`, use `git pull --no-rebase origin main`.
2. Antes de juntar, rodem `flutter analyze` e `flutter test`. Os dois têm que passar. Hoje estão: **0 problemas e 256 testes** (246 passando e 10 de integração com o banco de verdade, pulados sem o `supabase.json`).
3. As telas **nunca** usam o mock direto. Elas usam a interface do repositório. É isso que permite trocar o mock pelo Supabase sem mexer em tela.
4. Use as cores e os estilos de `lib/theme/`. Nada de cor solta no código.
5. Antes de instalar qualquer pacote, avise o grupo: diga o que é e para que serve. Depois de aprovado, acrescente na tabela de pacotes acima.
6. A comunicação com o Supabase é **sempre por HTTPS**. Nunca deixe senha, chave ou endereço do banco no código: eles ficam no `supabase.json`, que não vai para o GitHub.
7. O `CLAUDE.md` na raiz explica o projeto para o Claude de cada um. Quando mudar algo importante, atualize esse arquivo.