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
import '../models/visoes/agendamento_detalhado.dart';
import '../models/visoes/horario_vaga.dart';
import '../models/visoes/item_lista_espera.dart';
import '../models/visoes/servico_oferta.dart';
import '../repositories/repository_exception.dart';

/// "Banco de dados" em memória usado pelos repositórios MOCK.
///
/// Simula um banco de dados: guarda as tabelas em listas e
/// oferece buscas e "joins". Tudo some quando o app é fechado.
/// Os dados iniciais vêm de `dados_exemplo.dart`.
class MockDatabase {
  MockDatabase({
    required this.instituicao,
    required this.servicos,
    required this.ofertas,
    required this.profissionais,
    required this.horarios,
    required this.servicoHorarios,
    required this.usuarios,
    required this.senhas,
    required this.agendamentos,
    required this.listaEspera,
    required this.avisos,
  });

  final Instituicao instituicao;
  final List<Servico> servicos;
  final List<InstituicaoServico> ofertas;
  final List<Profissional> profissionais;
  final List<HorarioDisponivel> horarios;
  final List<ServicoHorario> servicoHorarios;
  final List<Usuario> usuarios;

  /// id_usuario -> senha. Só existe no mock! No backend real a senha fica
  /// criptografada no servidor e nunca chega ao app.
  final Map<int, String> senhas;
  final List<Agendamento> agendamentos;
  final List<ListaEspera> listaEspera;
  final List<Aviso> avisos;

  // ---------------------------------------------------------------------
  // Simulação de rede
  // ---------------------------------------------------------------------

  /// Atraso de cada chamada, para as telas mostrarem "carregando".
  static Duration atraso = const Duration(milliseconds: 600);

  /// Mude para `true` para testar as telas de erro.
  static bool simularFalhaDeRede = false;

  Future<void> simularRede() async {
    await Future.delayed(atraso);
    if (simularFalhaDeRede) {
      throw const RepositoryException(
        'Não foi possível conectar. Verifique sua internet e tente novamente.',
      );
    }
  }

  // Gerador de ids para registros novos (o banco real faz isso sozinho).
  int _proximoId = 100000;
  int novoId() => _proximoId++;

  /// Id de um paciente que se cadastra pelo app.
  ///
  /// Com o Supabase, esse id vai para o banco compartilhado. Um contador
  /// recomeçaria em 100000 a cada abertura do app, e dois celulares dariam
  /// o mesmo id a pessoas diferentes (uma veria os agendamentos da outra).
  /// Por isso é sorteado, longe dos dados de exemplo (< 500000) e dos
  /// perfis do Google (500000 em diante), e cabe no `int` do Postgres.
  int novoIdUsuarioCadastrado() {
    while (true) {
      final id = primeiroIdCadastro +
          _sorteio.nextInt(ultimoIdCadastro - primeiroIdCadastro);
      if (!usuarios.any((u) => u.id == id)) return id;
    }
  }

  static const primeiroIdCadastro = 10000000;
  static const ultimoIdCadastro = 2000000000;
  static final _sorteio = Random.secure();

  // ---------------------------------------------------------------------
  // Buscas por id
  // ---------------------------------------------------------------------

  T _buscar<T>(List<T> lista, bool Function(T) teste, String nome) {
    for (final item in lista) {
      if (teste(item)) return item;
    }
    throw RepositoryException('$nome não encontrado.');
  }

  InstituicaoServico oferta(int id) =>
      _buscar(ofertas, (o) => o.id == id, 'Serviço');
  Servico servico(int id) => _buscar(servicos, (s) => s.id == id, 'Serviço');
  HorarioDisponivel horario(int id) =>
      _buscar(horarios, (h) => h.id == id, 'Horário');
  ServicoHorario servicoHorario(int id) =>
      _buscar(servicoHorarios, (sh) => sh.id == id, 'Horário');
  Usuario usuario(int id) => _buscar(usuarios, (u) => u.id == id, 'Usuário');
  Agendamento agendamento(int id) =>
      _buscar(agendamentos, (a) => a.id == id, 'Agendamento');
  ListaEspera entradaFila(int id) =>
      _buscar(listaEspera, (e) => e.id == id, 'Lista de espera');

  Profissional? profissional(int? id) {
    for (final p in profissionais) {
      if (p.id == id) return p;
    }
    return null;
  }

  // ---------------------------------------------------------------------
  // Atualizações (os modelos são imutáveis: trocamos o item da lista)
  // ---------------------------------------------------------------------

  void _substituir<T>(List<T> lista, bool Function(T) teste, T novo) {
    final i = lista.indexWhere(teste);
    lista[i] = novo;
  }

  void atualizarServicoHorario(ServicoHorario novo) =>
      _substituir(servicoHorarios, (x) => x.id == novo.id, novo);
  void atualizarAgendamento(Agendamento novo) =>
      _substituir(agendamentos, (x) => x.id == novo.id, novo);
  void atualizarEntradaFila(ListaEspera novo) =>
      _substituir(listaEspera, (x) => x.id == novo.id, novo);
  void atualizarAviso(Aviso novo) =>
      _substituir(avisos, (x) => x.id == novo.id, novo);

  /// Copia para cá o novo status de um horário que mudou no Supabase.
  /// A lista de espera continua aqui no mock e confere os horários livres
  /// por esta lista. Se o horário não existir aqui, não faz nada.
  void espelharStatusHorario(
    int idServicoHorario,
    StatusServicoHorario status,
  ) {
    final i = servicoHorarios.indexWhere((x) => x.id == idServicoHorario);
    if (i >= 0) {
      servicoHorarios[i] = servicoHorarios[i].copyWith(status: status);
    }
  }

  // ---------------------------------------------------------------------
  // Consultas usadas pelas regras de negócio
  // ---------------------------------------------------------------------

  /// Id do serviço ofertado a que um agendamento pertence.
  int ofertaDoAgendamento(Agendamento a) =>
      servicoHorario(a.idServicoHorario).idInstituicaoServico;

  /// Vagas do semestre já usadas (cancelados devolvem a vaga).
  int vagasOcupadas(int idInstituicaoServico) => agendamentos
      .where(
        (a) =>
            a.status != StatusAgendamento.cancelado &&
            ofertaDoAgendamento(a) == idInstituicaoServico,
      )
      .length;

  /// Fila atual do serviço, na ordem de chegada.
  List<ListaEspera> fila(int idInstituicaoServico) {
    return listaEspera
        .where(
          (e) =>
              e.idInstituicaoServico == idInstituicaoServico &&
              e.status.isNaFila,
        )
        .toList()
      ..sort((a, b) => a.dataEntrada.compareTo(b.dataEntrada));
  }

  // ---------------------------------------------------------------------
  // Montagem dos objetos de tela ("joins")
  // ---------------------------------------------------------------------

  ServicoOferta montarOferta(InstituicaoServico o) => ServicoOferta(
    servico: servico(o.idServico),
    oferta: o,
    profissionais: profissionais
        .where((p) => p.idInstituicaoServico == o.id)
        .toList(),
    vagasOcupadas: vagasOcupadas(o.id),
    pessoasNaFila: fila(o.id).length,
  );

  HorarioVaga montarHorarioVaga(ServicoHorario sh) => HorarioVaga(
    servicoHorario: sh,
    horario: horario(sh.idHorario),
    profissional: profissional(sh.idProfissional),
  );

  AgendamentoDetalhado montarAgendamento(Agendamento a) {
    final sh = servicoHorario(a.idServicoHorario);
    final o = oferta(sh.idInstituicaoServico);
    return AgendamentoDetalhado(
      agendamento: a,
      horario: horario(sh.idHorario),
      servico: servico(o.idServico),
      oferta: o,
      profissional: profissional(sh.idProfissional),
      paciente: pacienteOuGenerico(a.idUsuario),
    );
  }

  ItemListaEspera montarItemFila(ListaEspera e) {
    final filaAtual = fila(e.idInstituicaoServico);
    return ItemListaEspera(
      entrada: e,
      servico: servico(oferta(e.idInstituicaoServico).idServico),
      paciente: pacienteOuGenerico(e.idUsuario),
      posicao: filaAtual.indexWhere((x) => x.id == e.id) + 1,
    );
  }

  // ---------------------------------------------------------------------
  // Avisos
  // ---------------------------------------------------------------------

  void criarAviso(int idUsuario, TipoAviso tipo, String mensagem) {
    avisos.add(
      Aviso(
        id: novoId(),
        idUsuario: idUsuario,
        tipo: tipo,
        mensagem: mensagem,
        lido: false,
        dataCriacao: DateTime.now(),
      ),
    );
  }

  /// Avisa todos os profissionais do serviço que têm login no app.
  void avisarProfissionais(
    int idInstituicaoServico,
    TipoAviso tipo,
    String mensagem,
  ) {
    for (final p in profissionais) {
      if (p.idInstituicaoServico == idInstituicaoServico &&
          p.idUsuario != null) {
        criarAviso(p.idUsuario!, tipo, mensagem);
      }
    }
  }

  /// Oferece a vaga ao primeiro que está "aguardando" na fila do serviço.
  /// Retorna o paciente avisado, ou `null` se ninguém estava aguardando.
  Usuario? ofertarVagaAoPrimeiroDaFila(int idInstituicaoServico) {
    final aguardando = fila(idInstituicaoServico)
        .where((e) => e.status == StatusListaEspera.aguardando);
    if (aguardando.isEmpty) return null;

    final primeiro = aguardando.first;
    atualizarEntradaFila(
      primeiro.copyWith(status: StatusListaEspera.vagaOfertada),
    );
    avisarVagaOfertada(primeiro.idUsuario, idInstituicaoServico);
    return pacienteOuGenerico(primeiro.idUsuario);
  }

  // Avisos da lista de espera. Ficam aqui porque são usados pelo mock e
  // pelo Supabase (que guarda a fila no banco, mas os avisos ainda no mock).

  String _nomeServicoDaOferta(int idInstituicaoServico) =>
      servico(oferta(idInstituicaoServico).idServico).nome;

  /// Nome do paciente, ou "Paciente N" se ele não está nos dados de exemplo
  /// (ex.: entrou com o Google em outro celular).
  String nomeDoUsuario(int idUsuario) => pacienteOuGenerico(idUsuario).nome;

  /// O paciente, ou um "Paciente N" genérico se ele não está nos dados de
  /// exemplo. Acontece com quem se cadastrou e reabriu o app (a sessão
  /// volta, mas os dados de exemplo são criados de novo e o cadastro some)
  /// ou entrou com o Google em outro celular. Assim as telas não quebram.
  Usuario pacienteOuGenerico(int idUsuario) {
    for (final u in usuarios) {
      if (u.id == idUsuario) return u;
    }
    return Usuario(
      id: idUsuario,
      nome: 'Paciente $idUsuario',
      email: '',
      telefone: '',
      tipoUsuario: TipoUsuario.comunidadeExterna,
    );
  }

  /// Avisa o paciente que entrou na fila (com a posição) e os profissionais.
  void avisarEntradaNaFila(
    int idUsuario,
    int idInstituicaoServico,
    int posicao,
  ) {
    final nomeServico = _nomeServicoDaOferta(idInstituicaoServico);
    criarAviso(
      idUsuario,
      TipoAviso.listaEspera,
      'Você entrou na lista de espera de $nomeServico. '
      'Sua posição: $posicaoº. Avisaremos quando abrir uma vaga.',
    );
    avisarProfissionais(
      idInstituicaoServico,
      TipoAviso.listaEspera,
      'Novo paciente na lista de espera de $nomeServico: '
      '${nomeDoUsuario(idUsuario)}.',
    );
  }

  /// Avisa o paciente que a vaga foi oferecida a ele.
  void avisarVagaOfertada(int idUsuario, int idInstituicaoServico) {
    criarAviso(
      idUsuario,
      TipoAviso.vagaLiberada,
      'Abriu uma vaga em ${_nomeServicoDaOferta(idInstituicaoServico)} '
      'para você! Acesse o serviço e escolha um horário.',
    );
  }

  /// Avisa o paciente que o prestador o tirou da fila.
  void avisarSaidaDaFila(int idUsuario, int idInstituicaoServico) {
    criarAviso(
      idUsuario,
      TipoAviso.listaEspera,
      'Você saiu da lista de espera de '
      '${_nomeServicoDaOferta(idInstituicaoServico)}. Se ainda tiver '
      'interesse, entre na fila de novo pelo app.',
    );
  }
}
