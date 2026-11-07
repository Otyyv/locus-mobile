# Histórico do projeto Locus

Este arquivo resume tudo o que já foi feito no app mobile: o que foi construído, as decisões tomadas e por quê, e os materiais que existem fora do código. É para qualquer pessoa da equipe, ou o Claude Code dela, entender o projeto sem precisar da conversa original. O `CLAUDE.md` traz as regras do dia a dia; este arquivo traz a história.

Repositório: https://github.com/Otyyv/locus-mobile

---

## 1. Ponto de partida

- **Equipe:** projeto acadêmico de ADS (5º período, UNIT-PE). Ninguém tinha experiência com mobile, então tudo foi feito em passos pequenos, explicado em português simples e com commit ao fim de cada etapa.
- **Pedido original:** um app Android em Flutter para agendar atendimentos nas clínicas-escola da UNIT-PE (psicologia, fisioterapia, estética e odontologia), com dois perfis:
  - **paciente:** comunidade externa, aluno ou funcionário;
  - **prestador:** estudante ou docente que atende.
- **Restrições definidas no começo:**
  - Dados de exemplo (mock) atrás de interfaces de repositório, prontos para trocar por uma API Spring Boot (backend do time).
  - Modelos com `fromJson`/`toJson`, usando os nomes de campo do banco do time.
  - Só os pacotes necessários, cada um aprovado antes de instalar: `provider`, `go_router`, `google_fonts` e `intl`.
  - Campos que ainda não existem no banco marcados com `// proposta: ainda não está no banco`.
- **Aparelho de teste:** moto g84 5G (Android 15), por cabo USB com depuração ativada.

## 2. As 8 etapas do app (commits de 04/10/2026)

| Commit | Etapa | O que entrou |
|---|---|---|
| `6135e90` | 1 | Projeto Flutter criado e rodando no Android. O NDK precisou ser instalado à mão. |
| `3362757` | 2 | Tema escuro e widgets base do design system. |
| `546e53b` | 3 | Modelos, dados de exemplo, repositórios mock e login. |
| `91566ec` | 4 | Início, lista de serviços com filtros e ficha do serviço. |
| `aa4237f` | 5 | Escolha de horário, confirmação e tela de sucesso. |
| `0ed2ccb` | 6 | Meus agendamentos, listas de espera e avisos do paciente. |
| `eddbf2f` | 7 | Agenda do prestador e registro de realizado/falta. |
| `0aac3eb` | 8 | Lista de espera e horários do prestador. |
| `c4a00ea` | — | README em português. |

**Regras de negócio implementadas** (em `lib/utils/regras_negocio.dart` e nos repositórios mock):
- 1 agendamento por horário.
- 1 agendamento ativo por serviço.
- Vagas limitadas por semestre; quando esgotam, o paciente só pode entrar na lista de espera.
- Cancelar só até 24h antes. Cancelar libera a vaga e a oferece ao 1º da lista de espera.
- Confirmar presença só a partir de 48h antes.
- Só o prestador marca realizado ou falta, e só depois do horário.

**Testes:** 11 testes em `test/regras_e_repositorios_test.dart`, todos passando. O `flutter analyze` não aponta problemas.

**Bugs encontrados e corrigidos durante o caminho:**
- **Agenda do prestador:** trocar de dia rápido mostrava o dia errado. O carregamento antigo terminava depois do novo. Agora só aplica o resultado se ainda for o dia pedido.
- **Ponto em aberto:** num teste manual, o João conseguiu agendar em 5 lugares ao mesmo tempo. A regra limita só 1 agendamento ativo **por serviço**; não existe limite entre serviços diferentes. A equipe decidiu deixar para depois.

## 3. Visual a partir do Figma da equipe (commit `e04a9fd`, 07/11/2026)

Colegas fizeram telas mobile no Figma (aba "Mobile"). O app **manteve a estrutura própria** e só pegou do Figma o que funcionava:
- **Paleta:**
  - fundo `#121412`;
  - superfície `#1A1C1A`;
  - borda `#2E312E`;
  - verde `#94FB6C`;
  - info `#6FD6E6`;
  - erro `#FF7A8A`.
- **Fontes:** Sora para títulos e Inter para texto.
- **Componentes:**
  - chips de status retangulares em maiúsculas;
  - cards com faixa lateral colorida;
  - ícones de categoria em quadrado arredondado;
  - faixa de datas que mostra os dias com vaga;
  - lista de horários.
- **Widgets novos:** `fundo_brilho`, `horario_item`, `lista_verificacao` e `locus_search_field`. O antigo `horario_chip` foi removido.

## 4. Protótipo navegável no Figma

- **Arquivo:** "Locus – App Mobile (protótipo)": https://www.figma.com/design/iWeg9radXdn95kIrHenUxD
- **Página App:** 14 telas montadas a partir dos prints reais do app (`docs/prints/`), com áreas clicáveis ligando as telas. O fluxo começa em "01 - Login":
  - Login → Início → Serviços → Ficha → Horários → Confirmação → Sucesso → Agendamentos.
  - Na tela de Login, o atalho da Carla leva ao fluxo do prestador: Agenda → Atendimento / Horários.
  - Abas inferiores e botões de voltar também navegam.
- **Página Componentes:** 18 variáveis de cor, 12 estilos de texto e 45 ícones.
- **Como foi montado:** o Figma do time está no plano gratuito, que bloqueia as automações. O protótipo foi feito com o plugin **Scripter**, rodando um script.
- **Fora do protótipo:** a tela "lista de espera do prestador".

## 5. Argumento do projeto (pedido do professor)

O professor perguntou por que fazer um **app**, se tudo poderia ser feito pela **web**, e pediu para atualizar a problemática.

- **Problemática nova:** o problema é o **WhatsApp das clínicas como gargalo**. Agendar, confirmar, remarcar, cancelar e perguntar por vaga disputam o mesmo atendimento manual. Isso gera demora, faltas e vagas canceladas que ficam vazias.
- **Resposta honesta:** um site bem feito faria quase tudo. O diferencial do app é **ir até o paciente depois de marcar**:
  - notificação de vaga liberada para o 1º da fila, com aceite em um toque;
  - confirmação de presença sem mensagem;
  - tratamentos contínuos, com várias sessões no semestre.
- **Papéis:** a **web** serve para descobrir e gerir. O **app** serve para acompanhar o tratamento.
- **Recursos de celular apresentados como "próximas versões"** (nenhum implementado):
  - check-in por QR Code;
  - aviso de chegada por localização;
  - documentos pela câmera;
  - consulta no calendário do celular;
  - modo offline;
  - login com digital.

## 6. Pesquisa (Google Forms)

- Formulário "Pesquisa: Conhecimento e Uso dos Serviços Acadêmicos de Saúde" (12 perguntas).
- **Atenção: as 45 respostas atuais são simuladas.** Foram geradas automaticamente, com autorização do professor para esta fase do projeto:
  - 25 numa primeira rodada;
  - 20 numa segunda, ajustada para que a maior dificuldade fosse **agendamento**, e não divulgação.
- **Resultados usados nas apresentações** (calculados sobre as 45):

  | Indicador | Resultado |
  |---|---|
  | Dificuldade para agendar | 78% |
  | Falta de divulgação | 49% |
  | Locomoção | 27% |
  | Usariam uma plataforma unificada | 84% |
  | Agendaram pelo WhatsApp (entre quem já usou) | 64% |
  | Esperaram mais de 1 semana | 61% |

- **Notas médias, de 1 a 5:**

  | Item | Nota |
  |---|---|
  | Custos | 1,8 |
  | Agendar | 2,1 |
  | Informação | 2,4 |
  | Qualidade | 3,2 |
  | Satisfação | 3,8 |

- **O que mais pedem na plataforma:**

  | Recurso | % |
  |---|---|
  | Agendamento online | 71% |
  | Filtro por custo e tipo | 56% |
  | Lembrete | 49% |
  | Contato direto | 44% |
  | Avaliações | 42% |
  | Mapa | 36% |

- **Quando houver respostas reais,** esses números precisam ser trocados nas apresentações.

## 7. Apresentações (`docs/apresentacao/`)

Os arquivos HTML abrem direto no navegador, sem internet.
- **`Locus_Apresentacao_V5.html`:** apresentação longa, com 20 slides. Inclui:
  - problemática com a conversa de WhatsApp lotada;
  - gráficos da pesquisa;
  - "Por que um app?", com um celular mostrando notificações;
  - "O que só o celular faz";
  - "Web e app";
  - fluxo de telas com prints reais.

  É um pacote gerado: os slides ficam num template JSON dentro do próprio HTML. A V4 é a versão anterior.
- **`Locus_Pitch_v2.html` e `Locus_Pitch_v2.pdf`:** pitch curto, com 9 slides e visual claro. Nos slides 4 (Solicitante) e 5 (Resolvedor), um celular passa as telas do app sozinho, e a lista ao lado é **clicável**: clicar num item mostra a tela correspondente. As opções ficam em preto e a ativa em verde. No PDF, o celular fica parado na tela de login.
- **Slides no Canva:** existe também uma apresentação de 11 slides, feita no começo.

## 8. Divisão da equipe

O app foi dividido em 4 partes, cada uma com um dono. Os detalhes estão em `docs/DIVISAO_EQUIPE.md`.

| Parte | Responsabilidade |
|---|---|
| 1 | Base, acesso e design system |
| 2 | Catálogo e agendamento |
| 3 | Acompanhamento do paciente, regras e testes |
| 4 | Prestador, lista de espera e dados de exemplo |

## 9. Pendências

- **Integração com a API Spring Boot:** criar os `Http*Repository` em `lib/repositories/http/` e trocar em `lib/main.dart`. O README explica o passo a passo.
- **Notificações push reais:** hoje os avisos só aparecem dentro do app. Precisa de um pacote novo, aprovado pela equipe.
- **Recursos das "próximas versões":** check-in por QR, digital, calendário etc.
- **Protótipo:** falta o print da lista de espera do prestador, no Figma e no Pitch.
- **Limite de agendamentos simultâneos:** decidir se deve existir um limite entre serviços diferentes (seção 2).
- **Pesquisa:** trocar as respostas simuladas por respostas reais.
