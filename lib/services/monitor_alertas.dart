import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/mock_database.dart';
import '../models/enums.dart';
import '../models/usuario.dart';
import '../models/visoes/agendamento_detalhado.dart';
import '../repositories/agendamento_repository.dart';
import '../utils/alertas_atendimento.dart';
import 'lembretes.dart';

/// Alertas com som e vibração que vêm de OUTRO celular, pelo Supabase
/// Realtime (Broadcast):
/// - prestador: "o paciente chegou" (o paciente tocou em "Cheguei");
/// - paciente: "check-in confirmado" (o prestador leu o QR), com o tempo
///   de espera até o atendimento.
///
/// O Broadcast não grava nada no banco e não precisa de migração: cada
/// celular "ouve" o seu canal (o do serviço, para o prestador; o do
/// paciente, para o paciente) e o outro celular manda uma mensagem curta
/// com o número do agendamento. Quem recebe busca o atendimento no banco e
/// confere se é mesmo dele antes de tocar o alerta.
///
/// Funciona com o app aberto ou em segundo plano há pouco tempo. Com o
/// app fechado o Android encerra a conexão; para isso seria preciso um
/// servidor de push (Firebase), que o projeto ainda não tem.
class MonitorAlertas {
  MonitorAlertas(
    this._cliente,
    this._agendamentos,
    this._alerta,
    this._espelho, {
    DateTime Function()? relogio,
  }) : _agora = relogio ?? DateTime.now;

  final SupabaseClient _cliente;
  final AgendamentoRepository _agendamentos;
  final AlertaImediato _alerta;

  /// Avisos dentro do app (ainda no mock): o alerta recebido também vira
  /// um aviso na aba Avisos.
  final MockDatabase _espelho;
  final DateTime Function() _agora;

  RealtimeChannel? _canal;
  String? _nomeCanal;
  Usuario? _usuario;
  int? _idOfertaPrestador;

  /// Cada alerta toca uma vez só, mesmo que a mensagem chegue repetida.
  final _jaAlertados = <int>{};

  /// Começa a ouvir o canal de quem acabou de entrar.
  Future<void> iniciar(Usuario usuario, {int? idOfertaPrestador}) async {
    // A sessão avisa várias vezes; só reconecta se a pessoa mudou.
    if (_usuario?.id == usuario.id && _idOfertaPrestador == idOfertaPrestador) {
      return;
    }
    // Tudo antes do primeiro await, para duas chamadas seguidas não
    // abrirem dois canais.
    final antigo = _canal;
    _canal = null;
    _nomeCanal = null;
    _usuario = usuario;
    _idOfertaPrestador = idOfertaPrestador;

    final nome = usuario.tipoUsuario.isPrestador
        ? (idOfertaPrestador == null ? null : canalDoServico(idOfertaPrestador))
        : canalDoPaciente(usuario.id);
    if (nome != null) {
      _nomeCanal = nome;
      _canal = _cliente
          .channel(nome)
          .onBroadcast(event: eventoAlerta, callback: _aoReceber)
          .subscribe();
    }
    if (antigo != null) await _remover(antigo);
    await _alerta.pedirPermissao();
  }

  /// Para de ouvir (ao sair da conta).
  Future<void> parar() async {
    _usuario = null;
    _idOfertaPrestador = null;
    final canal = _canal;
    _canal = null;
    _nomeCanal = null;
    if (canal != null) await _remover(canal);
  }

  /// Paciente tocou em "Cheguei": avisa os prestadores do serviço.
  /// Lança exceção se não conseguir mandar (sem internet, por exemplo).
  Future<void> avisarChegada(AgendamentoDetalhado a) =>
      _enviar(canalDoServico(a.oferta.id), mensagemAlerta(tipoChegada, a.id));

  /// Prestador leu o QR: avisa o celular do paciente.
  Future<void> avisarCheckin(AgendamentoDetalhado a) => _enviar(
    canalDoPaciente(a.paciente.id),
    mensagemAlerta(tipoCheckin, a.id),
  );

  Future<void> _enviar(String nome, Map<String, dynamic> mensagem) async {
    // Já está ouvindo este canal: manda por ele mesmo.
    final atual = _canal;
    if (atual != null && _nomeCanal == nome) {
      await atual.sendBroadcastMessage(event: eventoAlerta, payload: mensagem);
      return;
    }
    final canal = _cliente.channel(nome);
    final pronto = Completer<void>();
    canal.subscribe((status, erro) {
      if (pronto.isCompleted) return;
      if (status == RealtimeSubscribeStatus.subscribed) {
        pronto.complete();
      } else if (status == RealtimeSubscribeStatus.channelError ||
          status == RealtimeSubscribeStatus.timedOut ||
          status == RealtimeSubscribeStatus.closed) {
        pronto.completeError(erro ?? StateError('canal $status'));
      }
    });
    try {
      await pronto.future.timeout(const Duration(seconds: 8));
      await canal.sendBroadcastMessage(event: eventoAlerta, payload: mensagem);
      // Dá tempo de a mensagem sair antes de fechar o canal.
      await Future<void>.delayed(const Duration(milliseconds: 500));
    } finally {
      await _remover(canal);
    }
  }

  Future<void> _aoReceber(Map<String, dynamic> recebido) async {
    final usuario = _usuario;
    final mensagem = lerMensagemAlerta(recebido);
    if (usuario == null || mensagem == null) return;
    try {
      final atendimento = await _agendamentos.buscar(mensagem.idAgendamento);
      final alerta = alertaParaMudanca(
        atendimento: atendimento,
        chegadaNova: mensagem.tipo == tipoChegada,
        checkinNovo: mensagem.tipo == tipoCheckin,
        usuario: usuario,
        idOfertaPrestador: _idOfertaPrestador,
        agora: _agora(),
      );
      if (alerta == null || !_jaAlertados.add(alerta.id)) return;
      _espelho.criarAviso(usuario.id, TipoAviso.atendimento, alerta.texto);
      await _alerta.alertar(
        id: alerta.id,
        titulo: alerta.titulo,
        texto: alerta.texto,
      );
    } on Object catch (e) {
      debugPrint('Alerta não mostrado: $e');
    }
  }

  Future<void> _remover(RealtimeChannel canal) async {
    try {
      await _cliente.removeChannel(canal);
    } on Object catch (e) {
      debugPrint('Não foi possível fechar o canal de alertas: $e');
    }
  }
}
