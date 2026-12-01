# Vitta com banco real (Supabase)

O app Android lê e grava num banco de verdade, no Supabase. É o banco do projeto: não haverá integração com a API Spring Boot do time de web.

## O que vai para o Supabase

| No Supabase | Continua no mock do app |
|---|---|
| Instituição, serviços, profissionais, horários, **agendamentos**, **check-in por QR Code** e **lista de espera** | Login por e-mail e avisos |

- **Regras de negócio:** ficam em funções do banco, em `schema.sql`. São as mesmas do app: 24h para cancelar, 48h para confirmar, vagas por semestre, 1 agendamento por horário, a janela do check-in (de 1h antes até 30 min depois do início) e a lista de espera (cancelar oferece a vaga ao 1º da fila). O `test/supabase_checkin_test.dart` e o `test/supabase_lista_espera_test.dart` conferem se as regras são iguais no banco e no app.
- **Chave do app:** o app usa a chave **pública** do Supabase. Com ela, só dá para **ler** as tabelas; escrever, só pelas funções. As funções conferem as regras, mas **não conferem quem está chamando**: veja a seção 8, "Limitações conhecidas".
- **Ligar ou desligar:** sem o arquivo `supabase.json`, o app roda normalmente com o mock.

## 1. Criar o banco (uma vez)

1. Entre em https://supabase.com e crie um projeto. A região "South America (São Paulo)" é a mais próxima.
2. No painel, abra **SQL Editor** → **New query**, cole o conteúdo de `supabase/schema.sql` e clique em **Run**.
3. Abra outra query, cole `supabase/seed.sql` e clique em **Run**. Isso carrega os mesmos dados de exemplo do app.
4. Em **Table Editor**, confira as tabelas `servico`, `servico_horario` e `agendamento`.

## 2. Ligar o app ao banco

1. No painel, vá em **Project Settings → API Keys** e copie:
   - a **Project URL**, algo como `https://xxxx.supabase.co`;
   - a **chave pública**: a *publishable key* (`sb_publishable_...`) ou, nos projetos antigos, a *anon key*.

   **Nunca** use a *secret* nem a *service_role*.
2. Na raiz do projeto, copie `supabase.example.json` para `supabase.json` e preencha os dois valores. O `supabase.json` não vai para o GitHub.
3. Rode o app no celular:
   ```bash
   flutter run --dart-define-from-file=supabase.json
   ```
   Para gerar um APK de instalação:
   ```bash
   flutter build apk --release --dart-define-from-file=supabase.json
   ```

## 3. Antes de apresentar

As datas dos horários são relativas ao dia em que os dados foram carregados. No dia da apresentação, rode no **SQL Editor**:

```sql
select resetar_dados_demo();
```

Isso apaga os agendamentos de teste e recria os horários a partir de hoje. Os dados ficam iguais aos que o app gera sozinho, para o login, a lista de espera e os avisos (que estão no mock) continuarem coerentes.

**Para demonstrar:** faça um agendamento no celular e mostre a linha nova aparecendo na tabela `agendamento` do Supabase.

## 4. Atualizar um banco que já existe

Use as **migrações** da pasta `supabase/migracoes/`, em ordem. Elas **só acrescentam** o que falta e **não apagam nenhum dado**; podem rodar mais de uma vez.

| Migração | O que faz | No banco do grupo |
|---|---|---|
| `001_checkin.sql` | Check-in por QR Code: colunas `codigo_checkin` e `data_checkin` e a função `fazer_checkin` | ✅ Rodada em 27/11/2026 (129 agendamentos ganharam código) |
| `002_login_google.sql` | Login com Google: tabela `perfil_paciente` e a função `entrar_com_google` | ✅ Rodada em 27/11/2026 |
| `003_lista_espera.sql` | Lista de espera: tabela `lista_espera`, funções da fila e `agendar`/`cancelar_agendamento` usando a fila | ✅ Rodada em 29/11/2026 (fila vazia até rodar o `seed.sql` de novo) |
| `004_agendar_sem_atalho.sql` | Correção: `agendar` passa a ignorar o parâmetro antigo `p_recebeu_vaga`, que deixava furar a fila e o limite de vagas | ⏳ **Falta rodar** no banco do grupo |
| `005_vaga_concorrencia_e_fila.sql` | Correções: `agendar` trava o serviço (duas pessoas não pegam a última vaga juntas); quem desiste da vaga ofertada passa a vaga para o próximo da fila | ⏳ **Falta rodar** no banco do grupo (depois da 004) |

Para rodar: **SQL Editor** → **New query** → cole o arquivo inteiro → **Run**. A última linha mostra uma conferência. Se der erro no meio, o Supabase desfaz tudo (nada fica pela metade).

> Depois da 003, a fila começa **vazia**. Para ela ganhar as pessoas dos dados de exemplo, rode o `seed.sql` de novo (seção 1, passo 3). **Atenção:** isso recria os dados de demonstração e apaga os agendamentos de teste.

> Rodar de novo o `schema.sql` inteiro também atualiza, mas **apaga e recria** todas as tabelas. Só faça isso num banco de testes.

Com o `supabase.json` preenchido, os testes de integração conferem o check-in e a lista de espera no banco de verdade (só testam erros; não mudam nenhum dado). O da lista de espera é pulado enquanto a migração 003 não rodar.

```bash
flutter test test/supabase_checkin_integracao_test.dart test/supabase_lista_espera_integracao_test.dart
```

## 5. Testar o check-in por QR Code

Todo agendamento ganha um código de QR sozinho (coluna `codigo_checkin`). Para conferir:

```sql
select id_agendamento, id_usuario, codigo_checkin, data_checkin from agendamento limit 5;
```

O modo `DEMO_CHECKIN` do app mexe só nos dados de exemplo (mock). **Com o Supabase**, use este comando para colocar o atendimento do **João** (paciente) com o **Lucas** (Fisioterapia ortopédica) para começar **daqui a 15 minutos**, dentro da janela do check-in:

```sql
-- Só para testar: cria um horário daqui a 15 min e muda o atendimento ativo
-- do João (id_usuario 2) na Fisioterapia ortopédica (13) para ele.
with novo as (
  insert into horario_disponivel (id_horario, data, hora_inicio, hora_fim)
  select (select max(id_horario) + 1 from horario_disponivel),
         (agora_recife() + interval '15 minutes')::date,
         date_trunc('minute', agora_recife() + interval '15 minutes')::time,
         date_trunc('minute', agora_recife() + interval '75 minutes')::time
  returning id_horario
)
update servico_horario sh
   set id_horario = (select id_horario from novo)
  from agendamento a
 where a.id_servico_horario = sh.id_servico_horario
   and a.id_usuario = 2
   and a.status in ('agendado', 'confirmado')
   and sh.id_instituicao_servico = 13;
```

Depois, no app com o `supabase.json`, siga o roteiro de `docs/DEMONSTRACAO.md` (João mostra o QR, Lucas lê). Para conferir no banco:

```sql
select id_agendamento, data_checkin from agendamento where id_usuario = 2 and data_checkin is not null;
```

Para voltar os dados ao normal: `select resetar_dados_demo();`.

## 6. Login com Google

O paciente pode entrar com a conta Google (botão **"Entrar com Google"** na tela de login). O botão só aparece com o `supabase.json`. Quem entra pelo Google é sempre **paciente**; prestadores continuam com e-mail e senha.

Como funciona: o app abre a página do Google no navegador do celular; depois de escolher a conta, o Supabase devolve a pessoa ao app pelo endereço `vitta://login-callback`. Na primeira vez, a função `entrar_com_google()` cria o perfil do paciente na tabela `perfil_paciente`, com o nome e o e-mail da conta Google e um número de usuário a partir de 500000.

**Configuração (uma vez por banco):**

1. **Banco:** rode a migração `002_login_google.sql` (seção 4).
2. **Google Cloud** (https://console.cloud.google.com), com uma conta Google do grupo:
   1. Crie um projeto (ex.: `Vitta`).
   2. Em **Google Auth Platform → Branding**, preencha o nome do app (`Vitta`) e o e-mail de suporte.
   3. Em **Audience**, escolha **External** e deixe em **Testing**. Em **Test users**, adicione os e-mails Google de quem vai testar (só eles conseguem entrar enquanto o app estiver em teste).
   4. Em **Clients → Create client**, escolha **Web application** e, em **Authorized redirect URIs**, coloque `https://SEU-PROJETO.supabase.co/auth/v1/callback` (a mesma URL do `supabase.json`, com `/auth/v1/callback` no fim).
   5. Guarde o **Client ID** e o **Client secret**. O *secret* é segredo: não vai para o GitHub nem para o `supabase.json`.
3. **Supabase:**
   1. **Authentication → Sign In / Providers → Google**: ligue, cole o **Client ID** e o **Client secret** e salve.
   2. **Authentication → URL Configuration → Redirect URLs**: adicione `vitta://login-callback`.
4. Rode o app com `flutter run --dart-define-from-file=supabase.json` e toque em **Entrar com Google**.

> ✅ **No banco do grupo, já está tudo configurado** (testado no celular em 27/11/2026). Projeto do Google Cloud: `Vitta`. Para alguém novo conseguir entrar, adicione o Gmail dele em **Audience → Test users**.

**Se der errado:**

- **O app mostra "Não foi possível entrar com o Google":** abra **Logs → Auth** no Supabase. A mensagem `The provided client secret is invalid` quer dizer que o *secret* colado no Supabase não bate com o do Google. Gere outro em **Clients → (o cliente) → Add secret** e cole de novo. Um *secret* novo pode levar alguns minutos para valer.
- **O Google mostra "Acesso bloqueado":** o e-mail não está em **Test users**.
- A tela do Google mostra o endereço do Supabase (`...supabase.co`) em vez de "Vitta". Trocar isso exige um domínio próprio no Supabase (plano pago).

**Limites desta versão:** o perfil do Google fica no banco, mas os avisos continuam no mock (como para os outros usuários). Editar perfil e trocar senha valem só para contas com e-mail e senha.

## 7. Alertas com som e vibração

O canal **"Alertas de atendimento"** do Android toca o som do Vitta (`android/app/src/main/res/raw/alerta_vitta.wav`) e vibra duas vezes.

| Quando | Quem recebe | Como chega |
|---|---|---|
| 48 h antes (confirmar presença), 24 h antes (véspera), **1 hora antes** e **15 minutos antes** | Paciente | Lembrete agendado no próprio celular, a partir dos agendamentos do Supabase |
| O paciente toca em **"Cheguei à clínica"** | Prestadores do serviço | Supabase Realtime (Broadcast), canal `vitta-servico-<id do serviço>` |
| O prestador lê o QR (**check-in confirmado**, gravado pela função `fazer_checkin`), com o tempo de espera | Paciente | Supabase Realtime (Broadcast), canal `vitta-paciente-<id do usuário>` |

**Não precisa de migração.** O Broadcast manda uma mensagem curta de um celular para o outro, sem gravar nada no banco. A mensagem leva só o tipo e o número do agendamento; quem recebe busca o atendimento no banco e confere se é mesmo dele. Se não funcionar, confira em **Realtime → Settings** se o acesso público aos canais está permitido.

**Testar com dois celulares** (os dois com o `supabase.json`; atendimento dentro da janela do check-in, veja a seção 5):
1. Celular A entra como paciente (João), celular B como o prestador do serviço (Lucas).
2. O paciente toca em **Cheguei à clínica** → o celular B toca e vibra ("Paciente chegou").
3. O prestador lê o QR → o celular A toca e mostra quanto falta para o atendimento.

**Testar com um celular só** (modo demonstração): o botão **"Cheguei à clínica"** aparece no **próximo atendimento a qualquer hora**, o alerta do prestador toca no mesmo celular e, 10 s depois, o de check-in confirmado. Não depende dos horários do banco nem da internet; se o atendimento estiver no horário do check-in, o check-in também é gravado no Supabase.

```powershell
flutter run --dart-define-from-file=supabase.json --dart-define=DEMO_ALERTAS=true
```

**Limites:** os alertas vindos do outro celular chegam com o app aberto ou em segundo plano há pouco tempo (com o app fechado seria preciso o Firebase). A hora do "Cheguei" fica só no celular do paciente. O lembrete de 15 minutos pode atrasar alguns minutos (o Android economiza bateria).

## 8. Limitações conhecidas

Este banco é de **demonstração acadêmica**. Ele confere as regras de negócio, mas ainda não está pronto para dados reais de pacientes. As limitações abaixo foram encontradas na revisão do código e ficam registradas aqui.

### Segurança: o banco não sabe quem está chamando

**O motivo:** o login por e-mail e senha ainda fica no mock do app (só o login com Google usa o Supabase). Então o banco não tem como saber se quem chama uma função é a Maria, a Carla ou outra pessoa. O app manda o número do usuário, e o banco acredita.

**O que isso permite:** a chave pública vai dentro do APK. Quem extrair a chave do APK e chamar o Supabase direto, sem o app, consegue:
- **ler todos os agendamentos e a lista de espera:** a política de leitura é `using (true)`, o que inclui o código do check-in, as observações e o número de cada paciente;
- **agir em nome de outra pessoa:** as funções `agendar`, `cancelar_agendamento`, `confirmar_presenca`, `sair_lista_espera` e `entrar_lista_espera` aceitam o número de qualquer usuário ou agendamento;
- **agir como prestador:** `registrar_atendimento`, `abrir_horario`, `fechar_horario`, `oferecer_vaga_ao_primeiro`, `remover_da_lista_espera` e `fazer_checkin` não conferem se quem chama é mesmo o prestador do serviço.

**Pelo app, nada disso acontece:** as telas só mostram e só fazem o que o perfil logado pode.

**Como corrigir (próxima versão):**
1. Levar o login por e-mail e senha para o **Supabase Auth**, como já foi feito com o Google (`perfil_paciente`, migração 002).
2. Nas funções, trocar o `p_id_usuario` que vem do app por `auth.uid()`, que o próprio Supabase garante. Nas funções do prestador, conferir com `auth.uid()` se ele é o profissional do serviço.
3. Trocar as políticas `using (true)` de `agendamento` e `lista_espera` por "cada um vê só o que é seu" (paciente) ou "o que é do seu serviço" (prestador).
4. Tirar o `grant execute ... to anon` das funções que gravam, deixando só para `authenticated`.

### Outras limitações

- **Vagas por semestre:** a contagem (`vagas_ocupadas`) soma todos os agendamentos não cancelados, sem separar por semestre. Na demonstração não faz diferença, porque o seed recria os dados. Para corrigir, o grupo precisa definir as datas de início e fim de cada semestre (o calendário acadêmico da UNIT não segue janeiro/julho).
- **Cadastro de pacientes novos com o Supabase:** o cadastro por e-mail fica no mock, então a conta só existe naquele celular e some ao fechar o app. O número do paciente é sorteado, para não repetir entre celulares.
- **Aviso da vaga passada adiante:** quando alguém desiste da vaga ofertada, o banco passa a vaga para o próximo (migração 005), mas com o Supabase o próximo não recebe o aviso dentro do app, porque os avisos ainda ficam no mock. Ele vê a vaga ao abrir a lista de espera.

## Para regenerar o seed

Rode isto se os dados de exemplo (`lib/data/dados_exemplo.dart`) mudarem:

```bash
dart run tool/gerar_seed_supabase.dart
```
