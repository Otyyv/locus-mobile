# Locus 📍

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

| Dor | Como o Locus resolve |
|---|---|
| Demora nas respostas | **Agendamento instantâneo**: havendo vaga, o paciente escolhe data e horário e o agendamento é confirmado na hora. |
| Vagas limitadas | **Lista de espera automática**: sem vagas, o paciente entra na fila. Quando uma vaga abre (cancelamento ou oferta do prestador), o 1º da fila recebe um aviso. |
| Faltas | **Confirmação de presença** pelo paciente (a partir de 48h antes), **cancelamento com antecedência** (até 24h antes) e **registro de falta** pelo prestador. |
| Mensagens soltas no WhatsApp | **Avisos dentro do app**: confirmação, lembrete, cancelamento e vaga liberada. |

Escopo do MVP: **uma instituição (UNIT-PE)**, sem mapa e sem geolocalização.

---

## Funcionalidades

### Paciente (comunidade externa, aluno ou funcionário)
- Login e cadastro
- **Início:** saudação, próximo agendamento (com "Confirmar presença"), especialidades e avisos recentes
- **Serviços:** lista com filtros por especialidade e por custo (gratuito, preço social, pago)
- **Ficha do serviço:** descrição, público, custo, orientações, profissionais e situação das vagas
- **Escolha de horário:** faixa de datas e horários do dia (ocupados bloqueados)
- **Confirmação** com observações e **tela de sucesso**
- **Meus agendamentos:** próximos (confirmar presença / cancelar), anteriores e listas de espera com a posição
- **Avisos** e **Perfil**

### Prestador de serviço (estudante ou docente supervisor)
- **Agenda do dia** com navegação por data
- **Detalhe do atendimento:** marcar como **realizado** ou **falta**
- **Horários:** abrir e fechar horários de atendimento
- **Lista de espera:** fila em ordem e "Oferecer vaga ao 1º da fila"
- **Avisos** e **Perfil**

---

## Tecnologias

| Tecnologia | Para que serve |
|---|---|
| [Flutter](https://flutter.dev) 3.47 / Dart 3.13 | Framework do app (alvo: Android) |
| [provider](https://pub.dev/packages/provider) | Gerenciamento de estado (`ChangeNotifier`) |
| [go_router](https://pub.dev/packages/go_router) | Navegação, abas e proteção das telas por login/perfil |
| [google_fonts](https://pub.dev/packages/google_fonts) | Fontes Sora e Inter do design system |
| [intl](https://pub.dev/packages/intl) | Datas e valores em português |

Nesta fase o app usa **dados de exemplo (mock)**, sem backend. O backend do time será em **Java com Spring Boot** (API REST + Swagger).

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

### 5. Rodar os testes automáticos

```bash
flutter test
```

Os testes conferem as regras de negócio: prazos, vagas, lista de espera, cancelamento, registro de falta e abertura/fechamento de horários.

---

## Usuários de demonstração

A tela de login tem um painel **MODO DEMONSTRAÇÃO**: tocar em um usuário preenche o e-mail e a senha.

| Perfil | E-mail | Senha |
|---|---|---|
| Paciente (comunidade externa) | `maria@exemplo.com` | `123456` |
| Paciente (aluno) | `joao@exemplo.com` | `123456` |
| Prestador: docente de Psicologia (Psicoterapia individual) | `carla@exemplo.com` | `123456` |
| Prestador: estudante de Fisioterapia (Fisioterapia ortopédica) | `lucas@exemplo.com` | `123456` |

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
├── main.dart              # ponto de entrada; ESCOLHE os repositórios (mock ou HTTP)
├── app.dart               # MaterialApp com tema e rotas
├── theme/                 # design system: cores, espaçamentos, textos e ThemeData
├── widgets/               # componentes reutilizáveis (LocusButton, LocusTextField,
│                          #   LocusCard, StatusChip, FaixaDatas, AgendamentoCard...)
├── models/                # modelos que espelham o banco (com fromJson/toJson)
│   └── visoes/            # "objetos de tela": juntam dados de várias tabelas
├── repositories/          # INTERFACES de acesso a dados (contratos)
│   └── mock/              # implementações com dados de exemplo + regras de negócio
├── data/                  # dados de exemplo e "banco" em memória do mock
├── providers/             # estado das telas (ChangeNotifier)
├── routes/                # rotas (go_router) e proteção por login/perfil
├── screens/
│   ├── auth/              # login e cadastro
│   ├── paciente/          # início, serviços, horários, agendamentos...
│   ├── prestador/         # agenda, atendimento, horários, lista de espera
│   ├── comum/             # avisos e perfil (usados pelos dois perfis)
│   └── demo/              # demonstração do design system
└── utils/                 # regras de prazo, formatadores e validadores
test/                      # testes automáticos
```

### Como as camadas conversam

```
Tela (screens)  ──usa──▶  Provider (estado)  ──usa──▶  Repositório (interface)
                                                            │
                                         ┌──────────────────┴──────────────────┐
                                  Mock*Repository                     Http*Repository
                               (hoje: dados de exemplo)          (futuro: API Spring Boot)
```

As telas **só conhecem as interfaces**. Por isso, trocar o mock pela API não exige mudar nenhuma tela.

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

Os prazos ficam em constantes em `lib/utils/regras_negocio.dart`. Para mudar a regra das 24h, basta alterar `antecedenciaMinimaCancelamento`.

---

## Como conectar à API Spring Boot

Quando a API estiver pronta:

**1.** Adicione o pacote [`http`](https://pub.dev/packages/http):

```bash
flutter pub add http
```

**2.** Crie a pasta `lib/repositories/http/` com uma classe para cada interface. Exemplo:

```dart
// lib/repositories/http/http_servico_repository.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class HttpServicoRepository implements ServicoRepository {
  HttpServicoRepository(this.baseUrl);
  final String baseUrl; // ex.: 'http://192.168.0.10:8080/api'

  @override
  Future<Instituicao> buscarInstituicao() async {
    final resposta = await http.get(Uri.parse('$baseUrl/instituicoes/1'));
    if (resposta.statusCode != 200) {
      throw const RepositoryException('Não foi possível carregar a instituição.');
    }
    return Instituicao.fromJson(jsonDecode(resposta.body));
  }

  // ... demais métodos da interface ServicoRepository
}
```

Os modelos já têm `fromJson`/`toJson`, com os nomes de campo do banco (`id_servico`, `tipo_custo`...).

**3.** Em `lib/main.dart`, troque as implementações:

```dart
// final ServicoRepository servicoRepository = MockServicoRepository(banco);
final ServicoRepository servicoRepository = HttpServicoRepository(urlDaApi);
```

As telas e os providers **não mudam**.

> As regras de negócio que hoje estão nos repositórios mock (vagas, prazos, lista de espera) devem ser implementadas **no backend**. O mock serve de referência do comportamento esperado.
>
> 📱 No celular, `localhost` é o próprio celular. Use o **IP do computador** na rede Wi-Fi (ex.: `http://192.168.0.10:8080`). Para usar HTTP sem "s", o Android exige `android:usesCleartextTraffic="true"` no `AndroidManifest.xml` (apenas em desenvolvimento).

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

Nenhuma tela usa cor ou fonte "solta": tudo vem de `lib/theme/`. Para ver todos os componentes, entre no app e vá em **Perfil → Design system (demonstração)**.
