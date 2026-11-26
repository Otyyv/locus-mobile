# Proposta: check-in por QR Code

> **Situação:** aprovada pelo grupo (PR #24). **Passos 1, 2 e 3 feitos**: regras, campos e mock (`test/checkin_test.dart`), a tela de leitura do prestador com o `mobile_scanner` (`test/telas_prestador_test.dart`) e o QR do paciente com o `qr_flutter` (`test/checkin_paciente_test.dart`). Já funciona de ponta a ponta com o mock. Falta o passo 4 (Supabase).
> **Parte responsável:** Parte 4 (prestador), com pedaços nas Partes 1 e 3 (veja "Quem mexe em quê").

## 1. O problema

Hoje, quando o paciente chega na clínica, alguém precisa conferir o nome numa lista e avisar o prestador. Também não fica registrado **a que horas** o paciente chegou: o app só sabe se o atendimento foi "realizado" ou se houve "falta", e isso só é marcado depois.

O check-in por QR Code resolve as duas coisas:

- **Chegada em um toque:** o paciente mostra o QR, o prestador aponta a câmera e pronto.
- **Registro da chegada:** fica salvo o horário em que o paciente chegou. Isso ajuda a diferenciar "faltou" de "chegou atrasado".
- **Reforça o argumento do app:** é algo que o celular faz e o site não faz (usa a câmera e acompanha o paciente até a clínica).

## 2. Como funciona (fluxo proposto)

**O paciente mostra o QR e o prestador lê.**

1. No dia do atendimento, o paciente abre **Meus agendamentos** e toca em **"Fazer check-in"**. Aparece um **QR Code** na tela.
2. O prestador abre a **Agenda** e toca em **"Ler QR Code"**. A câmera abre.
3. O prestador aponta para o celular do paciente. O app confere o código e mostra: **"Maria Souza chegou (09:52)"**.
4. Na agenda do prestador, o atendimento ganha a etiqueta **"Chegou"**.
5. Depois do horário, o prestador continua marcando **"Realizado"** ou **"Falta"**, como já faz hoje. A diferença é que agora ele sabe quem chegou.

### Por que não o contrário (QR fixo na recepção e o paciente lê)?

| | Paciente mostra, prestador lê (**proposto**) | QR na recepção, paciente lê |
|---|---|---|
| Quem precisa de câmera | Só o prestador | Todo paciente |
| Dá para "fazer check-in de casa"? | Não, o prestador precisa estar vendo | Sim, basta ter uma foto do QR |
| Pacotes novos | 2 (gerar e ler) | 1 (ler) |
| Quem controla | A clínica | O paciente |

A segurança pesa mais: com o QR na recepção, uma foto do QR enviada pelo WhatsApp já bastaria para "chegar" sem estar lá.

## 3. Regras propostas

Seguindo o padrão do projeto, ficariam em `lib/utils/regras_negocio.dart` (com testes) e numa função do `supabase/schema.sql`:

- **Janela do check-in:** de **1 hora antes** até **30 minutos depois** do início do atendimento. (Valores para o grupo decidir. Ficariam numa constante, como as 24h e 48h.)
- Só para atendimentos **ativos** (agendado ou confirmado).
- **Um check-in por atendimento:** ler o mesmo QR de novo só mostra "já fez check-in às 09:52".
- **Só o prestador do serviço** registra o check-in. Um QR de outro serviço é recusado com uma mensagem clara.
- O check-in **não** marca "realizado" sozinho: a regra atual (realizado/falta só depois do início) continua igual.

## 4. O que vai dentro do QR

Um texto curto, por exemplo:

```
locus:checkin:<id_agendamento>:<codigo>
```

- `codigo` é um código aleatório criado junto com o agendamento. Sem ele, alguém poderia "adivinhar" o QR de outra pessoa trocando só o número do agendamento.
- Nenhum dado pessoal (nome, telefone) vai no QR.

### Campos novos no banco

Seguindo a regra do projeto, entram no código com `// proposta: ainda não está no banco`:

| Tabela | Campo | Para que |
|---|---|---|
| `agendamento` | `codigo_checkin` | O código aleatório do QR. |
| `agendamento` | `data_checkin` | Data e hora em que o paciente chegou (vazio = ainda não chegou). |

## 5. Pacotes novos (precisam de aprovação)

Versões conferidas com `flutter pub add --dry-run` em 21/11/2026, compatíveis com o projeto:

| Pacote | Versão | Para que serve | Observações |
|---|---|---|---|
| [`qr_flutter`](https://pub.dev/packages/qr_flutter) | 4.1.0 | **Desenhar** o QR Code na tela do paciente. | Só desenha, não usa câmera nem internet. |
| [`mobile_scanner`](https://pub.dev/packages/mobile_scanner) | 7.5.0 | **Ler** o QR com a câmera do prestador. | Usa a câmera e o leitor de códigos do Google (ML Kit), o que deixa o app um pouco maior. Precisa da permissão de câmera no Android. |

O `image_picker`, que já foi aprovado, usa a câmera para **tirar fotos**, mas não lê QR Code. Por isso não dá para reaproveitá-lo.

## 6. Quem mexe em quê

| Parte | O que muda |
|---|---|
| **Parte 4** (dona da proposta) | Tela de leitura do QR (prestador), botão "Ler QR Code" na Agenda, etiqueta "Chegou", método no repositório e no mock, dados de exemplo e testes. |
| **Parte 3** | Botão "Fazer check-in" em **Meus agendamentos** (o QR abre num painel por cima da tela, sem rota nova); regra `podeFazerCheckin` em `regras_negocio.dart`; campos novos em `agendamento`. |
| **Parte 1** | A rota nova da tela de leitura e o `CheckinRepository` no `main.dart`. A permissão de câmera **não** precisou: o `mobile_scanner` já traz no manifesto dele. |
| **Supabase** | Colunas novas e a função `fazer_checkin` no `schema.sql`, com as mesmas regras; regenerar o seed. |

## 7. Plano em passos pequenos

Cada passo vira um pull request pequeno, para facilitar a revisão:

1. **Regras e testes** (Partes 3 e 4): `podeFazerCheckin`, campos novos com `// proposta`, método `fazerCheckin` na interface e no mock. Ainda sem tela e sem pacote novo.
2. **QR do paciente** (Parte 3): instalar o `qr_flutter` e criar a tela com o QR.
3. **Leitura pelo prestador** (Partes 4 e 1): instalar o `mobile_scanner`, permissão de câmera, rota, tela de leitura e etiqueta "Chegou" na agenda.
4. **Supabase**: colunas, função `fazer_checkin` e seed.
5. **Apresentação**: novo print para o Figma e um slide no Pitch.

O passo 1 já pode começar logo que o grupo aprovar a ideia, porque não precisa de pacote novo.

## 8. Fora desta proposta

- **Aviso de chegada por localização** (o app avisa sozinho quando o paciente chega perto): é outra funcionalidade das "próximas versões".
- **Check-in sem internet:** fica para depois. Com o QR, quem precisa de internet é o celular do prestador.

## 9. Perguntas para o grupo

1. Aprovam o fluxo **"paciente mostra, prestador lê"**?
2. Aprovam os pacotes `qr_flutter` e `mobile_scanner`?
3. A janela de **1 hora antes até 30 minutos depois** está boa?
4. A Parte 3 topa fazer a tela do QR do paciente, ou prefere que a Parte 4 faça com a revisão dela?
5. Quem cuida das mudanças no Supabase: a Parte 4 ou o colega que montou o banco?
