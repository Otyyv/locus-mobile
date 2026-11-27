-- =====================================================================
--  Migração 001: check-in por QR Code (Parte 4)
--
--  Para um banco que JÁ EXISTE (criado com o schema.sql antigo).
--  NÃO apaga nenhum dado: só acrescenta o que falta. Pode rodar mais de
--  uma vez sem problema.
--
--  Como usar: no painel do Supabase, abra "SQL Editor" → "New query",
--  cole este arquivo inteiro e clique em "Run".
--
--  Um banco NOVO não precisa disto: o schema.sql já tem tudo.
--  As funções abaixo são cópias exatas das do schema.sql (o teste
--  test/supabase_checkin_test.dart confere).
-- =====================================================================

-- Código aleatório que vai dentro do QR do check-in (Parte 4). Mesmo
-- alfabeto de lib/utils/checkin_qr.dart: letras e números sem os que se
-- confundem (0/O, 1/I/L). Usa os bytes aleatórios de gen_random_uuid(),
-- pulando os que guardam a versão do uuid.
create or replace function gerar_codigo_checkin() returns text
language plpgsql volatile as $$
declare
  alfabeto constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  bytes bytea := uuid_send(gen_random_uuid());
  posicao int;
  codigo text := '';
begin
  foreach posicao in array array[0, 1, 2, 3, 4, 5, 10, 11] loop
    codigo := codigo || substr(alfabeto, get_byte(bytes, posicao) % length(alfabeto) + 1, 1);
  end loop;
  return codigo;
end $$;

-- Colunas novas. Os agendamentos que já existem ganham um código agora.
alter table agendamento add column if not exists codigo_checkin text;
update agendamento set codigo_checkin = gerar_codigo_checkin() where codigo_checkin is null;
alter table agendamento
  alter column codigo_checkin set default gerar_codigo_checkin(),
  alter column codigo_checkin set not null;
alter table agendamento add column if not exists data_checkin timestamp;

-- Check-in por QR Code (Parte 4): o prestador do serviço leu o QR do
-- paciente. Mesmas regras e mensagens do MockCheckinRepository e de
-- RegrasNegocio.podeFazerCheckin (de 1 hora antes até 30 minutos depois).
-- Devolve true se o check-in já tinha sido feito (a hora continua a primeira).
create or replace function fazer_checkin(
  p_id_instituicao_servico int,
  p_id_agendamento bigint,
  p_codigo text
) returns boolean
language plpgsql security definer set search_path = public as $$
declare
  v_a agendamento;
  v_oferta int;
  v_servico text;
  v_inicio timestamp;
  v_abertura timestamp;
  v_agora timestamp := agora_recife();
begin
  select * into v_a from agendamento where id_agendamento = p_id_agendamento for update;
  -- Mesma mensagem para "não existe" e "código errado": não dá pistas.
  if not found or v_a.codigo_checkin is distinct from p_codigo then
    raise exception 'QR Code inválido. Peça para o paciente abrir o QR pelo app.';
  end if;

  -- Regra: só o prestador do serviço do atendimento faz o check-in.
  select sh.id_instituicao_servico, s.nome into v_oferta, v_servico
  from servico_horario sh
  join instituicao_servico o using (id_instituicao_servico)
  join servico s using (id_servico)
  where sh.id_servico_horario = v_a.id_servico_horario;
  if v_oferta <> p_id_instituicao_servico then
    raise exception 'Este atendimento é de %, não do seu serviço.', v_servico;
  end if;

  -- Já tinha feito: não é erro.
  if v_a.data_checkin is not null then
    return true;
  end if;

  -- Regra: atendimento ativo e dentro da janela.
  if v_a.status not in ('agendado','confirmado') then
    raise exception 'Este atendimento está como "%".',
      case v_a.status
        when 'cancelado' then 'Cancelado'
        when 'realizado' then 'Realizado'
        when 'falta' then 'Falta'
        else v_a.status
      end;
  end if;
  v_inicio := inicio_do_horario(v_a.id_servico_horario);
  v_abertura := v_inicio - interval '1 hour';
  if v_agora < v_abertura then
    raise exception 'O check-in abre às % de %.',
      to_char(v_abertura, 'HH24:MI'), to_char(v_abertura, 'DD/MM');
  end if;
  if v_agora > v_inicio + interval '30 minutes' then
    raise exception 'O prazo do check-in deste atendimento já passou.';
  end if;

  update agendamento set data_checkin = v_agora where id_agendamento = p_id_agendamento;
  return false;
end $$;

-- Permissões: o app (chave pública) só pode chamar o fazer_checkin. O
-- gerador do código é usado só pelo próprio banco.
revoke execute on function gerar_codigo_checkin() from public, anon, authenticated;
revoke execute on function fazer_checkin(int, bigint, text) from public;
grant execute on function fazer_checkin(int, bigint, text) to anon, authenticated;

-- Conferência: deve mostrar quantos agendamentos existem e que todos têm código.
select count(*) as agendamentos, count(codigo_checkin) as com_codigo from agendamento;
