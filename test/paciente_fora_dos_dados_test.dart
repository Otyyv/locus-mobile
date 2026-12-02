import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';
import 'package:locus_mobile/data/mock_database.dart';
import 'package:locus_mobile/models/enums.dart';
import 'package:locus_mobile/providers/agenda_prestador_provider.dart';
import 'package:locus_mobile/repositories/mock/mock_agendamento_repository.dart';

// Paciente que não está nos dados de exemplo: quem se cadastrou e reabriu o
// app (a sessão volta, mas os dados de exemplo são criados de novo e o
// cadastro some) ou quem entrou com o Google em outro celular.

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    MockDatabase.atraso = Duration.zero;
  });

  const desconhecido = 987654;

  test('consegue agendar e ver os próprios agendamentos', () async {
    final db = criarDadosDeExemplo();
    final repo = MockAgendamentoRepository(db);
    // Um horário livre de um serviço que ainda tem vagas e não tem fila.
    final oferta = db.ofertas.firstWhere(
      (o) => db.montarOferta(o).temVagaLivre,
    );
    final agora = DateTime.now();
    final livre = db.servicoHorarios.firstWhere(
      (sh) =>
          sh.idInstituicaoServico == oferta.id &&
          sh.status == StatusServicoHorario.disponivel &&
          db.horario(sh.idHorario).inicio.isAfter(agora),
    );

    final novo = await repo.agendar(
      idUsuario: desconhecido,
      idServicoHorario: livre.id,
    );
    final meus = await repo.listarDoPaciente(desconhecido);

    expect(meus.map((a) => a.id), contains(novo.id));
    expect(meus.first.paciente.nome, 'Paciente $desconhecido');
  });

  test('o nome aparece como "Paciente N" e não quebra', () {
    final db = criarDadosDeExemplo();
    expect(db.nomeDoUsuario(desconhecido), 'Paciente $desconhecido');
    final maria = db.usuarios.first;
    expect(db.pacienteOuGenerico(maria.id).nome, maria.nome);
  });

  test('provider da agenda descartado não avisa as telas', () async {
    final db = criarDadosDeExemplo();
    final profissional = db.profissionais.firstWhere(
      (p) => p.idUsuario != null,
    );
    final provider = AgendaPrestadorProvider(
      MockAgendamentoRepository(db),
      profissional.idInstituicaoServico,
    );
    var avisou = false;
    provider.addListener(() => avisou = true);
    final carregando = provider.carregar();
    provider.dispose(); // saiu da conta no meio da busca
    avisou = false;
    await carregando; // não pode lançar "used after being disposed"
    expect(avisou, isFalse);
  });
}
