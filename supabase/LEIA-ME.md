# Locus com banco real (Supabase)

Montagem para a **apresentação**: o app Android passa a ler e gravar num banco de verdade. O backend oficial continua com o time de web (Spring Boot).

## O que vai para o Supabase

| No Supabase | Continua no mock do app |
|---|---|
| Instituição, serviços, profissionais, horários e **agendamentos** | Login, lista de espera e avisos |

- **Regras de negócio:** ficam em funções do banco, em `schema.sql`. São as mesmas do app: 24h para cancelar, 48h para confirmar, vagas por semestre e 1 agendamento por horário.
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

## Para regenerar o seed

Rode isto se os dados de exemplo (`lib/data/dados_exemplo.dart`) mudarem:

```bash
dart run tool/gerar_seed_supabase.dart
```
