# Locus — contexto para o Claude

App Flutter (Android) de agendamento nas clínicas-escola da UNIT-PE: psicologia, fisioterapia, estética e odontologia. Projeto acadêmico de ADS (5º período). O `README.md` descreve funcionalidades, tecnologias e como rodar. Este arquivo guarda o que não está lá.

Repositório: https://github.com/Otyyv/locus-mobile

A história completa do projeto (etapas, decisões, Figma, pesquisa, apresentações) está em @docs/HISTORICO.md.

## Como trabalhar neste projeto

- A equipe tem pouca experiência com mobile: explique em português simples e faça mudanças em passos pequenos.
- Commits ao final de cada etapa, com mensagem em português.
- Antes de instalar qualquer pacote, diga o que é e para que serve, e espere aprovação. Hoje só existem provider, go_router, google_fonts e intl.
- Campos que ainda não existem no banco do time levam o comentário `// proposta: ainda não está no banco`.
- Rode `flutter analyze` e `flutter test` (11 testes em `test/regras_e_repositorios_test.dart`) depois de mexer em código.

## Arquitetura

- **Dados mock em memória** (`lib/data/mock_database.dart`, gerados a partir de "agora"). Cada repositório tem uma interface em `lib/repositories/` e a implementação mock em `lib/repositories/mock/`, pronta para trocar por uma API REST em Spring Boot (backend do time). Os modelos já têm `fromJson`/`toJson`.
- **Estado:** `ChangeNotifier` com provider, em `lib/providers/`.
- **Navegação:** go_router com `StatefulShellRoute.indexedStack` (abas) e proteção por login/perfil, em `lib/routes/`.
- **Regras de negócio** ficam todas em `lib/utils/regras_negocio.dart`.
- **Design system** em `lib/theme/`: tema escuro, fundo `#121412`, superfície `#1A1C1A`, borda `#2E312E`, verde `#94FB6C`, info `#6FD6E6`, fontes Sora (títulos) e Inter (texto). Os widgets reutilizáveis ficam em `lib/widgets/`.

## Perfis e regras de negócio

- **Paciente:** agenda, confirma, cancela e entra na lista de espera.
- **Prestador:** vê a agenda, marca realizado ou falta, abre e fecha horários e oferece vaga ao 1º da fila.
- 1 agendamento por horário.
- 1 agendamento ativo por serviço.
- Vagas por semestre.
- Cancelar só até 24h antes. Cancelar libera a vaga e a oferece ao 1º da lista de espera.
- Confirmar presença só a partir de 48h antes.
- Só o prestador marca realizado ou falta.

**Contas de exemplo:** `maria@exemplo.com` (paciente) e `carla@exemplo.com` (prestador). A tela de login tem atalhos para as duas.

## Argumento do projeto (pedido do professor)

O problema não é "não existe agendamento online". O problema é o **WhatsApp das clínicas como gargalo**: agendar, confirmar, remarcar, cancelar e perguntar por vaga disputam o mesmo atendimento manual.

**Por que app e não só web:**
- O site informa e o app vai até o paciente.
- Notificação de vaga liberada para o 1º da fila, com aceite em um toque.
- Confirmação de presença sem mensagem.
- Tratamentos contínuos, com várias sessões no semestre.

A **web** serve para descobrir serviços e gerir as clínicas. O **app** serve para acompanhar o tratamento.

**Próximas versões (ainda não implementadas):**
- check-in por QR Code na recepção;
- aviso de chegada por localização;
- documentos pela câmera;
- consulta no calendário do celular;
- modo offline;
- login com digital;
- notificações push reais (hoje os avisos são só dentro do app).

## Divisão da equipe

O app está dividido em 4 partes, cada uma com um dono: base, catálogo e agendamento, acompanhamento do paciente, e prestador. Os detalhes estão em `docs/DIVISAO_EQUIPE.md`. Antes de mexer num arquivo de outra parte, confira quem é o dono.

## Materiais em `docs/`

- `docs/prints/`: 14 prints das telas do app, usados no protótipo do Figma e na apresentação.
- `docs/apresentacao/Locus_Apresentacao_V5.html`: apresentação atual (20 slides). Abre direto no navegador. É um pacote gerado: os slides ficam num template JSON dentro do próprio HTML, junto com imagens e fontes em base64.
- **Protótipo navegável no Figma:** arquivo "Locus – App Mobile (protótipo)", página App, com 14 telas e conexões a partir de "01 - Login".
- **Pesquisa (Google Forms):** as 45 respostas atuais são **simuladas**, com autorização do professor nesta fase. Os números da apresentação vêm delas e devem ser trocados quando houver respostas reais.

## Pendências conhecidas

- Integrar com a API Spring Boot quando ela existir.
- Tela de lista de espera do prestador ficou fora do protótipo do Figma.
