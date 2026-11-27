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

> ⚠️ **Use um celular só.** Com o mock, cada celular tem os próprios dados em memória (e códigos de QR diferentes): o QR gerado num celular não existe no outro. Mostrar com dois celulares só vai dar certo quando o check-in estiver no Supabase (passo 4 da proposta), com um banco compartilhado.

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

Dá para juntar opções, por exemplo: `flutter run --release --dart-define=DEMO_CHECKIN=true --dart-define=LEMBRETE_TESTE=true`.

## 5. Com o Supabase

Com o `supabase.json`, o catálogo e os agendamentos vêm do banco real (veja `supabase/LEIA-ME.md`, inclusive o `select resetar_dados_demo();` antes de apresentar). **O check-in ainda não funciona com o Supabase** (os agendamentos do banco não têm o código do QR; é o passo 4 da proposta). Para mostrar o check-in, use o mock.
