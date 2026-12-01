-- =====================================================================
--  Migração 005: corrida pela última vaga e vaga ofertada parada
--
--  Para um banco que JÁ EXISTE (depois da migração 004).
--  Não apaga nenhum dado: só troca 3 funções. Pode rodar mais de uma vez.
--
--  O que corrige:
--  1. agendar: trava o serviço no começo. Antes, duas pessoas agendando
--     horários diferentes do mesmo serviço no mesmo instante podiam
--     passar juntas e ocupar uma vaga a mais do que o limite.
--  2. sair_lista_espera e remover_da_lista_espera: se quem sai já tinha
--     recebido a oferta de vaga, a vaga passa para o próximo da fila.
--     Antes ela ficava parada até o prestador oferecer de novo.
--
--  As funções são cópias exatas das do schema.sql (o teste
--  test/supabase_lista_espera_test.dart confere).
-- =====================================================================

create or replace function agendar(
  p_id_usuario int,
  p_id_servico_horario int,
  p_observacoes text default null,
  -- Obsoleto e IGNORADO: quem recebeu a vaga é conferido na lista_espera
  -- do banco. Continua só para as versões antigas do app não quebrarem
  -- (antes, mandar true pulava o limite de vagas e a fila).
  p_recebeu_vaga boolean default false
) returns agendamento
language plpgsql security definer set search_path = public as $$
declare
  v_sh servico_horario;
  v_vagas int;
  v_ocupadas int;
  v_fila lista_espera;
  v_esta_na_fila boolean;
  v_recebeu_vaga boolean;
  v_novo agendamento;
begin
  select * into v_sh from servico_horario
   where id_servico_horario = p_id_servico_horario for update;
  if not found then raise exception 'Horário não encontrado.'; end if;

  -- Trava o serviço até o fim da função: dois pedidos ao mesmo tempo no
  -- mesmo serviço esperam um pelo outro. Sem isso, os dois liam "resta 1
  -- vaga" (ou "não tem agendamento ativo") e passavam juntos.
  perform 1 from instituicao_servico
   where id_instituicao_servico = v_sh.id_instituicao_servico
     for update;

  -- Regra: cada horário gera no máximo um agendamento.
  if v_sh.status <> 'disponivel' or inicio_do_horario(v_sh.id_servico_horario) <= agora_recife() then
    raise exception 'Este horário não está mais disponível. Escolha outro.';
  end if;

  -- Regra: no máximo um agendamento ativo por serviço.
  if exists (
    select 1 from agendamento a join servico_horario sh using (id_servico_horario)
    where a.id_usuario = p_id_usuario
      and a.status in ('agendado','confirmado')
      and sh.id_instituicao_servico = v_sh.id_instituicao_servico
  ) then
    raise exception 'Você já tem um agendamento ativo neste serviço.';
  end if;

  -- Regra: vagas do semestre. Se já existe fila, quem está nela tem
  -- prioridade. Quem recebeu a vaga da lista de espera pode agendar
  -- mesmo com o serviço esgotado.
  select * into v_fila from lista_espera
   where id_usuario = p_id_usuario
     and id_instituicao_servico = v_sh.id_instituicao_servico
     and status in ('aguardando','vaga_ofertada');
  v_esta_na_fila := found;
  v_recebeu_vaga := v_esta_na_fila and v_fila.status = 'vaga_ofertada';
  select vagas_semestre into v_vagas from instituicao_servico
   where id_instituicao_servico = v_sh.id_instituicao_servico;
  select coalesce(total, 0) into v_ocupadas from vagas_ocupadas
   where id_instituicao_servico = v_sh.id_instituicao_servico;
  if (coalesce(v_ocupadas, 0) >= v_vagas or exists (
        select 1 from lista_espera
         where id_instituicao_servico = v_sh.id_instituicao_servico
           and status in ('aguardando','vaga_ofertada')))
     and not v_recebeu_vaga then
    raise exception 'As vagas deste serviço estão esgotadas. Entre na lista de espera.';
  end if;

  update servico_horario set status = 'reservado'
   where id_servico_horario = v_sh.id_servico_horario;

  insert into agendamento (id_usuario, id_servico_horario, status, observacoes)
  values (p_id_usuario, v_sh.id_servico_horario, 'agendado',
          nullif(trim(coalesce(p_observacoes, '')), ''))
  returning * into v_novo;

  -- Quem estava na fila foi atendido: sai dela.
  if v_esta_na_fila then
    update lista_espera set status = 'atendido'
     where id_lista_espera = v_fila.id_lista_espera;
  end if;
  return v_novo;
end $$;

create or replace function sair_lista_espera(p_id_lista_espera bigint) returns void
language plpgsql security definer set search_path = public as $$
declare v_e lista_espera;
begin
  select * into v_e from lista_espera where id_lista_espera = p_id_lista_espera for update;
  if not found or v_e.status not in ('aguardando','vaga_ofertada') then
    raise exception 'Você não está mais nesta fila.';
  end if;
  update lista_espera set status = 'desistiu' where id_lista_espera = p_id_lista_espera;
  -- Quem desistiu já tinha recebido a vaga: ela passa para o próximo.
  if v_e.status = 'vaga_ofertada' then
    perform ofertar_vaga_ao_primeiro_da_fila(v_e.id_instituicao_servico);
  end if;
end $$;

create or replace function remover_da_lista_espera(p_id_lista_espera bigint) returns lista_espera
language plpgsql security definer set search_path = public as $$
declare
  v_e lista_espera;
  v_tinha_vaga boolean;
begin
  select * into v_e from lista_espera where id_lista_espera = p_id_lista_espera for update;
  if not found or v_e.status not in ('aguardando','vaga_ofertada') then
    raise exception 'Este paciente não está mais na fila.';
  end if;
  v_tinha_vaga := v_e.status = 'vaga_ofertada';
  update lista_espera set status = 'desistiu'
   where id_lista_espera = p_id_lista_espera
  returning * into v_e;
  -- Quem saiu já tinha recebido a vaga: ela passa para o próximo.
  if v_tinha_vaga then
    perform ofertar_vaga_ao_primeiro_da_fila(v_e.id_instituicao_servico);
  end if;
  return v_e;
end $$;

grant execute on function agendar(int, int, text, boolean)   to anon, authenticated;
grant execute on function sair_lista_espera(bigint)          to anon, authenticated;
grant execute on function remover_da_lista_espera(bigint)    to anon, authenticated;

-- Conferência: deve mostrar "migração 005: ok".
select case
  when pg_get_functiondef('agendar(int, int, text, boolean)'::regprocedure)
         like '%from instituicao_servico%for update%'
   and pg_get_functiondef('sair_lista_espera(bigint)'::regprocedure)
         like '%ofertar_vaga_ao_primeiro_da_fila%'
   and pg_get_functiondef('remover_da_lista_espera(bigint)'::regprocedure)
         like '%ofertar_vaga_ao_primeiro_da_fila%'
  then 'migração 005: ok'
  else 'migração 005: ERRO, rode de novo'
end as conferencia;
