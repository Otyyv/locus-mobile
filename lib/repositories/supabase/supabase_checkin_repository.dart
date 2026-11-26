import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/mock_database.dart';
import '../../models/enums.dart';
import '../../utils/checkin_qr.dart';
import '../../utils/formatadores.dart';
import '../agendamento_repository.dart';
import '../checkin_repository.dart';
import '../repository_exception.dart';
import 'supabase_erros.dart';

/// Check-in por QR Code no Supabase (passo 4 de
/// docs/propostas/checkin-qrcode.md). As regras ficam na função
/// `fazer_checkin` do supabase/schema.sql, com as mesmas mensagens do mock.
///
/// Demonstração: os avisos continuam no mock do app, então o aviso de
/// "check-in feito" vai para o [_espelho] (o banco em memória).
class SupabaseCheckinRepository implements CheckinRepository {
  SupabaseCheckinRepository(this._cliente, this._agendamentos, this._espelho);

  final SupabaseClient _cliente;

  /// Usado para montar o atendimento completo depois do check-in.
  final AgendamentoRepository _agendamentos;
  final MockDatabase _espelho;

  /// Mesma mensagem do mock e do banco, para QR que não é do Vitta.
  static const qrInvalido =
      'QR Code inválido. Peça para o paciente abrir o QR pelo app.';

  @override
  Future<ResultadoCheckin> registrar({
    required int idInstituicaoServico,
    required String conteudoQr,
  }) async {
    // QR de outra coisa (um site, um boleto...): nem precisa ir ao banco.
    final leitura = CheckinQr.ler(conteudoQr);
    if (leitura == null) throw const RepositoryException(qrInvalido);

    final jaTinhaFeito = await chamarSupabase(
      () async => await _cliente.rpc(
        'fazer_checkin',
        params: {
          'p_id_instituicao_servico': idInstituicaoServico,
          'p_id_agendamento': leitura.idAgendamento,
          'p_codigo': leitura.codigo,
        },
      ) as bool,
    );

    final atendimento = await _agendamentos.buscar(leitura.idAgendamento);
    if (!jaTinhaFeito) {
      final chegou = atendimento.agendamento.dataCheckin;
      _espelho.criarAviso(
        atendimento.paciente.id,
        TipoAviso.atendimento,
        'Check-in feito às ${Formatadores.hora(chegou ?? DateTime.now())} em '
        '${atendimento.servico.nome}. Aguarde ser chamado(a).',
      );
    }
    return ResultadoCheckin(
      atendimento: atendimento,
      jaTinhaFeito: jaTinhaFeito,
    );
  }
}
