# Locus com banco real (Supabase) e versão web

Montagem só para a **apresentação**. O backend oficial continua com o time de web (Spring Boot).

## O que vai para o Supabase

| No Supabase | Continua no mock do app |
|---|---|
| Instituição, serviços, profissionais, horários e **agendamentos** | Login, lista de espera e avisos |

- **Regras de negócio:** ficam em funções do banco, em `schema.sql`. São as mesmas do app: 24h para cancelar, 48h para confirmar, vagas por semestre e 1 agendamento por horário.
- **Chave do app:** o app usa a chave **pública** do Supabase. Com ela, só dá para **ler** as tabelas; escrever, só pelas funções. Ninguém consegue apagar dados pelo navegador.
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
3. Rode o app:
   ```bash
   flutter run --dart-define-from-file=supabase.json
   ```

## 3. Versão web

- **Testar no computador:**
  ```bash
  flutter run -d chrome --dart-define-from-file=supabase.json
  ```
- **Gerar a versão para publicar:**
  ```bash
  flutter build web --release --dart-define-from-file=supabase.json
  ```
  O site fica na pasta `build/web`.
- **Publicar no Netlify:** entre em https://app.netlify.com/drop e arraste a pasta `build/web`. O Netlify devolve um link público.

No computador, o app aparece com a largura de um celular, centralizado. Na versão web não aparecem a digital, os lembretes e o "Adicionar ao calendário", que só existem no celular.

## 4. Antes de apresentar

As datas dos horários são relativas ao dia em que os dados foram carregados. No dia da apresentação, rode no **SQL Editor**:

```sql
select resetar_dados_demo();
```

Isso apaga os agendamentos de teste e recria os horários a partir de hoje. Os dados ficam iguais aos que o app gera sozinho, para o login, a lista de espera e os avisos (que estão no mock) continuarem coerentes.

**Para demonstrar:** faça um agendamento no app e mostre a linha nova aparecendo na tabela `agendamento` do Supabase.

## Para regenerar o seed

Rode isto se os dados de exemplo (`lib/data/dados_exemplo.dart`) mudarem:

```bash
dart run tool/gerar_seed_supabase.dart
```
