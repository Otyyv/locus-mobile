# Vitta com banco real (Supabase)

O app Android lê e grava num banco de verdade, no Supabase. É o banco do projeto: não haverá integração com a API Spring Boot do time de web.

## O que vai para o Supabase

| No Supabase | Continua no mock do app |
|---|---|
| Instituição, serviços, profissionais, horários, **agendamentos** e **check-in por QR Code** | Login, lista de espera e avisos |

- **Regras de negócio:** ficam em funções do banco, em `schema.sql`. São as mesmas do app: 24h para cancelar, 48h para confirmar, vagas por semestre, 1 agendamento por horário e a janela do check-in (de 1h antes até 30 min depois do início). O `test/supabase_checkin_test.dart` confere se as regras do check-in são iguais no banco e no app.
- **Chave do app:** o app usa a chave **pública** do Supabase. Com ela, só dá para **ler** as tabelas; escrever, só pelas funções.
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

Para rodar: **SQL Editor** → **New query** → cole o arquivo inteiro → **Run**. A última linha mostra uma conferência.

> Rodar de novo o `schema.sql` inteiro também atualiza, mas **apaga e recria** todas as tabelas. Só faça isso num banco de testes.

Com o `supabase.json` preenchido, o `test/supabase_checkin_integracao_test.dart` confere o check-in no banco de verdade (só lê; não muda nenhum dado):

```bash
flutter test test/supabase_checkin_integracao_test.dart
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

## Para regenerar o seed

Rode isto se os dados de exemplo (`lib/data/dados_exemplo.dart`) mudarem:

```bash
dart run tool/gerar_seed_supabase.dart
```
