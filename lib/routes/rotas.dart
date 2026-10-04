/// Caminhos (URLs internas) de todas as telas, em um só lugar.
class Rotas {
  Rotas._();

  static const login = '/login';
  static const cadastro = '/cadastro';
  static const designSystem = '/design-system';

  // Área do paciente (abas)
  static const pacienteInicio = '/paciente/inicio';
  static const pacienteServicos = '/paciente/servicos';
  static const pacienteAgendamentos = '/paciente/agendamentos';
  static const pacientePerfil = '/paciente/perfil';

  // Área do prestador (abas)
  static const prestadorAgenda = '/prestador/agenda';
  static const prestadorListaEspera = '/prestador/lista-espera';
  static const prestadorAvisos = '/prestador/avisos';
  static const prestadorPerfil = '/prestador/perfil';
}
