# Vitta 📍

Aplicativo mobile de **agendamento nas clínicas-escola da UNIT-PE** (Recife – Imbiribeira).

Projeto acadêmico do curso de **Análise e Desenvolvimento de Sistemas (5º período)**.

---

## O problema

As clínicas-escola da UNIT-PE (psicologia, fisioterapia, estética e odontologia) atendem a comunidade de graça ou a preço social. Hoje todo o processo acontece pelo WhatsApp: pedido de atendimento, agendamento conforme as vagas do semestre, lista de espera, confirmações, remarcações e cancelamentos.

A responsável pelos agendamentos relatou três dores principais:

1. **Demora dos pacientes para responder** até concluir o agendamento;
2. **Faltas**;
3. **Vagas limitadas por semestre**.

## A solução

| Dor | Como o Vitta resolve |
|---|---|
| Demora nas respostas | **Agendamento instantâneo**: havendo vaga, o paciente escolhe data e horário e o agendamento é confirmado na hora. |
| Vagas limitadas | **Lista de espera automática**: sem vagas, o paciente entra na fila. Quando uma vaga abre (cancelamento ou oferta do prestador), o 1º da fila recebe um aviso. |
| Faltas | **Confirmação de presença** pelo paciente (a partir de 48h antes), **cancelamento com antecedência** (até 24h antes) e **registro de falta** pelo prestador. |
| Mensagens soltas no WhatsApp | **Avisos dentro do app**: confirmação, lembrete, cancelamento e vaga liberada, além de **lembretes por notificação** no celular. |
| Conferir quem chegou na recepção | **Check-in por QR Code**: o paciente mostra o QR no celular e o prestador lê com a câmera. A agenda mostra quem chegou e a que horas. |

### Por que um app (e não só um site)?
O site informa; **o app vai até o paciente** e usa o que só o celular tem:
- **Notificações** (lembretes de consulta) e **avisos** de vaga liberada;
- **Câmera** (foto do encaminhamento e leitura do QR do check-in);
- **Digital** para entrar;
- **Calendário do celular**;
- **Funciona sem internet** (catálogo, agendamentos e avisos ficam salvos no aparelho).

Escopo do MVP: **uma instituição (UNIT-PE)**, sem mapa e sem geolocalização.

---

## Funcionalidades

### Acesso (todos)
- Login e cadastro, com **senha forte**
- **Sessão segura:** guardada com criptografia no aparelho e encerrada após 15 min sem uso
- **Entrar com a digital**
- **Perfil** e **Editar perfil** (nome, telefone e troca de senha)

### Paciente (comunidade externa, aluno ou funcionário)
- **Início:** saudação, próximo agendamento (com "Confirmar presença"), especialidades e avisos recentes
- **Serviços:** busca (sem acento, várias palavras) e filtros por especialidade e por custo (gratuito, preço social, pago)
- **Ficha do serviço:** descrição, público, custo, orientações, profissionais e situação das vagas
- **Escolha de horário:** faixa de datas e horários do dia (ocupados bloqueados)
- **Confirmação** com observações e **foto do encaminhamento** (câmera ou galeria)
- **Tela de sucesso** com **"Adicionar ao calendário do celular"**
- **Meus agendamentos:** próximos (confirmar presença / cancelar), anteriores e listas de espera com a posição
- **Check-in por QR Code:** na hora do atendimento, o botão "Fazer check-in" mostra o QR para o prestador ler
- **Lembretes por notificação:** quando a confirmação de presença abre (48h antes), na véspera (26h antes, 2 horas antes do fim do prazo para cancelar), 1 hora antes (quando o check-in abre) e 15 minutos antes
- **Cheguei à clínica:** avisa o prestador com som e vibração; quando o QR é lido, o paciente recebe o alerta de check-in confirmado com o tempo de espera
- **Avisos**
- **Sem internet:** o catálogo, os agendamentos e os avisos continuam aparecendo; confirmar presença e cancelar entram numa fila e são enviados quando a conexão volta

### Prestador de serviço (estudante ou docente supervisor)
- **Agenda do dia** com navegação por data, mostrando quem **chegou** (check-in)
- **Check-in por QR Code:** lê o QR do paciente com a câmera
- **Detalhe do atendimento:** marcar como **realizado** ou **falta**
- **Horários:** abrir e fechar horários de atendimento
- **Lista de espera:** fila em ordem, "Oferecer vaga ao 1º da fila" e **tirar da fila** quem desistiu
- **Avisos**

### Próximas versões (ainda não implementadas)
- Aviso de chegada por **localização**
- **Notificações push** enviadas pelo servidor (hoje os avisos e lembretes são gerados no próprio app)
- Avisos e login por e-mail no **Supabase** (hoje funcionam com os dados de exemplo)

---

## Tecnologias

| Tecnologia | Para que serve |
|---|---|
| [Flutter](https://flutter.dev) 3.47 / Dart 3.13 | Framework do app (alvo: Android) |
| [provider](https://pub.dev/packages/provider) | Gerenciamento de estado (`ChangeNotifier`) |
| [go_router](https://pub.dev/packages/go_router) | Navegação, abas e proteção das telas por login/perfil |
| [google_fonts](https://pub.dev/packages/google_fonts) | Fontes Sora e Inter do design system |
| [intl](https://pub.dev/packages/intl) | Datas e valores em português |
| [supabase_flutter](https://pub.dev/packages/supabase_flutter) | Banco real (opcional): PostgreSQL com as regras em funções, login com Google (Supabase Auth) e alertas entre celulares (Realtime) |
| [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage) | Sessão e cópias offline criptografadas no aparelho |
| [shared_preferences](https://pub.dev/packages/shared_preferences) | Cópia local do catálogo (sem internet) |
| [local_auth](https://pub.dev/packages/local_auth) | Entrar com a digital |
| [image_picker](https://pub.dev/packages/image_picker) | Foto do encaminhamento (câmera ou galeria) |
| [add_2_calendar](https://pub.dev/packages/add_2_calendar) | Adicionar a consulta ao calendário do celular |
| [flutter_local_notifications](https://pub.dev/packages/flutter_local_notifications) + [timezone](https://pub.dev/packages/timezone) | Lembretes de consulta no fuso de Recife |
| [mobile_scanner](https://pub.dev/packages/mobile_scanner) | Ler o QR Code do check-in com a câmera |
| [qr_flutter](https://pub.dev/packages/qr_flutter) | Desenhar o QR Code do check-in |

O app usa **dados de exemplo (mock)** e, opcionalmente, um **banco real no Supabase** (veja [Banco de dados](#banco-de-dados-supabase)).

---

## Como instalar e rodar

### 1. Pré-requisitos
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.47 ou superior)
- [Android Studio](https://developer.android.com/studio), que instala o Android SDK e o Java compatível
  - No Android Studio: **More Actions → SDK Manager → SDK Tools →** marque **Android SDK Command-line Tools**
- [VS Code](https://code.visualstudio.com/) com as extensões **Flutter** e **Dart** (opcional, mas recomendado)
- Git

Confira o ambiente com:

```bash
flutter doctor
```

O item **Android toolchain** precisa estar com ✓. Os itens Chrome e Visual Studio podem ser ignorados.

> 💡 **Windows:** use uma pasta **sem acentos e fora do OneDrive** (ex.: `C:\dev\locus_mobile`). Caminhos com acento quebram o build do Android, e o OneDrive trava arquivos da pasta `build`.

### 2. Baixar o projeto

```bash
git clone https://github.com/Otyyv/locus-mobile.git
cd locus-mobile
flutter pub get
```

### 3. Preparar o celular Android
1. **Configurações → Sobre o telefone** e toque **7 vezes** em **Número da versão** (ativa o modo desenvolvedor).
2. **Configurações → Sistema → Opções do desenvolvedor** e ative a **Depuração USB**.
3. Conecte o celular no PC por um cabo USB de dados. Quando o celular perguntar, marque **Sempre permitir** e toque em **Permitir**.
4. Confira se o aparelho aparece:

```bash
flutter devices
```

### 4. Rodar o app
**Pelo VS Code:** abra a pasta do projeto, escolha o celular no canto inferior direito e aperte **F5**.

**Pelo terminal:**

```bash
flutter run
```

Com o app rodando, salvar um arquivo atualiza a tela em 1 a 2 segundos (*hot reload*).

> ⚠️ Na primeira vez que o app abre, ele baixa as fontes Sora e Inter, por isso o **celular precisa de internet**. Depois elas ficam guardadas no aparelho.
>
> ⚠️ A primeira compilação pode pedir o **NDK**. Se aparecer o erro `NDK ... not found`, instale-o pelo Android Studio (SDK Manager → SDK Tools → NDK) ou pela linha de comando do SDK.
>
> ⚠️ Com um Flutter mais novo que o 3.47 (ex.: 3.50), o build pode reclamar da versão do *Android Gradle Plugin*. Rode com `flutter run --android-skip-build-dependency-validation`.
>
> 💡 Num celular simples, o modo de desenvolvimento pode demorar para abrir (o Android chega a avisar "não está respondendo"). Para ver o app na velocidade real, use `flutter run --release`.

### 5. Rodar os testes automáticos

```bash
flutter test
```

São 271 testes (os 10 de integração com o Supabase só rodam com o `supabase.json`). Eles conferem:
- as **regras de negócio**: prazos, vagas, lista de espera, cancelamento, registro de falta, abertura/fechamento de horários e a janela do check-in;
- o **funcionamento sem internet**: cópias locais e a fila de ações enviada quando a conexão volta;
- o **login seguro**, a digital e o editar perfil;
- **telas** do prestador e do paciente, "tocando" nelas como um usuário (ex.: tirar da fila, marcar falta, ler o QR do check-in).

---

## Usuários de demonstração

Para entrar, digite o e-mail e a senha de uma das contas abaixo.

| Perfil | E-mail | Senha |
|---|---|---|
| Paciente (comunidade externa) | `maria@exemplo.com` | `123456` |
| Paciente (aluno) | `joao@exemplo.com` | `123456` |
| Prestador: docente de Psicologia (Psicoterapia individual) | `carla@exemplo.com` | `123456` |
| Prestador: estudante de Fisioterapia (Fisioterapia ortopédica) | `lucas@exemplo.com` | `123456` |

### Opções de demonstração

Opções que podem ser acrescentadas ao `flutter run` (dá para juntar várias):

| Opção | O que faz |
|---|---|
| `--dart-define=DEMO_CHECKIN=true` | O atendimento do João com o Lucas começa 15 minutos depois de abrir o app, para testar o **check-in por QR Code** (o João mostra o QR e o Lucas lê) |
| `--dart-define=DEMO_ALERTAS=true` | "Cheguei à clínica" no próximo atendimento a qualquer hora; os alertas do prestador e do check-in confirmado tocam no mesmo celular |
| `--dart-define=LEMBRETE_TESTE=true` | Agenda um lembrete de teste para 1 minuto depois de abrir a agenda |
| `--dart-define=SIMULAR_OFFLINE=true` | Simula a falta de internet (rode antes uma vez com conexão, para salvar as cópias locais) |
| `--dart-define=INATIVIDADE_MINUTOS=1` | Encerra a sessão após 1 minuto sem uso, em vez de 15 |
| `--dart-define-from-file=supabase.json` | Usa o banco real no Supabase (veja abaixo) |

**Sobre os dados de exemplo** (todos fictícios, em `lib/data/dados_exemplo.dart`):
- 8 serviços nas 4 especialidades, gratuitos ou a preço social, com 2 a 3 profissionais cada.
- Horários em dias úteis, de 4 semanas atrás até 14 dias à frente, **gerados a partir da data de hoje**.
- **Psicoterapia individual** e **Limpeza de pele** estão com as vagas **esgotadas** e têm lista de espera.
- A Maria tem histórico (realizado, falta, cancelado), um atendimento nas próximas 48h e está na fila da Limpeza de pele.
- Os dados ficam **em memória**: ao fechar o app, tudo volta ao estado inicial.

---

## Estrutura de pastas

```
lib/
├── main.dart              # ponto de entrada; ESCOLHE os repositórios (mock ou Supabase)
├── app.dart               # MaterialApp com tema e rotas
├── theme/                 # design system: cores, espaçamentos, textos e ThemeData
├── widgets/               # componentes reutilizáveis (LocusButton, LocusTextField,
│                          #   LocusCard, StatusChip, FaixaDatas, AgendamentoCard...)
├── models/                # modelos que espelham o banco (com fromJson/toJson)
│   └── visoes/            # "objetos de tela": juntam dados de várias tabelas
├── repositories/          # INTERFACES de acesso a dados (contratos)
│   ├── mock/              # implementações com dados de exemplo + regras de negócio
│   ├── supabase/          # implementações com o banco real (opcional)
│   ├── cache/             # cópias locais e fila de ações para funcionar sem internet
│   └── sessao/            # sessão criptografada e digital
├── data/                  # dados de exemplo e "banco" em memória do mock
├── providers/             # estado das telas (ChangeNotifier)
├── routes/                # rotas (go_router) e proteção por login/perfil
├── screens/
│   ├── auth/              # login, cadastro e desbloqueio com a digital
│   ├── paciente/          # início, serviços, horários, agendamentos, QR do check-in...
│   ├── prestador/         # agenda, atendimento, horários, lista de espera, leitura do QR
│   └── comum/             # avisos e perfil (usados pelos dois perfis)
├── services/              # lembretes de consulta (notificações no celular)
└── utils/                 # regras de prazo, formatadores, validadores e o texto do QR
test/                      # testes automáticos
docs/                      # check-in por QR Code, marca, prints das telas e apresentação (pitch)
tool/                      # gera o supabase/seed.sql a partir dos dados de exemplo
supabase/                  # banco real: tabelas, funções com as regras e dados de exemplo
```

### Como as camadas conversam

```
Tela (screens)  ──usa──▶  Provider (estado)  ──usa──▶  Repositório (interface)
                                                            │
                                         ┌──────────────────┴──────────────────┐
                                  Mock*Repository                 Supabase*Repository
                               (dados de exemplo)            (banco real, opcional)
```

As telas **só conhecem as interfaces**. Por isso, trocar o mock pelo Supabase não exige mudar nenhuma tela.

---

## Regras de negócio

| Regra | Onde está |
|---|---|
| Cada horário (`ServicoHorario`) gera no máximo **um** agendamento; ao agendar, fica "reservado" | `mock_agendamento_repository.dart` |
| Cancelar libera o horário e **oferece a vaga ao 1º da lista de espera** | `mock_agendamento_repository.dart` |
| O mesmo `HorarioDisponivel` pode ser usado por serviços diferentes | `dados_exemplo.dart` |
| Limite de **vagas por semestre**; esgotou → só lista de espera (quem está na fila tem prioridade) | `servico_oferta.dart` |
| Máximo de **um agendamento ativo por serviço**; não entra duas vezes na mesma fila | repositórios mock |
| Cancelamento pelo paciente só até **24h antes** (provisório) | `utils/regras_negocio.dart` |
| Confirmação de presença a partir de **48h antes** | `utils/regras_negocio.dart` |
| Só o prestador marca **realizado** ou **falta** (e só depois do horário) | telas do prestador + `regras_negocio.dart` |
| **Check-in** de **1 hora antes** até **30 minutos depois** do início; só o prestador do serviço lê o QR; ler de novo só mostra a hora da primeira leitura | `utils/regras_negocio.dart` + `mock_checkin_repository.dart` |
| O prestador pode **tirar da fila** quem desistiu ou não respondeu (o paciente recebe um aviso) | `mock_lista_espera_repository.dart` |

Os prazos ficam em constantes em `lib/utils/regras_negocio.dart`. Para mudar a regra das 24h, basta alterar `antecedenciaMinimaCancelamento`.

---

## Banco de dados (Supabase)

O app pode ler e gravar num banco real no **Supabase**: serviços, profissionais, horários e agendamentos. As regras de negócio também ficam no banco, em funções. A **lista de espera** também está no banco (migração `supabase/migracoes/003_lista_espera.sql`). Login por e-mail e avisos continuam com os dados de exemplo do app.

> O **check-in por QR Code** também funciona com o Supabase (função `fazer_checkin`). Como ele foi pensado e onde está no código: [`docs/checkin-qrcode.md`](docs/checkin-qrcode.md).

- **Sem o arquivo `supabase.json`:** o app roda só com os dados de exemplo (mock).
- **Com o arquivo:** `flutter run --dart-define-from-file=supabase.json`.

Como criar o banco, configurar a chave e renovar os dados de exemplo: [`supabase/LEIA-ME.md`](supabase/LEIA-ME.md).

> ⚠️ **Banco de demonstração.** O banco confere as regras de negócio, mas ainda **não confere quem está chamando**, porque o login por e-mail fica no mock. Quem tiver a chave pública consegue ler os agendamentos e agir em nome de outra pessoa fora do app. As limitações e como corrigir estão na seção 7 do [`supabase/LEIA-ME.md`](supabase/LEIA-ME.md).

### Propostas para o banco de dados

Os itens abaixo **ainda não existem no modelo do time** e estão marcados no código com `// proposta: ainda não está no banco`:

| Item | Motivo |
|---|---|
| `servico.orientacoes` | Orientações por serviço (ex.: "venha sem maquiagem") |
| `instituicao_servico.vagas_semestre` | Limite de vagas que alimenta a lista de espera |
| `profissional.id_usuario` | Liga o profissional ao login do app |
| Status `falta` em `agendamento` | Registro de falta pelo prestador |
| Tabela `lista_espera` | Fila de espera por serviço (`aguardando`, `vaga_ofertada`, `atendido`, `desistiu`) |
| Tabela `aviso` | Avisos dentro do app (substituem o WhatsApp) |
| `agendamento.codigo_checkin` | Código aleatório que vai dentro do QR do check-in |
| `agendamento.data_checkin` | Hora em que o paciente chegou (check-in) |

---

## Design system

O app segue o design system do sistema web (verde, branco, cinzas, fontes Sora e Inter), em **tema escuro**. Os fundos, as superfícies com borda fina, os chips de status e o layout dos horários seguem as **telas mobile do Figma** do time:

| Token | Cor | Uso |
|---|---|---|
| main-green | `#94FB6C` | botões primários, destaques, marca |
| fundo | `#121412` | fundo das telas (Figma mobile) |
| superfície | `#1A1C1A` + borda `#2E312E` | cartões |
| main-white | `#F1F1F1` | texto principal |
| subtitle-grey | `#B5B5B5` | texto secundário |
| info (ciano) | `#6FD6E6` | agendado, lista de espera |
| erro | `#FF7A8A` | validação, falta, cancelado |
| accent | `#09114F` | azul-marinho de apoio (uso pontual) |

As fontes são **Sora** (títulos, logo e botões) e **Inter** (textos e campos).

Nenhuma tela usa cor ou fonte "solta": tudo vem de `lib/theme/`. Os componentes reutilizáveis ficam em `lib/widgets/`.
