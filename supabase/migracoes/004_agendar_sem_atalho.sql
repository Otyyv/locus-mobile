-- =====================================================================
--  Migração 004: agendar sem o atalho do p_recebeu_vaga
--
--  Para um banco que JÁ EXISTE (depois da migração 003).
--  Não apaga nenhum dado: só troca a função agendar.
--  Pode rodar mais de uma vez.
--
--  O que corrige: o parâmetro antigo p_recebeu_vaga ainda era aceito.
--  Quem chamasse agendar(..., p_recebeu_vaga => true) agendava mesmo com
--  o serviço esgotado ou com gente na fila, passando na frente de todos.
--  Agora a função ignora o parâmetro e confere só a lista_espera do banco.
--
--  A função é cópia exata da do schema.sql (o teste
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

grant execute on function agendar(int, int, text, boolean)   to anon, authenticated;

-- Conferência: deve mostrar "agendar sem atalho: ok".
select case
  when pg_get_functiondef('agendar(int, int, text, boolean)'::regprocedure)
       like '%p_recebeu_vaga or%'
  then 'agendar sem atalho: ERRO, rode de novo'
  else 'agendar sem atalho: ok'
end as conferencia;
