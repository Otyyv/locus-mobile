import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/sessao_provider.dart';
import '../../routes/rotas.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/locus_button.dart';
import '../../widgets/locus_card.dart';

/// Perfil do usuário logado (usado pelo paciente e pelo prestador).
class PerfilScreen extends StatelessWidget {
  const PerfilScreen({super.key});

  Future<void> _confirmarSaida(BuildContext context) async {
    final sair = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sair da conta?'),
        content: const Text('Você precisará entrar novamente para usar o app.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Voltar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (sair == true && context.mounted) {
      await context.read<SessaoProvider>().sair();
      // O go_router percebe o logout e volta para o login.
    }
  }

  @override
  Widget build(BuildContext context) {
    // watch: reconstrói a tela se a sessão mudar.
    final sessao = context.watch<SessaoProvider>();
    final usuario = sessao.usuario;
    if (usuario == null) return const SizedBox.shrink(); // saindo...

    final profissional = sessao.profissional;
    final servico = sessao.servicoDoPrestador;

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: ListView(
        padding: AppSpacing.tela,
        children: [
          // Avatar contornado com as iniciais (estilo do Figma).
          Center(
            child: Container(
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.superficieAlta,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.texto, width: 2),
              ),
              child: Text(
                _iniciais(usuario.nome),
                style: AppTextStyles.tituloGrande,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            usuario.nome,
            style: AppTextStyles.titulo,
            textAlign: TextAlign.center,
          ),
          Text(
            profissional?.tipoVinculo.label ?? usuario.tipoUsuario.label,
            style: AppTextStyles.legenda,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          LocusCard(
            child: Column(
              children: [
                _Linha(Icons.mail_outline, 'E-mail', usuario.email),
                _Linha(Icons.phone_outlined, 'Telefone', usuario.telefone),
                _Linha(
                  Icons.badge_outlined,
                  'Tipo de usuário',
                  usuario.tipoUsuario.label,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          // Editar perfil: nome, telefone e senha.
          LocusCard(
            onTap: () => context.push(Rotas.editarPerfil),
            child: Row(
              children: [
                const Icon(Icons.edit_outlined, color: AppColors.verde),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Editar dados e senha',
                    style: AppTextStyles.corpo,
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.textoSecundario,
                ),
              ],
            ),
          ),
          if (profissional != null && servico != null) ...[
            const SizedBox(height: AppSpacing.md),
            LocusCard(
              child: Column(
                children: [
                  _Linha(
                    Icons.medical_services_outlined,
                    'Serviço',
                    servico.servico.nome,
                  ),
                  _Linha(
                    Icons.school_outlined,
                    'Vínculo',
                    profissional.tipoVinculo.label,
                  ),
                  _Linha(
                    Icons.verified_outlined,
                    'Registro',
                    profissional.registroProfissional,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          // Login seguro: acesso com a digital.
          const _CartaoBiometria(),
          const SizedBox(height: AppSpacing.md),
          LocusCard(
            onTap: () => context.push(Rotas.designSystem),
            child: Row(
              children: [
                const Icon(Icons.palette_outlined, color: AppColors.verde),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Design system (demonstração)',
                    style: AppTextStyles.corpo,
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.textoSecundario,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          LocusButton.secundario(
            label: 'Sair',
            icone: Icons.logout,
            onPressed: () => _confirmarSaida(context),
          ),
        ],
      ),
    );
  }

  /// "Maria Silva Santos" -> "MS"
  static String _iniciais(String nome) {
    final partes = nome.trim().split(RegExp(r'\s+'));
    final primeira = partes.first[0];
    final ultima = partes.length > 1 ? partes.last[0] : '';
    return (primeira + ultima).toUpperCase();
  }
}

/// Interruptor "Entrar com a digital". Some se o aparelho não tiver
/// biometria cadastrada.
class _CartaoBiometria extends StatefulWidget {
  const _CartaoBiometria();

  @override
  State<_CartaoBiometria> createState() => _CartaoBiometriaState();
}

class _CartaoBiometriaState extends State<_CartaoBiometria> {
  late final Future<bool> _disponivel;
  bool _alterando = false;

  @override
  void initState() {
    super.initState();
    _disponivel = context.read<SessaoProvider>().biometriaDisponivel();
  }

  Future<void> _alterar(bool ativar) async {
    final sessao = context.read<SessaoProvider>();
    final mensageiro = ScaffoldMessenger.of(context);
    setState(() => _alterando = true);
    final ok = await sessao.definirBiometria(ativar);
    if (!mounted) return;
    setState(() => _alterando = false);
    if (!ok) {
      mensageiro.showSnackBar(
        const SnackBar(
          content: Text('Não foi possível confirmar sua digital.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ativa = context.watch<SessaoProvider>().biometriaAtiva;
    return FutureBuilder<bool>(
      future: _disponivel,
      builder: (context, snapshot) {
        if (snapshot.data != true) return const SizedBox.shrink();
        return LocusCard(
          child: Row(
            children: [
              const Icon(Icons.fingerprint, color: AppColors.verde),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Entrar com a digital', style: AppTextStyles.corpo),
                    Text(
                      'Ao reabrir o app, desbloqueie com a digital.',
                      style: AppTextStyles.legenda,
                    ),
                  ],
                ),
              ),
              Switch(value: ativa, onChanged: _alterando ? null : _alterar),
            ],
          ),
        );
      },
    );
  }
}

/// Linha "ícone + rótulo + valor" dentro dos cartões do perfil.
class _Linha extends StatelessWidget {
  const _Linha(this.icone, this.rotulo, this.valor);

  final IconData icone;
  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Icon(icone, color: AppColors.textoSecundario, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rotulo.toUpperCase(), style: AppTextStyles.rotulo),
                Text(valor, style: AppTextStyles.corpo),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
