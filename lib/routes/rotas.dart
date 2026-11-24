/// Caminhos (URLs internas) de todas as telas, em um só lugar.
class Rotas {
  static const editarPerfil = '/editar-perfil';
  static const desbloquear = '/desbloquear';
  Rotas._();

  static const login = '/login';
  static const cadastro = '/cadastro';
  static const designSystem = '/design-system';

  // Área do paciente (abas)
  static const pacienteInicio = '/paciente/inicio';
  static const pacienteServicos = '/paciente/servicos';
  static const pacienteAgendamentos = '/paciente/agendamentos';
  static const pacientePerfil = '/paciente/perfil';

  // Telas internas do paciente (abrem "por cima", dentro da aba)
  static const pacienteAvisos = '/paciente/inicio/avisos';
  static String servicoDetalhe(int idOferta) => '/paciente/servicos/$idOferta';
  static String servicoHorarios(int idOferta) =>
      '/paciente/servicos/$idOferta/horarios';
  static String agendamentoConfirmar(int idOferta) =>
      '/paciente/servicos/$idOferta/horarios/confirmar';
  static String agendamentoSucesso(int idOferta) =>
      '/paciente/servicos/$idOferta/sucesso';

  // Área do prestador (abas)
  static const prestadorAgenda = '/prestador/agenda';
  static const prestadorListaEspera = '/prestador/lista-espera';
  static const prestadorAvisos = '/prestador/avisos';
  static const prestadorPerfil = '/prestador/perfil';

  // Telas internas do prestador
  static const prestadorHorarios = '/prestador/agenda/horarios';
  static const prestadorCheckin = '/prestador/agenda/checkin';
  static String prestadorAtendimento(int idAgendamento) =>
      '/prestador/agenda/atendimento/$idAgendamento';
}
