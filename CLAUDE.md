# Vitta — contexto para o Claude

App Flutter (Android) de agendamento nas clínicas-escola da UNIT-PE: psicologia, fisioterapia, estética e odontologia. Projeto acadêmico de ADS (5º período). O `README.md` descreve funcionalidades, tecnologias e como rodar. Este arquivo guarda o que não está lá.

Repositório: https://github.com/Otyyv/locus-mobile

A história completa do projeto (etapas, decisões, Figma, apresentações) está em @docs/HISTORICO.md.

## Como trabalhar neste projeto

- A equipe tem pouca experiência com mobile: explique em português simples e faça mudanças em passos pequenos.
- Commits ao final de cada etapa, com mensagem em português.
- Antes de instalar qualquer pacote, diga o que é e para que serve, e espere aprovação. Os pacotes aprovados estão na tabela "Pacotes aprovados pelo grupo" em `docs/DIVISAO_EQUIPE.md`.
- Campos que ainda não existem no banco do time levam o comentário `// proposta: ainda não está no banco`.
- Rode `flutter analyze` e `flutter test` (249 testes em `test/`, inclusive testes de tela em `test/telas_prestador_test.dart` e `test/checkin_paciente_test.dart`) depois de mexer em código.

## Arquitetura

- **Dados mock em memória** (`lib/data/mock_database.dart`, gerados a partir de "agora"). Cada repositório tem uma interface em `lib/repositories/` e a implementação mock em `lib/repositories/mock/`. Há também a implementação com banco real em `lib/repositories/supabase/` (veja `supabase/LEIA-ME.md`). Não haverá integração com a API Spring Boot do time de web. Os modelos já têm `fromJson`/`toJson`.
- **Estado:** `ChangeNotifier` com provider, em `lib/providers/`.
- **Navegação:** go_router com `StatefulShellRoute.indexedStack` (abas) e proteção por login/perfil, em `lib/routes/`.
- **Regras de negócio** ficam todas em `lib/utils/regras_negocio.dart`.
- **Design system** em `lib/theme/`: tema escuro, fundo `#121412`, superfície `#1A1C1A`, borda `#2E312E`, verde `#94FB6C`, info `#6FD6E6`, fontes Sora (títulos) e Inter (texto). Os widgets reutilizáveis ficam em `lib/widgets/`.

## Perfis e regras de negócio

- **Paciente:** agenda, confirma, cancela e entra na lista de espera.
- **Prestador:** vê a agenda, marca realizado ou falta, abre e fecha horários, oferece vaga ao 1º da fila, tira da fila quem desistiu e lê o QR do check-in.
- 1 agendamento por horário.
- 1 agendamento ativo por serviço.
- Vagas por semestre.
- Cancelar só até 24h antes. Cancelar libera a vaga e a oferece ao 1º da lista de espera.
- Confirmar presença só a partir de 48h antes.
- Só o prestador marca realizado ou falta.
- Check-in por QR Code de 1h antes até 30 min depois do início; só o prestador do serviço lê o QR (veja `docs/propostas/checkin-qrcode.md`).
- Login com Google (só com o Supabase): sempre como paciente; prestadores entram com e-mail e senha (veja `supabase/LEIA-ME.md`, seção 6).

**Contas de exemplo:** `maria@exemplo.com` (paciente) e `carla@exemplo.com` (prestador). Senha `123456` (a tela de login não tem mais atalhos: digite e-mail e senha). Com o Supabase, o paciente também pode entrar com o Google.

## Argumento do projeto (pedido do professor)

O problema não é "não existe agendamento online". O problema é o **WhatsApp das clínicas como gargalo**: agendar, confirmar, remarcar, cancelar e perguntar por vaga disputam o mesmo atendimento manual.

**Por que app e não só web:**
- O site informa e o app vai até o paciente.
- Notificação de vaga liberada para o 1º da fila, com aceite em um toque.
- Confirmação de presença sem mensagem.
- Tratamentos contínuos, com várias sessões no semestre.

A **web** serve para descobrir serviços e gerir as clínicas. O **app** serve para acompanhar o tratamento.

**Já implementado (antes listado como "próximas versões"):**
- check-in por QR Code na recepção;
- documentos pela câmera (foto do encaminhamento);
- consulta no calendário do celular;
- modo offline (catálogo, agendamentos e avisos);
- login com digital;
- lembretes de consulta por notificação no celular (48h, 24h, 1h e 15 min antes);
- alertas com som e vibração: "Cheguei à clínica" avisa o prestador, e o check-in confirmado avisa o paciente com o tempo de espera.

**Próximas versões (ainda não implementadas):**
- aviso de chegada por localização;
- notificações push reais enviadas pelo servidor (hoje os avisos e lembretes são gerados no próprio app);
- avisos e login por e-mail no Supabase (hoje só com os dados de exemplo; o check-in e a lista de espera já estão no Supabase).

## Divisão da equipe

O app está dividido em 4 partes, cada uma com um dono: base, catálogo e agendamento, acompanhamento do paciente, e prestador. Os detalhes estão em `docs/DIVISAO_EQUIPE.md`. Antes de mexer num arquivo de outra parte, confira quem é o dono.

## Materiais em `docs/`

- `docs/DEMONSTRACAO.md`: roteiro para apresentar o app ao vivo (contas, check-in com `DEMO_CHECKIN` e cuidados no dia).
- `docs/propostas/`: propostas aprovadas pelo grupo (ex.: check-in por QR Code).
- `docs/prints/`: 14 prints das telas do app, usados no protótipo do Figma e na apresentação. São de antes da identidade Vitta e não têm as telas do check-in.
- `docs/apresentacao/Locus_Apresentacao_V5.html`: apresentação atual (20 slides). Abre direto no navegador. É um pacote gerado: os slides ficam num template JSON dentro do próprio HTML, junto com imagens e fontes em base64.
- **Protótipo navegável no Figma:** arquivo "Vitta – App Mobile (protótipo)", página App, com 14 telas e conexões a partir de "01 - Login".

## Pendências conhecidas

- Tela de lista de espera do prestador ficou fora do protótipo do Figma.
