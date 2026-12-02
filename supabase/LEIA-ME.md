# Vitta com banco real (Supabase)

O app pode ler e gravar num banco de verdade, no Supabase. Sem o arquivo `supabase.json`, ele roda normalmente com os dados de exemplo (mock).

## O que vai para o Supabase

| No Supabase | Continua no mock do app |
|---|---|
| Instituição, serviços, profissionais, horários, **agendamentos**, **check-in por QR Code**, **lista de espera** e **login com Google** | Login por e-mail e avisos |

- **Regras de negócio:** ficam em funções do banco, em `schema.sql`. São as mesmas do app: 24h para cancelar, 48h para confirmar, vagas por semestre, 1 agendamento por horário, a janela do check-in (de 1h antes até 30 min depois do início) e a lista de espera (cancelar oferece a vaga ao 1º da fila). Os testes `test/supabase_checkin_test.dart` e `test/supabase_lista_espera_test.dart` conferem se as regras são iguais no banco e no app.
- **Chave do app:** o app usa a chave **pública** do Supabase. Com ela, só dá para **ler** as tabelas; escrever, só pelas funções. As funções conferem as regras, mas **não conferem quem está chamando** (veja a seção 7, "Limitações conhecidas").

## 1. Criar o banco

1. Em https://supabase.com, crie um projeto. A região "South America (São Paulo)" é a mais próxima.
2. No painel, abra **SQL Editor** → **New query**, cole o conteúdo de `supabase/schema.sql` e clique em **Run**.
3. Abra outra query, cole `supabase/seed.sql` e clique em **Run**. Isso carrega os mesmos dados de exemplo do app.

## 2. Ligar o app ao banco

1. No painel, vá em **Project Settings → API Keys** e copie:
   - a **Project URL**, algo como `https://xxxx.supabase.co`;
   - a **chave pública**: a *publishable key* (`sb_publishable_...`) ou, nos projetos antigos, a *anon key*.

   **Nunca** use a *secret* nem a *service_role*.
2. Na raiz do projeto, copie `supabase.example.json` para `supabase.json` e preencha os dois valores. O `supabase.json` não vai para o GitHub.
3. Rode o app:
   ```bash
   flutter run --dart-define-from-file=supabase.json
   ```
   Para gerar um APK:
   ```bash
   flutter build apk --release --dart-define-from-file=supabase.json
   ```

## 3. Renovar as datas dos dados de exemplo

Os horários são relativos ao dia em que os dados foram carregados. Para recriá-los a partir de hoje (isso apaga os agendamentos feitos nos testes), rode no **SQL Editor**:

```sql
select resetar_dados_demo();
```

Se os dados de exemplo do app (`lib/data/dados_exemplo.dart`) mudarem, gere o `seed.sql` de novo e rode-o no SQL Editor:

```bash
dart run tool/gerar_seed_supabase.dart
```

## 4. Atualizar um banco que já existe

As **migrações** da pasta `supabase/migracoes/` atualizam um banco criado com uma versão antiga do `schema.sql`. Elas **não apagam dados** e podem rodar mais de uma vez. Rode em ordem: **SQL Editor** → **New query** → cole o arquivo → **Run**. Se der erro no meio, o Supabase desfaz tudo.

| Migração | O que faz |
|---|---|
| `001_checkin.sql` | Check-in por QR Code: colunas `codigo_checkin` e `data_checkin` e a função `fazer_checkin` |
| `002_login_google.sql` | Login com Google: tabela `perfil_paciente` e a função `entrar_com_google` |
| `003_lista_espera.sql` | Lista de espera: tabela `lista_espera`, funções da fila e `agendar`/`cancelar_agendamento` usando a fila |
| `004_agendar_sem_atalho.sql` | `agendar` ignora o parâmetro antigo `p_recebeu_vaga`, que deixava furar a fila e o limite de vagas |
| `005_vaga_concorrencia_e_fila.sql` | `agendar` trava o serviço (duas pessoas não pegam a última vaga juntas); quem desiste da vaga ofertada passa a vaga para o próximo da fila |

> Rodar de novo o `schema.sql` inteiro também atualiza, mas **apaga e recria** todas as tabelas.

Com o `supabase.json` preenchido, os testes de integração conferem o check-in e a lista de espera no banco de verdade (só testam erros e não mudam nenhum dado):

```bash
flutter test test/supabase_checkin_integracao_test.dart test/supabase_lista_espera_integracao_test.dart
```

## 5. Login com Google

O paciente pode entrar com a conta Google (botão **"Entrar com Google"**, que só aparece com o `supabase.json`). Quem entra pelo Google é sempre **paciente**; prestadores entram com e-mail e senha.

O app abre a página do Google no navegador do celular e o Supabase devolve a pessoa ao app pelo endereço `vitta://login-callback`. Na primeira vez, a função `entrar_com_google()` cria o perfil na tabela `perfil_paciente`, com um número de usuário a partir de 500000.

**Configuração (uma vez por banco):**

1. **Banco:** `schema.sql` (ou a migração `002_login_google.sql`).
2. **Google Cloud** (https://console.cloud.google.com):
   1. Crie um projeto e preencha, em **Google Auth Platform → Branding**, o nome do app e o e-mail de suporte.
   2. Em **Audience**, escolha **External** e deixe em **Testing**. Em **Test users**, adicione os e-mails Google de quem vai testar.
   3. Em **Clients → Create client**, escolha **Web application** e, em **Authorized redirect URIs**, coloque `https://SEU-PROJETO.supabase.co/auth/v1/callback`.
   4. Guarde o **Client ID** e o **Client secret** (o *secret* não vai para o GitHub nem para o `supabase.json`).
3. **Supabase:**
   1. **Authentication → Sign In / Providers → Google**: ligue e cole o **Client ID** e o **Client secret**.
   2. **Authentication → URL Configuration → Redirect URLs**: adicione `vitta://login-callback`.

**Se der errado:** "Acesso bloqueado" no Google quer dizer que o e-mail não está em **Test users**. Outros erros aparecem em **Logs → Auth** no Supabase (por exemplo, `The provided client secret is invalid`).

## 6. Alertas com som e vibração

O canal **"Alertas de atendimento"** do Android toca o som do Vitta (`android/app/src/main/res/raw/alerta_vitta.wav`) e vibra.

| Quando | Quem recebe | Como chega |
|---|---|---|
| 48 h antes (confirmar presença), véspera, **1 hora antes** e **15 minutos antes** | Paciente | Lembrete agendado no próprio celular |
| O paciente toca em **"Cheguei à clínica"** | Prestadores do serviço | Supabase Realtime (Broadcast), canal `vitta-servico-<id do serviço>` |
| O prestador lê o QR (**check-in confirmado**), com o tempo de espera | Paciente | Supabase Realtime (Broadcast), canal `vitta-paciente-<id do usuário>` |

O Broadcast manda uma mensagem curta de um celular para o outro, sem gravar nada no banco: leva só o tipo e o número do agendamento, e quem recebe confere no banco se o atendimento é mesmo dele. Se não funcionar, confira em **Realtime → Settings** se o acesso público aos canais está permitido.

**Limites:** os alertas vindos do outro celular chegam com o app aberto ou em segundo plano há pouco tempo (com o app fechado seria preciso um serviço de push, como o Firebase). O lembrete de 15 minutos pode atrasar alguns minutos, porque o Android economiza bateria.

## 7. Limitações conhecidas

Este banco é de **demonstração acadêmica**: ele confere as regras de negócio, mas ainda não está pronto para dados reais de pacientes.

### Segurança: o banco não sabe quem está chamando

O login por e-mail e senha ainda fica no mock do app (só o login com Google usa o Supabase). Então o banco não sabe se quem chama uma função é a Maria, a Carla ou outra pessoa: o app manda o número do usuário, e o banco acredita.

A chave pública vai dentro do APK. Quem extrair a chave e chamar o Supabase direto, sem o app, consegue:
- **ler todos os agendamentos e a lista de espera** (a política de leitura é `using (true)`);
- **agir em nome de outra pessoa** (`agendar`, `cancelar_agendamento`, `confirmar_presenca`, `entrar_lista_espera`, `sair_lista_espera` aceitam o número de qualquer usuário ou agendamento);
- **agir como prestador** (`registrar_atendimento`, `abrir_horario`, `fechar_horario`, `oferecer_vaga_ao_primeiro`, `remover_da_lista_espera` e `fazer_checkin` não conferem se quem chama é o prestador do serviço).

**Pelo app, nada disso acontece:** as telas só mostram e só fazem o que o perfil logado pode.

**Como corrigir (próxima versão):**
1. Levar o login por e-mail e senha para o **Supabase Auth**, como já foi feito com o Google.
2. Nas funções, trocar o `p_id_usuario` que vem do app por `auth.uid()`; nas funções do prestador, conferir com `auth.uid()` se ele é o profissional do serviço.
3. Trocar as políticas `using (true)` de `agendamento` e `lista_espera` por "cada um vê só o que é seu" (paciente) ou "o que é do seu serviço" (prestador).
4. Tirar o `grant execute ... to anon` das funções que gravam, deixando só para `authenticated`.

### Outras limitações

- **Vagas por semestre:** a contagem (`vagas_ocupadas`) soma todos os agendamentos não cancelados, sem separar por semestre. Para corrigir, é preciso definir as datas de início e fim de cada semestre.
- **Cadastro de pacientes novos com o Supabase:** o cadastro por e-mail fica no mock, então a conta só existe naquele celular e some ao fechar o app.
- **Avisos:** ainda ficam no mock. Com o Supabase, quem recebe uma vaga não recebe o aviso dentro do app; ele vê a vaga ao abrir a lista de espera.
