// Enums do domínio.
//
// Cada valor tem:
// - `json`: o texto exato salvo no banco / enviado pela API (snake_case);
// - `label`: o texto amigável mostrado na tela.
// `fromJson` converte o texto da API de volta para o enum.

enum TipoUsuario {
  comunidadeExterna('comunidade_externa', 'Comunidade externa'),
  aluno('aluno', 'Aluno'),
  funcionario('funcionario', 'Funcionário'),
  profissional('profissional', 'Profissional'),
  adminInstitucional('admin_institucional', 'Administrador');

  const TipoUsuario(this.json, this.label);
  final String json;
  final String label;

  /// Prestador de serviço (área "Agenda / Lista de espera").
  bool get isPrestador => this == profissional;

  /// Tipos que o paciente pode escolher no cadastro.
  static const tiposPaciente = [comunidadeExterna, aluno, funcionario];

  static TipoUsuario fromJson(String valor) =>
      values.firstWhere((e) => e.json == valor);
}

/// Especialidade (campo `categoria` de Servico).
enum Categoria {
  psicologia('psicologia', 'Psicologia'),
  fisioterapia('fisioterapia', 'Fisioterapia'),
  estetica('estetica', 'Estética'),
  odontologia('odontologia', 'Odontologia');

  const Categoria(this.json, this.label);
  final String json;
  final String label;

  static Categoria fromJson(String valor) =>
      values.firstWhere((e) => e.json == valor);
}

enum TipoCusto {
  gratuito('gratuito', 'Gratuito'),
  social('social', 'Preço social'),
  pago('pago', 'Pago');

  const TipoCusto(this.json, this.label);
  final String json;
  final String label;

  static TipoCusto fromJson(String valor) =>
      values.firstWhere((e) => e.json == valor);
}

enum TipoVinculo {
  estudante('estudante', 'Estudante'),
  docenteSupervisor('docente_supervisor', 'Docente supervisor');

  const TipoVinculo(this.json, this.label);
  final String json;
  final String label;

  static TipoVinculo fromJson(String valor) =>
      values.firstWhere((e) => e.json == valor);
}

enum StatusServicoHorario {
  disponivel('disponivel', 'Disponível'),
  reservado('reservado', 'Reservado'),
  cancelado('cancelado', 'Fechado');

  const StatusServicoHorario(this.json, this.label);
  final String json;
  final String label;

  static StatusServicoHorario fromJson(String valor) =>
      values.firstWhere((e) => e.json == valor);
}

enum StatusAgendamento {
  agendado('agendado', 'Agendado'),
  confirmado('confirmado', 'Presença confirmada'),
  cancelado('cancelado', 'Cancelado'),
  realizado('realizado', 'Realizado'),
  // proposta: ainda não está no banco
  falta('falta', 'Falta');

  const StatusAgendamento(this.json, this.label);
  final String json;
  final String label;

  /// Agendamento que ainda vai acontecer (ocupa a vaga do paciente).
  bool get isAtivo => this == agendado || this == confirmado;

  static StatusAgendamento fromJson(String valor) =>
      values.firstWhere((e) => e.json == valor);
}

// proposta: ainda não está no banco
enum StatusListaEspera {
  aguardando('aguardando', 'Aguardando'),
  vagaOfertada('vaga_ofertada', 'Vaga ofertada'),
  atendido('atendido', 'Atendido'),
  desistiu('desistiu', 'Desistiu');

  const StatusListaEspera(this.json, this.label);
  final String json;
  final String label;

  /// Ainda está na fila (esperando ou com vaga oferecida).
  bool get isNaFila => this == aguardando || this == vagaOfertada;

  static StatusListaEspera fromJson(String valor) =>
      values.firstWhere((e) => e.json == valor);
}

// proposta: ainda não está no banco
enum TipoAviso {
  confirmacao('confirmacao', 'Confirmação'),
  lembrete('lembrete', 'Lembrete'),
  cancelamento('cancelamento', 'Cancelamento'),
  vagaLiberada('vaga_liberada', 'Vaga liberada'),
  atendimento('atendimento', 'Atendimento'),
  listaEspera('lista_espera', 'Lista de espera');

  const TipoAviso(this.json, this.label);
  final String json;
  final String label;

  static TipoAviso fromJson(String valor) =>
      values.firstWhere((e) => e.json == valor);
}
