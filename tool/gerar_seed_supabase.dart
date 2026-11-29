// Gera supabase/seed.sql a partir dos MESMOS dados de exemplo do app
// (lib/data/dados_exemplo.dart).
//
// Como rodar (na pasta do projeto):
//   dart run tool/gerar_seed_supabase.dart
//
// O seed cria a função resetar_dados_demo(). As datas ficam relativas ao
// dia em que ela é chamada, então antes de apresentar basta rodar no
// SQL Editor do Supabase:
//   select resetar_dados_demo();

import 'dart:io';

import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';

Future<void> main() async {
  // Os textos dos dados de exemplo usam datas em português.
  await initializeDateFormatting('pt_BR');
  Intl.defaultLocale = 'pt_BR';

  final agora = DateTime.now();
  final hoje = DateTime(agora.year, agora.month, agora.day);
  final db = criarDadosDeExemplo(agora: agora);

  String txt(String? v) => v == null ? 'null' : "'${v.replaceAll("'", "''")}'";
  String num(Object? v) => v == null ? 'null' : '$v';

  final sql = StringBuffer()
    ..writeln('-- GERADO por tool/gerar_seed_supabase.dart. Não edite à mão.')
    ..writeln('-- Rode depois do schema.sql. Para renovar as datas: select resetar_dados_demo();')
    ..writeln()
    ..writeln('create or replace function resetar_dados_demo() returns void')
    ..writeln('language plpgsql security definer set search_path = public as \$\$')
    ..writeln('declare')
    ..writeln('  hoje date := (now() at time zone \'America/Recife\')::date;')
    ..writeln('  agora timestamptz := now();')
    ..writeln('begin')
    ..writeln('  truncate lista_espera, agendamento, servico_horario, horario_disponivel, profissional,')
    ..writeln('           instituicao_servico, servico, instituicao restart identity cascade;')
    ..writeln();

  final i = db.instituicao;
  sql.writeln(
    '  insert into instituicao values (${i.id}, ${txt(i.nome)}, ${txt(i.endereco)}, '
    '${txt(i.telefone)}, ${txt(i.email)}, ${txt(i.site)});',
  );

  for (final s in db.servicos) {
    sql.writeln(
      '  insert into servico values (${s.id}, ${txt(s.nome)}, ${txt(s.categoria.json)}, '
      '${txt(s.descricao)}, ${txt(s.orientacoes)});',
    );
  }

  for (final o in db.ofertas) {
    sql.writeln(
      '  insert into instituicao_servico values (${o.id}, ${o.idInstituicao}, ${o.idServico}, '
      '${txt(o.tipoCusto.json)}, ${num(o.valor)}, ${txt(o.publicoAtendido)}, '
      '${txt(o.formaContato)}, ${o.vagasSemestre});',
    );
  }

  for (final p in db.profissionais) {
    sql.writeln(
      '  insert into profissional values (${p.id}, ${p.idInstituicaoServico}, ${num(p.idUsuario)}, '
      '${txt(p.nome)}, ${txt(p.tipoVinculo.json)}, ${txt(p.registroProfissional)});',
    );
  }

  // Datas viram "hoje + N dias", para continuarem atuais quando o seed for rodado de novo.
  for (final h in db.horarios) {
    final dias = DateTime(h.data.year, h.data.month, h.data.day).difference(hoje).inDays;
    sql.writeln(
      '  insert into horario_disponivel values (${h.id}, hoje + ($dias), '
      "'${h.horaInicio}', '${h.horaFim}');",
    );
  }

  for (final sh in db.servicoHorarios) {
    sql.writeln(
      '  insert into servico_horario values (${sh.id}, ${sh.idInstituicaoServico}, '
      '${sh.idHorario}, ${num(sh.idProfissional)}, ${txt(sh.status.json)});',
    );
  }

  for (final a in db.agendamentos) {
    final minutos = agora.difference(a.dataSolicitacao).inMinutes;
    sql.writeln(
      '  insert into agendamento (id_agendamento, id_usuario, id_servico_horario, status, '
      'data_solicitacao, observacoes) values (${a.id}, ${a.idUsuario}, ${a.idServicoHorario}, '
      "${txt(a.status.json)}, agora - interval '$minutos minutes', ${txt(a.observacoes)});",
    );
  }

  // Lista de espera (Parte 4): a hora de entrada fica relativa a "agora",
  // no horário local de Recife (a coluna é sem fuso).
  for (final e in db.listaEspera) {
    final minutos = agora.difference(e.dataEntrada).inMinutes;
    sql.writeln(
      '  insert into lista_espera (id_lista_espera, id_usuario, id_instituicao_servico, '
      'data_entrada, status) values (${e.id}, ${e.idUsuario}, ${e.idInstituicaoServico}, '
      "(agora at time zone 'America/Recife') - interval '$minutos minutes', "
      '${txt(e.status.json)});',
    );
  }

  sql
    ..writeln('end \$\$;')
    ..writeln()
    ..writeln('revoke execute on function resetar_dados_demo() from public, anon, authenticated;')
    ..writeln()
    ..writeln('select resetar_dados_demo();');

  final arquivo = File('supabase/seed.sql')..writeAsStringSync(sql.toString());
  stdout.writeln(
    'Gerado ${arquivo.path}: ${db.servicos.length} serviços, ${db.horarios.length} horários, '
    '${db.servicoHorarios.length} vagas de horário, ${db.agendamentos.length} agendamentos '
    'e ${db.listaEspera.length} pessoas na lista de espera.',
  );
}
