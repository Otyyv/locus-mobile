# Vitta — como demonstrar o app

Roteiro para apresentar o app ao vivo, com os dados de exemplo (mock).

## 1. Antes da apresentação (no dia)

1. **Use o modo rápido (`--release`)**. No modo de desenvolvimento, o app demora para abrir num celular simples e o Android pode avisar "não está respondendo".
2. **Ligue o modo demonstração do check-in** (veja a seção 3):

   ```bash
   flutter run --release --dart-define=DEMO_CHECKIN=true
   ```

   Quem usa o Flutter 3.50 acrescenta `--android-skip-build-dependency-validation`.
   Para gerar um APK e instalar antes: `flutter build apk --release --dart-define=DEMO_CHECKIN=true`.
3. **Abra o app uma vez com internet**: na primeira vez ele baixa as fontes (Sora e Inter).
4. Brilho da tela alto, bateria carregada e "Não perturbe" ligado.
5. Tenha um **vídeo de plano B** gravado, caso algo falhe ao vivo.

> ⚠️ **Os dados de exemplo ficam só na memória.** Ao fechar o app, tudo volta ao início, e os códigos dos QR mudam. Não feche o app no meio da demonstração.

## 2. Contas

Digite o e-mail da conta (ex.: `maria@exemplo.com`) e a senha `123456`. A lista completa de e-mails está no `README.md`.

| Conta | Perfil | Bom para mostrar |
|---|---|---|
| Maria | Paciente | Agendar, confirmar presença (atendimento nas próximas 48h), cancelar, lista de espera (Limpeza de pele), avisos |
| João | Paciente | Check-in por QR Code (com o modo demonstração) |
| Carla | Prestadora de Psicoterapia individual | Agenda, marcar realizado/falta, horários, lista de espera (3 pessoas), oferecer vaga, tirar da fila |
| Lucas | Prestador de Fisioterapia ortopédica | Ler o QR do check-in do João |

## 3. Check-in por QR Code

Com `--dart-define=DEMO_CHECKIN=true`, o atendimento do **João** com o **Lucas** (Fisioterapia ortopédica) começa **15 minutos depois de o app abrir**. Sem a opção, nenhum paciente de demonstração tem atendimento na janela do check-in (de 1h antes até 30 min depois do início).

> ⏰ **O check-in vale até 45 minutos depois de abrir o app** (o atendimento começa em 15 min e o check-in fecha 30 min depois). Abra o app perto da hora de apresentar. Se passar do tempo, feche e abra de novo.

> ⚠️ **Use um celular só.** Com o mock, cada celular tem os próprios dados em memória (e códigos de QR diferentes): o QR gerado num celular não existe no outro. Para mostrar com dois celulares, use o Supabase (banco compartilhado): veja a seção 7 do `supabase/LEIA-ME.md`.

### Passo a passo (um celular e a tela do computador)

1. Entre como **João** → aba **Agendamentos** → no atendimento de **Fisioterapia ortopédica**, toque em **Fazer check-in**. Aparece o QR.
2. Tire um **print** do QR e mostre na **tela do computador** (ou do projetor).
3. No celular, vá em **Perfil → Sair** e entre como **Lucas**. Não feche o app: os dados continuam na memória.
4. **Agenda** → ícone de **QR** no topo → aponte a câmera para o QR na tela do computador.
5. Aparece em verde: **"João Pedro Oliveira chegou às HH:mm."**
6. Volte para a **Agenda** do Lucas: o cartão do João mostra **"Chegou às HH:mm"**, e o resumo do dia mostra **"1 chegou"**. Toque no cartão: o detalhe mostra a linha **"Check-in"**.
7. (Opcional) Saia e entre de novo como **João** → **Agendamentos**: o botão virou **"Check-in às HH:mm"**, e há um aviso novo em **Avisos**.

### Mostrando os erros (opcional)

- QR de qualquer outra coisa (de um site, de uma embalagem): **"QR Code inválido..."**
- Ler o QR do João de novo depois: **"... já tinha feito check-in às HH:mm."**
- Ler o QR do João logado como **Carla** (outro serviço): **"Este atendimento é de Fisioterapia ortopédica, não do seu serviço."**

## 4. Outras opções de demonstração

| Comando | O que faz |
|---|---|
| `--dart-define=DEMO_CHECKIN=true` | Atendimento do João com o Lucas daqui a 15 min (check-in ao vivo). |
| `--dart-define=SIMULAR_OFFLINE=true` | Simula a falta de internet no catálogo, nos agendamentos e nos avisos. Rode antes uma vez com conexão, para salvar as cópias. |
| `--dart-define=INATIVIDADE_MINUTOS=1` | Encerra a sessão após 1 minuto sem uso, em vez de 15. |
| `--dart-define=LEMBRETE_TESTE=true` | Agenda um lembrete de teste para 1 minuto depois de abrir a agenda. |
| `--dart-define=DEMO_ALERTAS=true` | Alertas com som e vibração num celular só: "Cheguei à clínica" a qualquer hora e check-in confirmado sozinho 10 s depois (seção 7 do `supabase/LEIA-ME.md`). |

Dá para juntar opções, por exemplo: `flutter run --release --dart-define=DEMO_CHECKIN=true --dart-define=LEMBRETE_TESTE=true`.

## 5. Com o Supabase

Com o `supabase.json`, o catálogo, os agendamentos e o check-in vêm do banco real (veja `supabase/LEIA-ME.md`, inclusive o `select resetar_dados_demo();` antes de apresentar).

**Para mostrar o check-in ao vivo, use o mock.** O `DEMO_CHECKIN` mexe só nos dados de exemplo: com o Supabase, o atendimento do João vem do banco, e para ele cair na janela do check-in alguém teria que rodar o comando SQL da seção 5 do `supabase/LEIA-ME.md` uns 15 minutos antes. Sugestão: apresente o app com o mock e mostre o Supabase no painel (tabelas, a coluna `codigo_checkin` e as funções com as regras).

## 6. Apresentação à noite (19h às 22h)

Testado às 19h e às 21h30, com o mock e o `DEMO_CHECKIN`: tudo funciona nos dois horários.

| O que mostrar | Com quem | À noite |
|---|---|---|
| Confirmar presença | Maria | ✅ Manicure de terça (dentro das 48h) |
| Cancelar | Maria | ✅ Limpeza dental da semana seguinte |
| Check-in por QR Code | João mostra, Lucas lê | ✅ Atendimento 15 min depois de abrir o app |
| Marcar realizado ou falta | Carla | ✅ À noite, os atendimentos de hoje já passaram: 3 esperando registro |
| Lista de espera e oferecer vaga | Carla | ✅ 3 pessoas na fila e horários livres nos próximos dias |

**O relógio do check-in começa quando o app abre** (o atendimento do João começa 15 min depois e o check-in fecha 30 min depois disso). Como o horário exato do grupo não é certo:

1. **Logo antes de começar**, feche o app por completo e abra de novo (os dados também voltam ao início).
2. Mostre o check-in nos **primeiros 30 a 40 minutos**.
3. Se passar do tempo, feche e abra o app de novo.

> Se o app ficar **15 minutos parado** (esperando a vez do grupo), ele pede o login de novo. Isso **não apaga** os dados; só **fechar o app** apaga.
