import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../providers/sessao_provider.dart';
import '../../repositories/checkin_repository.dart';
import '../../repositories/repository_exception.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/formatadores.dart';
import '../../widgets/locus_card.dart';

/// Quem lê o QR: recebe a função que deve ser chamada com o texto lido.
/// No app é a câmera ([LeitorCamera]); nos testes, um botão "de mentira".
typedef ConstrutorLeitor = Widget Function(
  BuildContext context,
  ValueChanged<String> aoLer,
);

/// Check-in por QR Code: o prestador aponta a câmera para o QR que o
/// paciente mostra no celular. Veja docs/checkin-qrcode.md.
class LerCheckinScreen extends StatefulWidget {
  const LerCheckinScreen({super.key, this.leitor});

  /// Troca a câmera por outro leitor (usado nos testes).
  final ConstrutorLeitor? leitor;

  /// O mesmo QR lido de novo dentro deste tempo é ignorado (a câmera
  /// "vê" o mesmo código várias vezes por segundo).
  static const intervaloMesmoQr = Duration(seconds: 3);

  @override
  State<LerCheckinScreen> createState() => _LerCheckinScreenState();
}

class _LerCheckinScreenState extends State<LerCheckinScreen> {
  bool _processando = false;
  _Resultado? _resultado;
  String? _ultimoQr;
  DateTime? _ultimaLeitura;

  Future<void> _aoLer(String texto) async {
    if (_processando) return;
    final agora = DateTime.now();
    // A câmera vê o mesmo QR várias vezes por segundo. Depois de um
    // resultado bom, ignora o mesmo QR; depois de um erro (ex.: sem
    // conexão), tenta de novo, mas no máximo a cada intervaloMesmoQr.
    final repetido =
        texto == _ultimoQr &&
        _ultimaLeitura != null &&
        (_resultado?.tipo != _TipoResultado.erro ||
            agora.difference(_ultimaLeitura!) <
                LerCheckinScreen.intervaloMesmoQr);
    if (repetido) return;
    _ultimoQr = texto;
    _ultimaLeitura = agora;

    final servico = context.read<SessaoProvider>().servicoDoPrestador;
    if (servico == null) return; // sem serviço não há o que conferir
    final checkin = context.read<CheckinRepository>();

    setState(() => _processando = true);
    _Resultado resultado;
    try {
      final r = await checkin.registrar(
        idInstituicaoServico: servico.id,
        conteudoQr: texto,
      );
      final nome = r.atendimento.paciente.nome;
      final hora = Formatadores.hora(r.atendimento.agendamento.dataCheckin!);
      resultado = r.jaTinhaFeito
          ? _Resultado.aviso('$nome já tinha feito check-in às $hora.')
          : _Resultado.sucesso('$nome chegou às $hora.');
    } on RepositoryException catch (e) {
      resultado = _Resultado.erro(e.mensagem);
    }
    if (!mounted) return; // o prestador pode ter saído da tela
    setState(() {
      _processando = false;
      _resultado = resultado;
    });
  }

  @override
  Widget build(BuildContext context) {
    final construir = widget.leitor ?? (_, aoLer) => LeitorCamera(aoLer: aoLer);

    return Scaffold(
      appBar: AppBar(title: const Text('Check-in por QR Code')),
      body: SafeArea(
        child: Padding(
          padding: AppSpacing.tela,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Aponte a câmera para o QR Code no celular do paciente.',
                style: AppTextStyles.corpo,
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.superficie,
                      border: Border.all(color: AppColors.borda),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: construir(context, _aoLer),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _painel(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _painel() {
    if (_processando) {
      return const LocusCard(
        child: Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: AppSpacing.sm),
            Expanded(child: Text('Conferindo o QR Code...')),
          ],
        ),
      );
    }
    final r = _resultado;
    if (r == null) {
      return LocusCard(
        child: Text(
          'O resultado aparece aqui. Pode ler um QR atrás do outro.',
          style: AppTextStyles.legenda,
        ),
      );
    }
    return LocusCard(
      destaque: r.tipo == _TipoResultado.sucesso,
      corLateral: r.cor,
      child: Row(
        children: [
          Icon(r.icone, color: r.cor),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(r.mensagem, style: AppTextStyles.corpoForte)),
        ],
      ),
    );
  }
}

enum _TipoResultado { sucesso, aviso, erro }

class _Resultado {
  const _Resultado._(this.tipo, this.mensagem);
  const _Resultado.sucesso(String m) : this._(_TipoResultado.sucesso, m);
  const _Resultado.aviso(String m) : this._(_TipoResultado.aviso, m);
  const _Resultado.erro(String m) : this._(_TipoResultado.erro, m);

  final _TipoResultado tipo;
  final String mensagem;

  Color get cor => switch (tipo) {
    _TipoResultado.sucesso => AppColors.verde,
    _TipoResultado.aviso => AppColors.info,
    _TipoResultado.erro => AppColors.erro,
  };

  IconData get icone => switch (tipo) {
    _TipoResultado.sucesso => Icons.how_to_reg,
    _TipoResultado.aviso => Icons.info_outline,
    _TipoResultado.erro => Icons.error_outline,
  };
}

/// Leitor de verdade: a câmera de trás, só para QR Code.
class LeitorCamera extends StatefulWidget {
  const LeitorCamera({super.key, required this.aoLer});

  final ValueChanged<String> aoLer;

  @override
  State<LeitorCamera> createState() => _LeitorCameraState();
}

class _LeitorCameraState extends State<LeitorCamera> {
  final _controle = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    // "normal" (e não noDuplicates): o noDuplicates nunca entrega o mesmo
    // QR de novo, e o prestador não conseguiria repetir a leitura depois
    // de um erro. Os repetidos são filtrados em _aoLer.
    detectionSpeed: DetectionSpeed.normal,
  );

  @override
  void dispose() {
    _controle.dispose(); // desliga a câmera ao sair da tela
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MobileScanner(
      controller: _controle,
      onDetect: (captura) {
        for (final codigo in captura.barcodes) {
          final texto = codigo.rawValue;
          if (texto != null && texto.isNotEmpty) {
            widget.aoLer(texto);
            return;
          }
        }
      },
      errorBuilder: (context, erro) => _ErroCamera(erro),
    );
  }
}

class _ErroCamera extends StatelessWidget {
  const _ErroCamera(this.erro);

  final MobileScannerException erro;

  @override
  Widget build(BuildContext context) {
    final semPermissao =
        erro.errorCode == MobileScannerErrorCode.permissionDenied;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.no_photography_outlined,
              size: 40,
              color: AppColors.textoSecundario,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              semPermissao
                  ? 'O Vitta precisa da câmera para ler o QR Code. '
                        'Permita o acesso nas configurações do celular.'
                  : 'Não foi possível abrir a câmera.',
              style: AppTextStyles.corpo,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
