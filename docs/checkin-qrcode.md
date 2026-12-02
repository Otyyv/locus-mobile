# Check-in por QR Code

## 1. O problema

Quando o paciente chega na clínica, alguém precisa conferir o nome numa lista e avisar o prestador. Também não fica registrado **a que horas** o paciente chegou: o app só sabia se o atendimento foi "realizado" ou se houve "falta", e isso só é marcado depois.

O check-in por QR Code resolve as duas coisas:

- **Chegada em um toque:** o paciente mostra o QR, o prestador aponta a câmera e pronto.
- **Registro da chegada:** fica salvo o horário em que o paciente chegou, o que ajuda a diferenciar "faltou" de "chegou atrasado".
- **Recurso do celular:** usa a câmera e acompanha o paciente até a clínica, algo que um site não faz.

## 2. Como funciona

**O paciente mostra o QR e o prestador lê.**

1. No dia do atendimento, o paciente abre **Meus agendamentos** e toca em **"Fazer check-in"**. Aparece um **QR Code** na tela.
2. O prestador abre a **Agenda** e toca no ícone de **QR Code**. A câmera abre.
3. O prestador aponta para o celular do paciente. O app confere o código e mostra, por exemplo: **"Maria Souza chegou às 09:52."**
4. Na agenda do prestador, o atendimento ganha a etiqueta **"Chegou às..."**.
5. Depois do horário, o prestador continua marcando **"Realizado"** ou **"Falta"**.

### Por que não o contrário (QR fixo na recepção e o paciente lê)?

| | Paciente mostra, prestador lê (**escolhido**) | QR na recepção, paciente lê |
|---|---|---|
| Quem precisa de câmera | Só o prestador | Todo paciente |
| Dá para "fazer check-in de casa"? | Não, o prestador precisa estar vendo | Sim, basta ter uma foto do QR |
| Quem controla | A clínica | O paciente |

A segurança pesa mais: com o QR na recepção, uma foto do QR enviada pelo WhatsApp já bastaria para "chegar" sem estar lá.

## 3. Regras

Ficam em `lib/utils/regras_negocio.dart` (`podeFazerCheckin`) e na função `fazer_checkin` do `supabase/schema.sql`, com testes que conferem se as duas são iguais:

- **Janela do check-in:** de **1 hora antes** até **30 minutos depois** do início do atendimento (constantes `checkinAbreAntes` e `checkinFechaDepois`).
- Só para atendimentos **ativos** (agendado ou confirmado).
- **Um check-in por atendimento:** ler o mesmo QR de novo só mostra a hora da primeira leitura.
- **Só o prestador do serviço** registra o check-in. Um QR de outro serviço é recusado com uma mensagem clara.
- O check-in **não** marca "realizado" sozinho: realizado e falta continuam sendo marcados pelo prestador depois do início.

## 4. O que vai dentro do QR

```
locus:checkin:<id_agendamento>:<codigo>
```

- `codigo` tem 8 letras e números sorteados quando o agendamento é criado, sem os que se confundem (0/O, 1/I/L). Sem ele, alguém poderia "adivinhar" o QR de outra pessoa trocando só o número do agendamento.
- Nenhum dado pessoal (nome, telefone) vai no QR.
- Montagem e leitura do texto: `lib/utils/checkin_qr.dart`.

### Campos no banco

| Tabela | Campo | Para que |
|---|---|---|
| `agendamento` | `codigo_checkin` | O código sorteado do QR |
| `agendamento` | `data_checkin` | Data e hora em que o paciente chegou (vazio = ainda não chegou) |

## 5. Pacotes

| Pacote | Para que serve |
|---|---|
| [`qr_flutter`](https://pub.dev/packages/qr_flutter) | **Desenhar** o QR Code na tela do paciente (não usa câmera nem internet) |
| [`mobile_scanner`](https://pub.dev/packages/mobile_scanner) | **Ler** o QR com a câmera do prestador (usa o leitor de códigos do Google, ML Kit). A permissão de câmera vem no próprio pacote |

## 6. Onde está no código

| O quê | Arquivo |
|---|---|
| Regra da janela | `lib/utils/regras_negocio.dart` |
| Texto do QR | `lib/utils/checkin_qr.dart` |
| QR do paciente | `lib/screens/paciente/checkin_qr_sheet.dart` |
| Leitura pelo prestador | `lib/screens/prestador/ler_checkin_screen.dart` |
| Repositório (mock e Supabase) | `lib/repositories/checkin_repository.dart`, `mock/mock_checkin_repository.dart`, `supabase/supabase_checkin_repository.dart` |
| Função do banco | `fazer_checkin` em `supabase/schema.sql` |
| Testes | `test/checkin_test.dart`, `test/checkin_paciente_test.dart`, `test/telas_prestador_test.dart`, `test/supabase_checkin_test.dart` |

## 7. Fora do escopo

- **Aviso de chegada por localização** (o app avisa sozinho quando o paciente chega perto): fica para uma próxima versão.
- **Check-in sem internet** com o Supabase: quem precisa de internet é o celular do prestador.
