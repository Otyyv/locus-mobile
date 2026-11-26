// =====================================================================
//  DADOS DE EXEMPLO (FICTÍCIOS)
//
//  Tudo aqui é inventado, apenas para demonstrar o app. Também é a base
//  do seed do Supabase. Nomes, telefones, e-mails e registros
//  profissionais NÃO são reais.
//
//  As datas são geradas em relação ao dia de HOJE, para que sempre
//  existam horários nos próximos 14 dias e histórico nas últimas semanas.
// =====================================================================

import 'dart:math';

import '../models/agendamento.dart';
import '../models/aviso.dart';
import '../models/enums.dart';
import '../models/horario_disponivel.dart';
import '../models/instituicao.dart';
import '../models/instituicao_servico.dart';
import '../models/lista_espera.dart';
import '../models/profissional.dart';
import '../models/servico.dart';
import '../models/servico_horario.dart';
import '../models/usuario.dart';
import '../utils/checkin_qr.dart';
import '../utils/formatadores.dart';
import 'mock_database.dart';

/// Usuário exibido na tela de login, no modo demonstração.
class UsuarioDemo {
  const UsuarioDemo(this.perfil, this.email, this.senha);
  final String perfil;
  final String email;
  final String senha;
}

const _senhaDemo = '123456';

/// No modo DEMO_CHECKIN, o atendimento do João começa daqui a X minutos
/// (dentro da janela do check-in, que abre 1 hora antes).
const minutosDemoCheckin = 15;

const usuariosDemonstracao = [
  UsuarioDemo('Paciente • comunidade externa', 'maria@exemplo.com', _senhaDemo),
  UsuarioDemo('Paciente • aluno', 'joao@exemplo.com', _senhaDemo),
  UsuarioDemo(
    'Prestador • docente de Psicologia',
    'carla@exemplo.com',
    _senhaDemo,
  ),
  UsuarioDemo(
    'Prestador • estudante de Fisioterapia',
    'lucas@exemplo.com',
    _senhaDemo,
  ),
];

/// Cria o banco em memória com os dados de exemplo.
/// `agora` pode ser informado nos testes para gerar dados previsíveis.
///
/// `demoCheckin` (opção `--dart-define=DEMO_CHECKIN=true`): o atendimento do
/// João com o Lucas passa a começar daqui a 15 minutos, para mostrar o
/// check-in por QR Code ao vivo a qualquer hora. Veja docs/DEMONSTRACAO.md.
MockDatabase criarDadosDeExemplo({DateTime? agora, bool demoCheckin = false}) =>
    _GeradorDadosExemplo(
      agora ?? DateTime.now(),
      demoCheckin: demoCheckin,
    ).gerar();

// Ids fixos dos serviços ofertados (instituicao_servico), para facilitar a
// leitura do código abaixo.
const _psicoIndividual = 11;
const _psicoInfantil = 12;
const _fisioOrtopedica = 13;
const _fisioRespiratoria = 14;
const _manicure = 15;
const _limpezaPele = 16;
const _limpezaDental = 17;
const _restauracao = 18;

/// Em quais dias da semana (1 = segunda) e horas cada serviço atende.
class _Grade {
  const _Grade(this.dias, this.horas);
  final List<int> dias;
  final List<int> horas;
}

class _GeradorDadosExemplo {
  _GeradorDadosExemplo(this.agora, {this.demoCheckin = false})
    : hoje = DateTime(agora.year, agora.month, agora.day);

  final DateTime agora;
  final DateTime hoje;
  final bool demoCheckin;

  // Semente fixa: o "sorteio" dá sempre o mesmo resultado.
  final _aleatorio = Random(42);

  final usuarios = <Usuario>[];
  final senhas = <int, String>{};
  final servicos = <Servico>[];
  final ofertas = <InstituicaoServico>[];
  final profissionais = <Profissional>[];
  final horarios = <HorarioDisponivel>[];
  final servicoHorarios = <ServicoHorario>[];
  final agendamentos = <Agendamento>[];
  final listaEspera = <ListaEspera>[];
  final avisos = <Aviso>[];

  final _grades = <int, _Grade>{};
  final _horarioPorId = <int, HorarioDisponivel>{};
  final _pacientesFicticios = <int>[];

  int _id = 1000;
  int _novoId() => _id++;

  // Guardados para gerar os avisos no final.
  Agendamento? _proximoMaria;
  Agendamento? _futuroMaria;
  Agendamento? _faltaMaria;
  Agendamento? _futuroJoao;
  Agendamento? _canceladoHojePsico;

  MockDatabase gerar() {
    _criarUsuarios();
    _criarServicos();
    _criarHorarios();
    _criarAgendamentosDosUsuariosDemo();
    _criarAgendamentosDosServicosEsgotados();
    _criarAgendamentosAleatorios();
    _criarListasDeEspera();
    if (demoCheckin) _prepararDemoCheckin(); // antes dos avisos (usam a hora)
    _criarAvisos();

    return MockDatabase(
      instituicao: const Instituicao(
        id: 1,
        nome: 'UNIT-PE – Clínicas-Escola',
        endereco:
            'Av. Mal. Mascarenhas de Morais, 4861 – Imbiribeira, Recife – PE',
        telefone: '(81) 3000-0000', // fictício
        email: 'clinicas@exemplo.com', // fictício
        site: 'www.exemplo.com/clinicas', // fictício
      ),
      servicos: servicos,
      ofertas: ofertas,
      profissionais: profissionais,
      horarios: horarios,
      servicoHorarios: servicoHorarios,
      usuarios: usuarios,
      senhas: senhas,
      agendamentos: agendamentos,
      listaEspera: listaEspera,
      avisos: avisos,
    );
  }

  // -------------------------------------------------------------------
  // Usuários
  // -------------------------------------------------------------------

  void _criarUsuarios() {
    void add(
      int id,
      String nome,
      String email,
      String tel,
      TipoUsuario tipo, {
      String? senha,
    }) {
      usuarios.add(
        Usuario(
          id: id,
          nome: nome,
          email: email,
          telefone: tel,
          tipoUsuario: tipo,
        ),
      );
      if (senha != null) senhas[id] = senha;
    }

    // Usuários de demonstração (podem fazer login).
    add(
      1,
      'Maria Silva Santos',
      'maria@exemplo.com',
      '(81) 99876-5432',
      TipoUsuario.comunidadeExterna,
      senha: _senhaDemo,
    );
    add(
      2,
      'João Pedro Oliveira',
      'joao@exemplo.com',
      '(81) 98765-1234',
      TipoUsuario.aluno,
      senha: _senhaDemo,
    );
    add(
      3,
      'Carla Mendes',
      'carla@exemplo.com',
      '(81) 99654-3210',
      TipoUsuario.profissional,
      senha: _senhaDemo,
    );
    add(
      4,
      'Lucas Ferreira',
      'lucas@exemplo.com',
      '(81) 99123-4567',
      TipoUsuario.profissional,
      senha: _senhaDemo,
    );

    // Outros pacientes (só aparecem nas agendas e filas).
    const nomes = [
      'Ana Paula Ribeiro',
      'Carlos Eduardo Silva',
      'Fernanda Lima',
      'José Roberto Santos',
      'Mariana Costa',
      'Pedro Henrique Alves',
      'Luciana Ferreira',
      'Roberto Melo',
      'Patrícia Gomes',
      'Eduardo Batista',
      'Camila Rodrigues',
      'Severino Nascimento',
      'Tereza Cristina Barbosa',
      'Gustavo Albuquerque',
    ];
    const tipos = [
      TipoUsuario.comunidadeExterna,
      TipoUsuario.comunidadeExterna,
      TipoUsuario.aluno,
      TipoUsuario.funcionario,
    ];
    for (var i = 0; i < nomes.length; i++) {
      final id = 20 + i;
      final login = nomes[i].split(' ').first.toLowerCase();
      add(
        id,
        nomes[i],
        '$login$id@exemplo.com',
        '(81) 9${8000 + i * 37}-${1000 + i * 211}',
        tipos[i % tipos.length],
      );
      _pacientesFicticios.add(id);
    }
  }

  // -------------------------------------------------------------------
  // Serviços, ofertas e profissionais
  // -------------------------------------------------------------------

  void _criarServicos() {
    void add({
      required int idOferta,
      required String nome,
      required Categoria categoria,
      required String descricao,
      required String orientacoes,
      required TipoCusto custo,
      double? valor,
      required String publico,
      required int vagas,
      required _Grade grade,
      required List<Profissional> equipe,
    }) {
      final idServico = idOferta - 10;
      servicos.add(
        Servico(
          id: idServico,
          nome: nome,
          categoria: categoria,
          descricao: descricao,
          orientacoes: orientacoes,
        ),
      );
      ofertas.add(
        InstituicaoServico(
          id: idOferta,
          idInstituicao: 1,
          idServico: idServico,
          tipoCusto: custo,
          valor: valor,
          publicoAtendido: publico,
          formaContato: 'Recepção da clínica-escola de ${categoria.label}',
          vagasSemestre: vagas,
        ),
      );
      _grades[idOferta] = grade;
      profissionais.addAll(equipe);
    }

    const segASex = [1, 2, 3, 4, 5];
    const segQuaSex = [1, 3, 5];
    const terQui = [2, 4];

    Profissional prof(
      int id,
      int idOferta,
      String nome,
      TipoVinculo vinculo,
      String registro, {
      int? idUsuario,
    }) => Profissional(
      id: id,
      idInstituicaoServico: idOferta,
      idUsuario: idUsuario,
      nome: nome,
      tipoVinculo: vinculo,
      registroProfissional: registro,
    );
    const docente = TipoVinculo.docenteSupervisor;
    const estudante = TipoVinculo.estudante;

    add(
      idOferta: _psicoIndividual,
      nome: 'Psicoterapia individual',
      categoria: Categoria.psicologia,
      descricao:
          'Atendimento psicológico individual realizado por estudantes '
          'de Psicologia sob supervisão docente. Sessões de 50 minutos.',
      orientacoes:
          'Chegue com 10 minutos de antecedência e traga um documento '
          'com foto. Menores de 18 anos devem vir com um responsável na '
          'primeira sessão.',
      custo: TipoCusto.gratuito,
      publico: 'Adolescentes a partir de 14 anos e adultos',
      vagas: 10, // ajustado depois para ficar ESGOTADO
      grade: const _Grade(segASex, [8, 9, 10, 11, 14, 15, 16]),
      equipe: [
        prof(
          1,
          _psicoIndividual,
          'Carla Mendes',
          docente,
          'CRP 02/14523',
          idUsuario: 3,
        ),
        prof(
          2,
          _psicoIndividual,
          'Ana Beatriz Souza',
          estudante,
          'Matrícula 202210345',
        ),
        prof(
          3,
          _psicoIndividual,
          'Rafael Lima',
          estudante,
          'Matrícula 202210512',
        ),
      ],
    );

    add(
      idOferta: _psicoInfantil,
      nome: 'Psicoterapia infantil',
      categoria: Categoria.psicologia,
      descricao:
          'Atendimento psicológico para crianças, com recursos lúdicos '
          'e orientação aos pais ou responsáveis.',
      orientacoes:
          'A criança deve vir acompanhada de um responsável, que '
          'participa do início da sessão. Traga um documento da criança.',
      custo: TipoCusto.gratuito,
      publico: 'Crianças de 4 a 12 anos, com responsável',
      vagas: 8,
      grade: const _Grade(terQui, [14, 15, 16]),
      equipe: [
        prof(
          4,
          _psicoInfantil,
          'Paulo Henrique Araújo',
          docente,
          'CRP 02/09871',
        ),
        prof(
          5,
          _psicoInfantil,
          'Juliana Costa',
          estudante,
          'Matrícula 202211087',
        ),
      ],
    );

    add(
      idOferta: _fisioOrtopedica,
      nome: 'Fisioterapia ortopédica',
      categoria: Categoria.fisioterapia,
      descricao:
          'Avaliação e tratamento de dores e lesões em músculos, '
          'articulações e coluna, com exercícios e recursos terapêuticos.',
      orientacoes:
          'Use roupas confortáveis (short ou legging e camiseta). '
          'Traga exames e encaminhamento médico, se tiver.',
      custo: TipoCusto.social,
      valor: 10,
      publico: 'Adultos com dores ou lesões musculares e articulares',
      vagas: 30,
      grade: const _Grade(segQuaSex, [8, 9, 10, 11]),
      equipe: [
        prof(
          6,
          _fisioOrtopedica,
          'Marcos Vieira',
          docente,
          'CREFITO-1 123456-F',
        ),
        prof(
          7,
          _fisioOrtopedica,
          'Lucas Ferreira',
          estudante,
          'Matrícula 202120233',
          idUsuario: 4,
        ),
        prof(
          8,
          _fisioOrtopedica,
          'Beatriz Nunes',
          estudante,
          'Matrícula 202120477',
        ),
      ],
    );

    add(
      idOferta: _fisioRespiratoria,
      nome: 'Fisioterapia respiratória',
      categoria: Categoria.fisioterapia,
      descricao:
          'Exercícios e técnicas para melhorar a respiração em casos de '
          'asma, bronquite, DPOC e pós-COVID.',
      orientacoes:
          'Use roupas confortáveis e traga sua bombinha, se usar. '
          'Evite refeições pesadas 1 hora antes.',
      custo: TipoCusto.gratuito,
      publico: 'Crianças e adultos com doenças respiratórias',
      vagas: 20,
      grade: const _Grade(terQui, [8, 9, 10]),
      equipe: [
        prof(
          9,
          _fisioRespiratoria,
          'Fernanda Rocha',
          docente,
          'CREFITO-1 98765-F',
        ),
        prof(
          10,
          _fisioRespiratoria,
          'Pedro Alves',
          estudante,
          'Matrícula 202121090',
        ),
      ],
    );

    add(
      idOferta: _manicure,
      nome: 'Manicure e pedicure',
      categoria: Categoria.estetica,
      descricao:
          'Cuidados com as unhas das mãos e dos pés, realizados por '
          'estudantes de Estética com materiais esterilizados.',
      orientacoes:
          'Venha com as unhas sem esmalte. Se possível, traga seu '
          'próprio kit de alicate e lixa.',
      custo: TipoCusto.social,
      valor: 15,
      publico: 'Público geral',
      vagas: 40,
      grade: const _Grade(segASex, [14, 15, 16]),
      equipe: [
        prof(
          11,
          _manicure,
          'Renata Gomes',
          docente,
          'Matrícula docente 004521',
        ),
        prof(12, _manicure, 'Camila Santos', estudante, 'Matrícula 202230118'),
        prof(13, _manicure, 'Larissa Melo', estudante, 'Matrícula 202230245'),
      ],
    );

    add(
      idOferta: _limpezaPele,
      nome: 'Limpeza de pele',
      categoria: Categoria.estetica,
      descricao:
          'Higienização profunda do rosto com extração de cravos e '
          'hidratação, após avaliação do tipo de pele.',
      orientacoes:
          'Venha sem maquiagem. Evite sol intenso e produtos com '
          'ácidos na semana anterior.',
      custo: TipoCusto.social,
      valor: 25,
      publico: 'Maiores de 16 anos',
      vagas: 4, // ajustado depois para ficar ESGOTADO
      grade: const _Grade([3, 5], [14, 15]),
      equipe: [
        prof(
          14,
          _limpezaPele,
          'Patrícia Lins',
          docente,
          'Matrícula docente 003987',
        ),
        prof(
          15,
          _limpezaPele,
          'Débora Cavalcanti',
          estudante,
          'Matrícula 202230301',
        ),
      ],
    );

    add(
      idOferta: _limpezaDental,
      nome: 'Limpeza dental (profilaxia)',
      categoria: Categoria.odontologia,
      descricao:
          'Remoção de placa bacteriana e tártaro, polimento dos dentes '
          'e orientações de higiene bucal.',
      orientacoes:
          'Escove os dentes antes da consulta. Informe se usa algum '
          'medicamento contínuo ou tem alergias.',
      custo: TipoCusto.gratuito,
      publico: 'Crianças a partir de 6 anos e adultos',
      vagas: 30,
      grade: const _Grade(segQuaSex, [8, 9, 10, 11]),
      equipe: [
        prof(16, _limpezaDental, 'Ricardo Barros', docente, 'CRO-PE 11234'),
        prof(
          17,
          _limpezaDental,
          'Thiago Moura',
          estudante,
          'Matrícula 202140876',
        ),
        prof(
          18,
          _limpezaDental,
          'Isabela Freitas',
          estudante,
          'Matrícula 202141002',
        ),
      ],
    );

    add(
      idOferta: _restauracao,
      nome: 'Restauração dentária',
      categoria: Categoria.odontologia,
      descricao:
          'Tratamento de cáries com restauração em resina, após '
          'avaliação clínica.',
      orientacoes:
          'Traga raio-X recente, se tiver. Alimente-se antes, pois '
          'pode haver anestesia local.',
      custo: TipoCusto.social,
      valor: 30,
      publico: 'Adultos',
      vagas: 20,
      grade: const _Grade(terQui, [8, 9, 10]),
      equipe: [
        prof(19, _restauracao, 'Helena Duarte', docente, 'CRO-PE 9876'),
        prof(
          20,
          _restauracao,
          'Gabriel Pires',
          estudante,
          'Matrícula 202141155',
        ),
      ],
    );
  }

  // -------------------------------------------------------------------
  // Horários: 4 semanas para trás e 14 dias para frente, dias úteis
  // -------------------------------------------------------------------

  void _criarHorarios() {
    const horasDoDia = [8, 9, 10, 11, 14, 15, 16];
    String hh(int h) => '${h.toString().padLeft(2, '0')}:00';

    for (var d = -28; d <= 14; d++) {
      final dia = DateTime(hoje.year, hoje.month, hoje.day + d);
      if (dia.weekday > 5) continue; // pula sábado e domingo

      for (final h in horasDoDia) {
        // Um HorarioDisponivel é compartilhado por todos os serviços.
        final horario = HorarioDisponivel(
          id: _novoId(),
          data: dia,
          horaInicio: hh(h),
          horaFim: hh(h + 1),
        );
        horarios.add(horario);
        _horarioPorId[horario.id] = horario;

        for (final oferta in ofertas) {
          final grade = _grades[oferta.id]!;
          if (!grade.dias.contains(dia.weekday) || !grade.horas.contains(h)) {
            continue;
          }
          final equipe = profissionais
              .where((p) => p.idInstituicaoServico == oferta.id)
              .toList();
          // Alguns horários futuros (a partir de depois de amanhã) fechados.
          final fechado =
              horario.inicio.isAfter(_dia(2)) && _aleatorio.nextDouble() < 0.08;

          servicoHorarios.add(
            ServicoHorario(
              id: _novoId(),
              idInstituicaoServico: oferta.id,
              idHorario: horario.id,
              idProfissional: equipe[(dia.day + h) % equipe.length].id,
              status: fechado
                  ? StatusServicoHorario.cancelado
                  : StatusServicoHorario.disponivel,
            ),
          );
        }
      }
    }
  }

  // -------------------------------------------------------------------
  // Agendamentos
  // -------------------------------------------------------------------

  void _criarAgendamentosDosUsuariosDemo() {
    // Maria (paciente): histórico + 2 próximos
    _agendar(
      1,
      _slot(_fisioOrtopedica, (i) => i.isBefore(_dia(-10)), ultimo: true),
      StatusAgendamento.realizado,
    );
    _faltaMaria = _agendar(
      1,
      _slot(_manicure, (i) => i.isBefore(_dia(-5)), ultimo: true),
      StatusAgendamento.falta,
    );
    _agendar(
      1,
      _slot(_fisioRespiratoria, (i) => i.isBefore(_dia(-2)), ultimo: true),
      StatusAgendamento.cancelado,
    );
    // Próximo atendimento dentro de 48h (para poder confirmar presença).
    _proximoMaria = _agendar(
      1,
      _slot(_manicure, (i) => _entre(i, horas(3), horas(47))) ??
          _slot(_manicure, (i) => i.isAfter(agora.add(horas(3)))),
      StatusAgendamento.agendado,
      observacoes: 'Tenho alergia a acetona.',
    );
    _futuroMaria = _agendar(
      1,
      _slot(_limpezaDental, (i) => i.isAfter(_dia(5))),
      StatusAgendamento.agendado,
    );

    // João (paciente)
    _agendar(
      2,
      _slot(_limpezaDental, (i) => i.isBefore(_dia(-7)), ultimo: true),
      StatusAgendamento.realizado,
    );
    _futuroJoao = _agendar(
      2,
      _slot(_fisioOrtopedica, (i) => i.isAfter(_dia(3))),
      StatusAgendamento.agendado,
    );
  }

  void _criarAgendamentosDosServicosEsgotados() {
    // --- Psicoterapia individual (serviço da Carla) ---
    const p = _psicoIndividual;
    _agendar(
      20,
      _slot(p, (i) => i.isBefore(_dia(-20)), ultimo: true),
      StatusAgendamento.realizado,
    );
    _agendar(
      21,
      _slot(p, (i) => i.isBefore(_dia(-13)), ultimo: true),
      StatusAgendamento.realizado,
    );
    _agendar(
      22,
      _slot(p, (i) => i.isBefore(_dia(-6)), ultimo: true),
      StatusAgendamento.realizado,
    );
    _agendar(
      23,
      _slot(p, (i) => i.isBefore(_dia(-8)), ultimo: true),
      StatusAgendamento.falta,
    );
    // Atendimento de ontem ainda sem registro (para o prestador marcar).
    _agendar(
      24,
      _slot(p, (i) => i.isBefore(hoje), ultimo: true),
      StatusAgendamento.confirmado,
    );

    // Agenda de hoje (ou do próximo dia útil, se hoje for fim de semana).
    var diaAgenda = hoje;
    while (diaAgenda.weekday > 5) {
      diaAgenda = diaAgenda.add(const Duration(days: 1));
    }
    ServicoHorario? as(int hora) =>
        _slot(p, (i) => Formatadores.mesmoDia(i, diaAgenda) && i.hour == hora);
    _agendar(25, as(10), StatusAgendamento.confirmado);
    _canceladoHojePsico = _agendar(30, as(11), StatusAgendamento.cancelado);
    _agendar(26, as(14), StatusAgendamento.agendado);
    _agendar(27, as(16), StatusAgendamento.agendado);

    _agendar(
      28,
      _slot(p, (i) => i.isAfter(_dia(2))),
      StatusAgendamento.agendado,
    );
    _agendar(
      29,
      _slot(p, (i) => i.isAfter(_dia(5))),
      StatusAgendamento.agendado,
    );
    _definirVagasComoEsgotado(p);

    // --- Limpeza de pele ---
    const lp = _limpezaPele;
    _agendar(
      20,
      _slot(lp, (i) => i.isBefore(_dia(-14)), ultimo: true),
      StatusAgendamento.realizado,
    );
    _agendar(
      24,
      _slot(lp, (i) => i.isBefore(_dia(-3)), ultimo: true),
      StatusAgendamento.realizado,
    );
    _agendar(
      21,
      _slot(lp, (i) => i.isAfter(_dia(1))),
      StatusAgendamento.agendado,
    );
    _agendar(
      25,
      _slot(lp, (i) => i.isAfter(_dia(6))),
      StatusAgendamento.agendado,
    );
    _definirVagasComoEsgotado(lp);

    // --- Psicoterapia infantil (com vagas) ---
    const pi = _psicoInfantil;
    _agendar(
      31,
      _slot(pi, (i) => i.isBefore(_dia(-5)), ultimo: true),
      StatusAgendamento.realizado,
    );
    _agendar(
      32,
      _slot(pi, (i) => i.isAfter(_dia(1))),
      StatusAgendamento.agendado,
    );
    _agendar(
      33,
      _slot(pi, (i) => i.isAfter(_dia(4))),
      StatusAgendamento.agendado,
    );
  }

  /// Ocupa ~30-40% dos horários dos demais serviços com pacientes fictícios.
  void _criarAgendamentosAleatorios() {
    const idsOfertas = [
      _fisioOrtopedica,
      _fisioRespiratoria,
      _manicure,
      _limpezaDental,
      _restauracao,
    ];
    for (final idOferta in idsOfertas) {
      final vagas = ofertas.firstWhere((o) => o.id == idOferta).vagasSemestre;
      var ocupadas = _ocupadas(idOferta);
      // Pacientes com agendamento ativo neste serviço (máximo 1 por pessoa).
      final ativos = agendamentos
          .where((a) => a.status.isAtivo && _ofertaDe(a) == idOferta)
          .map((a) => a.idUsuario)
          .toSet();

      final slots = _slotsLivres(idOferta);
      for (final sh in slots) {
        if (ocupadas >= vagas - 3) break; // deixa algumas vagas sobrando
        final inicio = _inicio(sh);
        final passado = inicio.isBefore(agora);
        if (_aleatorio.nextDouble() > (passado ? 0.4 : 0.3)) continue;

        final candidatos = _pacientesFicticios
            .where((u) => !ativos.contains(u))
            .toList();
        if (candidatos.isEmpty) continue;
        final paciente = candidatos[_aleatorio.nextInt(candidatos.length)];

        final StatusAgendamento status;
        if (passado) {
          // Últimos 2 dias: ainda sem registro do prestador.
          status = inicio.isAfter(agora.subtract(const Duration(days: 2)))
              ? StatusAgendamento.confirmado
              : (_aleatorio.nextDouble() < 0.15
                    ? StatusAgendamento.falta
                    : StatusAgendamento.realizado);
        } else {
          final dentroDe48h = inicio.isBefore(agora.add(horas(48)));
          status = dentroDe48h && _aleatorio.nextBool()
              ? StatusAgendamento.confirmado
              : StatusAgendamento.agendado;
        }

        _agendar(paciente, sh, status);
        ocupadas++;
        if (status.isAtivo) ativos.add(paciente);
      }
    }
  }

  // -------------------------------------------------------------------
  // Listas de espera e avisos
  // -------------------------------------------------------------------

  void _criarListasDeEspera() {
    void entrar(int idUsuario, int idOferta, int diasAtras) {
      listaEspera.add(
        ListaEspera(
          id: _novoId(),
          idUsuario: idUsuario,
          idInstituicaoServico: idOferta,
          dataEntrada: _dia(-diasAtras).add(const Duration(hours: 9)),
          status: StatusListaEspera.aguardando,
        ),
      );
    }

    entrar(31, _psicoIndividual, 10);
    entrar(32, _psicoIndividual, 7);
    entrar(33, _psicoIndividual, 3);

    entrar(26, _limpezaPele, 9);
    entrar(1, _limpezaPele, 5); // Maria: 2ª posição
    entrar(27, _limpezaPele, 2);
  }

  void _criarAvisos() {
    void aviso(
      int idUsuario,
      TipoAviso tipo,
      String msg,
      DateTime quando, {
      bool lido = false,
    }) {
      avisos.add(
        Aviso(
          id: _novoId(),
          idUsuario: idUsuario,
          tipo: tipo,
          mensagem: msg,
          lido: lido,
          dataCriacao: quando,
        ),
      );
    }

    // Maria
    if (_proximoMaria != null) {
      aviso(
        1,
        TipoAviso.lembrete,
        'Lembrete: você tem ${_nomeDoServico(_proximoMaria!)} em '
        '${_dataHora(_proximoMaria!)}. Confirme sua presença pelo app.',
        agora.subtract(const Duration(hours: 2)),
      );
    }
    if (_futuroMaria != null) {
      aviso(
        1,
        TipoAviso.confirmacao,
        'Agendamento confirmado: ${_nomeDoServico(_futuroMaria!)} em '
        '${_dataHora(_futuroMaria!)}.',
        _futuroMaria!.dataSolicitacao,
        lido: true,
      );
    }
    aviso(
      1,
      TipoAviso.listaEspera,
      'Você entrou na lista de espera de Limpeza de pele. Avisaremos '
      'quando abrir uma vaga.',
      _dia(-5).add(const Duration(hours: 9)),
      lido: true,
    );
    if (_faltaMaria != null) {
      aviso(
        1,
        TipoAviso.atendimento,
        'Registramos sua falta em ${_nomeDoServico(_faltaMaria!)} no dia '
        '${Formatadores.dataCurta(_inicioDoAgendamento(_faltaMaria!))}. '
        'Se não puder comparecer, cancele com antecedência para liberar a '
        'vaga para outra pessoa.',
        _inicioDoAgendamento(_faltaMaria!).add(const Duration(hours: 2)),
        lido: true,
      );
    }

    // João
    if (_futuroJoao != null) {
      aviso(
        2,
        TipoAviso.confirmacao,
        'Agendamento confirmado: ${_nomeDoServico(_futuroJoao!)} em '
        '${_dataHora(_futuroJoao!)}.',
        _futuroJoao!.dataSolicitacao,
      );
    }

    // Carla (prestadora de Psicoterapia individual)
    aviso(
      3,
      TipoAviso.listaEspera,
      'Novo paciente na lista de espera de Psicoterapia individual: '
      '${_nomeUsuario(33)}.',
      _dia(-3).add(const Duration(hours: 9)),
    );
    if (_canceladoHojePsico != null) {
      aviso(
        3,
        TipoAviso.cancelamento,
        '${_nomeUsuario(30)} cancelou o atendimento de '
        '${_dataHora(_canceladoHojePsico!)}. O horário foi liberado.',
        agora.subtract(const Duration(hours: 1)),
      );
    }

    // Lucas (prestador de Fisioterapia ortopédica)
    if (_futuroJoao != null) {
      aviso(
        4,
        TipoAviso.confirmacao,
        'Novo agendamento: ${_nomeUsuario(2)} em ${_dataHora(_futuroJoao!)}.',
        _futuroJoao!.dataSolicitacao,
      );
    }
  }

  // -------------------------------------------------------------------
  // Modo demonstração do check-in (DEMO_CHECKIN)
  // -------------------------------------------------------------------

  /// O atendimento do João com o Lucas (Fisioterapia ortopédica) passa a
  /// começar daqui a [minutosDemoCheckin] minutos, dentro da janela do
  /// check-in. Assim o João mostra o QR e o Lucas lê, a qualquer hora.
  ///
  /// Muda o horário do atendimento que já existe (em vez de criar outro),
  /// para continuar valendo "1 agendamento ativo por serviço" e as vagas.
  void _prepararDemoCheckin() {
    final atendimento = _futuroJoao;
    if (atendimento == null) return;

    // Horário novo, só para este atendimento (sem segundos).
    final i = agora.add(const Duration(minutes: minutosDemoCheckin));
    final inicio = DateTime(i.year, i.month, i.day, i.hour, i.minute);
    String hhmm(DateTime d) =>
        '${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
    final horario = HorarioDisponivel(
      id: _novoId(),
      data: DateTime(inicio.year, inicio.month, inicio.day),
      horaInicio: hhmm(inicio),
      horaFim: hhmm(inicio.add(const Duration(hours: 1))),
    );
    horarios.add(horario);
    _horarioPorId[horario.id] = horario;

    final lucas = profissionais.firstWhere((p) => p.idUsuario == 4);
    final vaga = ServicoHorario(
      id: _novoId(),
      idInstituicaoServico: _fisioOrtopedica,
      idHorario: horario.id,
      idProfissional: lucas.id,
      status: StatusServicoHorario.reservado,
    );
    servicoHorarios.add(vaga);

    // O horário antigo volta a ficar livre.
    final iAntigo = servicoHorarios.indexWhere(
      (sh) => sh.id == atendimento.idServicoHorario,
    );
    servicoHorarios[iAntigo] = servicoHorarios[iAntigo].copyWith(
      status: StatusServicoHorario.disponivel,
    );

    final movido = Agendamento(
      id: atendimento.id,
      idUsuario: atendimento.idUsuario,
      idServicoHorario: vaga.id,
      status: atendimento.status,
      dataSolicitacao: atendimento.dataSolicitacao,
      observacoes: atendimento.observacoes,
      codigoCheckin: atendimento.codigoCheckin,
    );
    agendamentos[agendamentos.indexOf(atendimento)] = movido;
    _futuroJoao = movido;
  }

  // -------------------------------------------------------------------
  // Funções auxiliares
  // -------------------------------------------------------------------

  /// Meia-noite de hoje + n dias.
  DateTime _dia(int n) => DateTime(hoje.year, hoje.month, hoje.day + n);

  Duration horas(int h) => Duration(hours: h);

  bool _entre(DateTime i, Duration de, Duration ate) =>
      i.isAfter(agora.add(de)) && i.isBefore(agora.add(ate));

  DateTime _inicio(ServicoHorario sh) => _horarioPorId[sh.idHorario]!.inicio;

  ServicoHorario _servicoHorario(int id) =>
      servicoHorarios.firstWhere((sh) => sh.id == id);

  int _ofertaDe(Agendamento a) =>
      _servicoHorario(a.idServicoHorario).idInstituicaoServico;

  DateTime _inicioDoAgendamento(Agendamento a) =>
      _inicio(_servicoHorario(a.idServicoHorario));

  String _dataHora(Agendamento a) =>
      Formatadores.dataHora(_inicioDoAgendamento(a));

  String _nomeDoServico(Agendamento a) {
    final oferta = ofertas.firstWhere((o) => o.id == _ofertaDe(a));
    return servicos.firstWhere((s) => s.id == oferta.idServico).nome;
  }

  String _nomeUsuario(int id) => usuarios.firstWhere((u) => u.id == id).nome;

  int _ocupadas(int idOferta) => agendamentos
      .where(
        (a) =>
            a.status != StatusAgendamento.cancelado && _ofertaDe(a) == idOferta,
      )
      .length;

  /// Horários livres do serviço, em ordem cronológica.
  List<ServicoHorario> _slotsLivres(int idOferta) =>
      servicoHorarios
          .where(
            (sh) =>
                sh.idInstituicaoServico == idOferta &&
                sh.status == StatusServicoHorario.disponivel,
          )
          .toList()
        ..sort((a, b) => _inicio(a).compareTo(_inicio(b)));

  /// Primeiro (ou último) horário livre do serviço que atende ao `filtro`.
  ServicoHorario? _slot(
    int idOferta,
    bool Function(DateTime inicio) filtro, {
    bool ultimo = false,
  }) {
    final candidatos = _slotsLivres(idOferta)
        .where((sh) => filtro(_inicio(sh)))
        .toList();
    if (candidatos.isEmpty) return null;
    return ultimo ? candidatos.last : candidatos.first;
  }

  /// Cria um agendamento e reserva o horário (exceto se cancelado).
  Agendamento? _agendar(
    int idUsuario,
    ServicoHorario? sh,
    StatusAgendamento status, {
    String? observacoes,
  }) {
    if (sh == null) return null;

    if (status != StatusAgendamento.cancelado) {
      final i = servicoHorarios.indexWhere((x) => x.id == sh.id);
      servicoHorarios[i] = sh.copyWith(status: StatusServicoHorario.reservado);
    }

    // Pedido feito alguns dias antes do atendimento (nunca no futuro).
    final inicio = _inicio(sh);
    var solicitacao = inicio.subtract(
      Duration(days: 2 + _aleatorio.nextInt(8)),
    );
    if (solicitacao.isAfter(agora)) {
      solicitacao = agora.subtract(const Duration(hours: 5));
    }

    final agendamento = Agendamento(
      id: _novoId(),
      idUsuario: idUsuario,
      idServicoHorario: sh.id,
      status: status,
      dataSolicitacao: solicitacao,
      observacoes: observacoes,
      // Sorteio à parte (não usa o `_aleatorio`), para não mudar o resto
      // dos dados de exemplo.
      codigoCheckin:
          CheckinQr.novoCodigo(), // proposta: ainda não está no banco
    );
    agendamentos.add(agendamento);
    return agendamento;
  }

  /// Deixa o limite de vagas igual às vagas já usadas (serviço esgotado).
  void _definirVagasComoEsgotado(int idOferta) {
    final i = ofertas.indexWhere((o) => o.id == idOferta);
    final o = ofertas[i];
    ofertas[i] = InstituicaoServico(
      id: o.id,
      idInstituicao: o.idInstituicao,
      idServico: o.idServico,
      tipoCusto: o.tipoCusto,
      valor: o.valor,
      publicoAtendido: o.publicoAtendido,
      formaContato: o.formaContato,
      vagasSemestre: _ocupadas(idOferta),
    );
  }
}
