# Locus — divisão do app entre 4 pessoas

O app tem 81 arquivos Dart, com uns 9.500 linhas. A divisão é por **funcionalidade**: cada pessoa fica dona de um pedaço que vai da tela até os dados. Assim cada uma consegue mexer no seu pedaço sem pisar no código das outras.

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

| Parte | Tamanho aproximado | Telas |
|---|---|---|
| 1. Base, acesso e design system | ~2.560 linhas | Login, Cadastro, Perfil, Demo do design system |
| 2. Catálogo e agendamento | ~2.090 linhas | Serviços, Ficha do serviço, Horários, Confirmação, Sucesso |
| 3. Acompanhamento do paciente | ~2.160 linhas + testes | Início, Meus agendamentos, Avisos |
| 4. Prestador e lista de espera | ~2.720 linhas (1.060 são dados de exemplo) | Agenda, Atendimento, Horários do prestador, Lista de espera |

---

## Parte 1 — Base, acesso e design system

**É o "chão" do app.** Cuida do visual, da navegação e do login.

**Arquivos:**
- `lib/main.dart`: onde os repositórios são ligados. É o único lugar que decide se os dados vêm do mock ou da API.
- `lib/app.dart`
- `lib/routes/app_router.dart` e `lib/routes/rotas.dart`: todas as rotas e a proteção por login e perfil.
- `lib/theme/`: cores, espaçamentos, textos e tema.
- `lib/screens/auth/`: `login_screen.dart` e `cadastro_screen.dart`.
- `lib/screens/comum/perfil_screen.dart`
- `lib/screens/demo/design_system_demo_screen.dart`
- `lib/providers/sessao_provider.dart`: guarda quem está logado.
- `lib/repositories/auth_repository.dart`, `lib/repositories/repository_exception.dart` e `lib/repositories/mock/mock_auth_repository.dart`
- `lib/models/usuario.dart`
- `lib/utils/validadores.dart`
- **Widgets compartilhados** em `lib/widgets/`: `locus_button`, `locus_text_field`, `locus_card`, `locus_logo`, `locus_filter_chip`, `locus_search_field`, `status_chip`, `estado_tela`, `mensagem_erro`, `abas_scaffold`, `fundo_brilho` e `secao_titulo`.

**Próximas tarefas:**
- Criar a base da integração com a API Spring Boot, em `lib/repositories/http/`: cliente HTTP, endereço da API e token de login. Fazer o `HttpAuthRepository`.
- Login com a digital. Precisa de um pacote novo, então a equipe tem que aprovar antes.
- Editar perfil.
- Manter o design system atualizado com o Figma.

---

## Parte 2 — Catálogo e agendamento (paciente)

**É o caminho do paciente até marcar a consulta.**

**Arquivos:**
- `lib/screens/paciente/`: `servicos_screen.dart`, `servico_detalhe_screen.dart`, `horarios_screen.dart`, `confirmar_agendamento_screen.dart` e `agendamento_sucesso_screen.dart`.
- `lib/providers/servicos_provider.dart`: lista, busca e filtros.
- `lib/repositories/servico_repository.dart` e `lib/repositories/mock/mock_servico_repository.dart`
- `lib/models/`: `servico`, `instituicao`, `instituicao_servico`, `profissional`, `horario_disponivel` e `servico_horario`.
- `lib/models/visoes/`: `servico_oferta`, `horario_vaga` e `escolha_horario`.
- **Widgets:** `servico_card`, `categoria_icone`, `faixa_datas`, `horario_item` e `lista_verificacao`.
- `lib/utils/busca_texto.dart` e `test/busca_texto_test.dart`: busca de texto (sem acento, várias palavras) e seus testes.
- `lib/utils/calendario_agendamento.dart` e `test/calendario_agendamento_test.dart`: evento de "Adicionar ao calendário" (pacote `add_2_calendar`, aprovado pelo grupo) e seus testes.
- `lib/repositories/cache/` e `test/cache_servico_repository_test.dart`: modo offline do catálogo e da ficha do serviço (cópia local com `shared_preferences`, aprovado pelo grupo) e seus testes. Para demonstrar: `flutter run --dart-define=SIMULAR_OFFLINE=true`.

**Próximas tarefas:**
- `HttpServicoRepository`, ligado à API.
- Melhorar busca e filtros.
- "Adicionar ao calendário do celular" na tela de sucesso.
- Enviar documento pela câmera, como o encaminhamento, antes da consulta.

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
- **Widgets:** `agendamento_card` e `aviso_tile`.
- `test/regras_e_repositorios_test.dart`

**Próximas tarefas:**
- `HttpAgendamentoRepository` e `HttpAvisoRepository`, ligados à API.
- **Notificações push reais**: vaga liberada com "Aceitar/Recusar" e lembrete de confirmação. É o principal argumento do "por que app". Precisa de um pacote novo, então a equipe tem que aprovar.
- Manter os testes passando e criar testes para cada regra nova.

---

## Parte 4 — Prestador e lista de espera

**É o lado de quem atende**, mais a fila de espera e os dados de exemplo.

**Arquivos:**
- `lib/screens/prestador/`: `prestador_shell.dart`, `agenda_screen.dart`, `atendimento_detalhe_screen.dart`, `horarios_prestador_screen.dart` e `lista_espera_prestador_screen.dart`.
- `lib/providers/agenda_prestador_provider.dart` e `lib/providers/lista_espera_prestador_provider.dart`
- `lib/repositories/lista_espera_repository.dart` e `lib/repositories/mock/mock_lista_espera_repository.dart`
- `lib/models/lista_espera.dart` e `lib/models/visoes/item_lista_espera.dart`
- `lib/data/mock_database.dart` e `lib/data/dados_exemplo.dart`: o "banco" em memória e os dados de exemplo.

**Próximas tarefas:**
- `HttpListaEsperaRepository`, ligado à API.
- **Check-in por QR Code**: o paciente mostra o QR e o prestador lê, ou o contrário. A presença é registrada sozinha. Precisa de um pacote novo, então a equipe tem que aprovar.
- Manter os dados de exemplo coerentes com o banco do time. Os campos que ainda não existem levam `// proposta: ainda não está no banco`.

---

## Arquivos que mais de uma pessoa vai precisar mexer

Cada um tem **um dono**. Quem precisar mudar algo nele combina com o dono antes, ou deixa o dono revisar.

| Arquivo | Dono | Quando os outros precisam mexer |
|---|---|---|
| `lib/routes/app_router.dart` e `rotas.dart` | Parte 1 | Toda tela nova precisa de rota. |
| `lib/main.dart` | Parte 1 | Na hora de trocar um mock pelo repositório HTTP. |
| `lib/widgets/` compartilhados | Parte 1 | Para criar uma variação de botão, card etc. |
| `lib/models/enums.dart` | Parte 3 | Para criar um status novo. |
| `lib/utils/regras_negocio.dart` | Parte 3 | Para criar uma regra nova. Ela vem acompanhada de teste. |
| `mock_agendamento_repository.dart` | Parte 3 | A Parte 2 cria agendamento por ele e a Parte 4 marca realizado ou falta. |
| `lib/data/` | Parte 4 | Para acrescentar dados de exemplo. |

## Como trabalhar sem atrapalhar os outros

1. **Usem Git e GitHub.** Cada pessoa trabalha numa *branch* com o nome da sua parte, por exemplo `parte2-calendario`, e junta na `main` por *pull request*.
2. Antes de juntar, rodem `flutter analyze` e `flutter test`. Os dois têm que passar. Hoje estão: **0 problemas e 11 testes passando**.
3. As telas **nunca** usam o mock direto. Elas usam a interface do repositório. É isso que permite trocar mock por API sem mexer em tela.
4. Use as cores e os estilos de `lib/theme/`. Nada de cor solta no código.
5. Antes de instalar qualquer pacote, avise o grupo: diga o que é e para que serve.
6. O `CLAUDE.md` na raiz explica o projeto para o Claude de cada um. Quando mudar algo importante, atualize esse arquivo.
