# Vitta (ex-Locus): situação do projeto em 27/11/2026

Resumo para outro Claude assumir o projeto. Leia também o `CLAUDE.md` (regras de trabalho), o `README.md`, o `docs/DIVISAO_EQUIPE.md` (quem é dono de cada parte) e o `docs/DEMONSTRACAO.md` (roteiro da apresentação).

- **Repositório:** https://github.com/Otyyv/locus-mobile (branch `main`, último merge: PR #35, commit `29fd778`)
- **Estado da `main`:** `flutter analyze` limpo e **174 testes passando**

---

## 1. O que é

App **Flutter, só Android**, para agendar atendimentos nas clínicas-escola da UNIT-PE: psicologia, fisioterapia, estética e odontologia. É um projeto acadêmico de ADS, 5º período, feito por uma equipe de 4 pessoas com pouca experiência em mobile. Por isso: explicar em português simples, mudar em passos pequenos e escrever os commits em português.

- **Nome:** o app se chamava **Locus** e agora se chama **Vitta** (PR #28 e #29). O logo é um batimento com coração e está em `docs/marca/`. O repositório e o pacote Dart continuam `locus-mobile` / `locus_mobile`.
- **Argumento do projeto:** o problema não é faltar agendamento online, e sim o **WhatsApp da clínica como gargalo**. O app vai até o paciente com lembretes, vaga liberada para o 1º da fila, confirmação sem mensagem e check-in por QR.

## 2. Decisões já tomadas (não reabrir)

| Decisão | Detalhe |
|---|---|
| **Só app, sem versão web** | Uma versão Flutter Web chegou a ser criada e foi removida. |
| **Sem API Spring Boot** | Não vai haver integração com o backend do time de web (PR #20). Tudo sobre isso foi tirado da documentação. |
| **Banco real = Supabase** | Ligado por arquivo de configuração. Sem o arquivo, o app usa os dados de exemplo (mock). |
| **Pacotes só com aprovação** | Antes de instalar, explicar o que é e esperar o ok. Lista aprovada em `docs/DIVISAO_EQUIPE.md` → "Pacotes aprovados pelo grupo". |
| **Dados falsos na pesquisa** | As respostas do formulário da pesquisa foram simuladas, com o aval do professor, para esta fase. |

## 3. Arquitetura (resumo)

- **Repositórios:** cada um tem uma interface em `lib/repositories/`, com três implementações:
  - `mock/`: dados de exemplo em memória, em `lib/data/mock_database.dart` e `dados_exemplo.dart`, gerados a partir de "agora";
  - `supabase/`: banco real;
  - `Cache*`: cópia local para o modo offline. `SemConexaoException` liga o modo offline.
- **`lib/main.dart`:** é o único lugar que escolhe a origem dos dados.
- **Estado e navegação:** estado com `provider` (`ChangeNotifier`) em `lib/providers/`; navegação com `go_router` (abas e proteção por perfil) em `lib/routes/`.
- **Regras de negócio:** todas em `lib/utils/regras_negocio.dart`, com testes.
- **Design system:** em `lib/theme/` e `lib/widgets/`. Tema escuro, verde `#94FB6C`, fontes Sora e Inter.

## 4. Funcionalidades prontas

**Paciente**
- Ver o catálogo, com busca e filtros, e agendar.
- Enviar foto do encaminhamento pela câmera (`image_picker`).
- Confirmar presença (a partir de 48h antes) e cancelar (até 24h antes). Cancelar oferece a vaga ao 1º da lista de espera.
- Entrar na lista de espera e receber avisos.
- Lembretes por notificação no celular (`flutter_local_notifications`, fuso de Recife).
- Adicionar a consulta ao calendário do celular (`add_2_calendar`).
- **Check-in por QR Code:** botão em *Meus agendamentos* que mostra o QR (`qr_flutter`).

**Prestador**
- Ver a agenda do dia e marcar "realizado" ou "falta" (só depois do horário).
- Abrir e fechar horários.
- Lista de espera: oferecer a vaga ao 1º da fila ou tirar alguém da fila.
- **Ler o QR do check-in** com a câmera (`mobile_scanner`). A agenda passa a mostrar "Chegou às HH:mm" e o resumo do dia, "N chegou".

**Base**
- Login com senha forte e sessão criptografada (`flutter_secure_storage`).
- A sessão sai sozinha após 15 min sem uso.
- Desbloqueio com a digital (`local_auth`).
- Cadastro e edição do perfil.
- **Modo offline:** catálogo, agendamentos e avisos ficam em cópia local.

**Regras:**
- 1 agendamento por horário.
- 1 agendamento ativo por serviço.
- Vagas por semestre.
- O check-in vale de **1h antes até 30 min depois** do início, e só o prestador daquele serviço pode ler o QR. A proposta completa está em `docs/propostas/checkin-qrcode.md`.

**Contas de exemplo:**
- Senha `123456` para todas. A tela de login **não tem mais atalhos** (PR #35): é preciso digitar e-mail e senha.
- Contas principais:
  - Maria (paciente): `maria@exemplo.com`;
  - Carla (prestadora de Psicoterapia): `carla@exemplo.com`;
  - João (paciente do check-in);
  - Lucas (prestador de Fisioterapia ortopédica, que lê o QR).
- A lista completa está no `README.md`.

## 5. Supabase

- **Projeto:** `locus`, região São Paulo, plano Free.
- **Arquivos:** `supabase/schema.sql` (tabelas, regras em funções e permissões), `supabase/seed.sql` (gerado por `dart run tool/gerar_seed_supabase.dart`) e `supabase/LEIA-ME.md` (passo a passo).
- **O que fica no banco:** instituição, serviços, profissionais, horários e **agendamentos**.
- **O que continua no mock:** login, lista de espera, avisos e **check-in**. O mock funciona como "espelho" do banco: os IDs batem porque o gerador de dados é determinístico.
- **Segurança:** o app usa só a **chave pública** (publishable), que só lê as tabelas. Toda gravação passa por funções `security definer` com as regras: `agendar`, `confirmar_presenca`, `cancelar_agendamento`, `registrar_atendimento`, `abrir_horario` e `fechar_horario`.
- **Rodar com o banco:** `flutter run --dart-define-from-file=supabase.json`. O `supabase.json` (URL + chave pública) **não vai para o GitHub**; é passado à parte. O modelo é o `supabase.example.json`.
- **Antes de apresentar:** rodar `select resetar_dados_demo();` no SQL Editor. Ele recria os dados com datas a partir de hoje e apaga os agendamentos de teste.
- **Acesso ao painel:** cada pessoa entra com a própria conta Supabase, por convite em Organization settings → Team. Nunca compartilhar a senha do banco nem as chaves *secret* ou *service_role*.

## 6. Como rodar e demonstrar

```bash
flutter pub get
flutter run --release --dart-define=DEMO_CHECKIN=true                 # demo com mock + check-in ao vivo
flutter run --release --dart-define-from-file=supabase.json          # com o banco real
flutter analyze && flutter test                                      # sempre depois de mexer em código
```

Outras opções (`SIMULAR_OFFLINE`, `INATIVIDADE_MINUTOS=1` e `LEMBRETE_TESTE`) e o roteiro completo estão em `docs/DEMONSTRACAO.md`.

Cuidados na demonstração:
- Com o mock, os dados vivem só na memória. Fechar o app zera tudo e muda os QR.
- Use **um celular só** para o check-in.

## 7. Material de apresentação

- **`docs/apresentacao/Locus_Apresentacao_V5.html`:** 20 slides, com gráficos da pesquisa e o slide "O que só o celular faz". É um pacote gerado: o conteúdo fica num JSON dentro do HTML.
- **`docs/apresentacao/Locus_Pitch_v2.html` e `.pdf`:** celular com as telas trocando e itens clicáveis.
- **Protótipo no Figma:** "Vitta – App Mobile (protótipo)", com 14 telas.
- **`docs/prints/`:** 14 prints. São **anteriores à marca Vitta e ao check-in**.
- As apresentações ainda usam o nome **Locus** e não mostram o check-in nem o Supabase.

## 8. O que está pendente

1. **Check-in no Supabase (passo 4 da proposta):** a branch `parte4-checkin-supabase` (commit `97bc894`) **ainda não entrou na `main`**. Ela traz a função `fazer_checkin` no `schema.sql`, o `SupabaseCheckinRepository` e testes. Depois do merge, é preciso rodar o `schema.sql` novo no Supabase e regenerar e rodar o seed.
2. **Lista de espera no Supabase:** hoje fica no mock.
3. **Atualizar as apresentações e os prints:** nome Vitta, telas de check-in, slide do Supabase e print da lista de espera do prestador, que também falta no Figma.
4. **Próximas versões, ainda não feitas:** aviso de chegada por localização e notificações push reais enviadas pelo servidor.
5. **`docs/HISTORICO.md` desatualizado:** não cobre o Supabase, a marca Vitta nem o check-in. Ainda diz que só existiam 4 pacotes.
6. **Limpeza:** há cerca de 35 branches antigas no GitHub, já juntadas, que podem ser apagadas.
7. **Segurança:** confirmar se a senha do banco Supabase já foi redefinida (Project Settings → Database).

## 9. Como trabalhar no repositório

- Uma branch por mudança, Pull Request e merge na `main`. O `gh` CLI não está instalado nesta máquina; os PRs foram feitos pela interface do GitHub.
- Antes de mexer num arquivo de outra parte, confira o dono em `docs/DIVISAO_EQUIPE.md`.
- Campos que ainda não existem no banco do time levam `// proposta: ainda não está no banco`.
- As mensagens de commit vão num arquivo UTF-8 **sem BOM**, passado com `git commit -F` (o Windows já colocou BOM antes).
