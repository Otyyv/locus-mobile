import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/enums.dart';
import '../../providers/sessao_provider.dart';
import '../../repositories/repository_exception.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/validadores.dart';
import '../../widgets/fundo_brilho.dart';
import '../../widgets/locus_button.dart';
import '../../widgets/locus_filter_chip.dart';
import '../../widgets/locus_text_field.dart';
import '../../widgets/mensagem_erro.dart';

/// Cadastro de PACIENTE. Prestadores são cadastrados pela clínica.
class CadastroScreen extends StatefulWidget {
  const CadastroScreen({super.key});

  @override
  State<CadastroScreen> createState() => _CadastroScreenState();
}

class _CadastroScreenState extends State<CadastroScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _telefone = TextEditingController();
  final _senha = TextEditingController();
  final _confirmarSenha = TextEditingController();

  TipoUsuario _tipo = TipoUsuario.comunidadeExterna;
  bool _carregando = false;
  String? _erro;

  @override
  void dispose() {
    for (final c in [_nome, _email, _telefone, _senha, _confirmarSenha]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _cadastrar() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      await context.read<SessaoProvider>().cadastrar(
        nome: _nome.text,
        email: _email.text,
        telefone: _telefone.text,
        senha: _senha.text,
        tipoUsuario: _tipo,
      );
      // Cadastro já faz login: o go_router leva para a área do paciente.
    } on RepositoryException catch (e) {
      if (mounted) setState(() => _erro = e.mensagem);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Scaffold e AppBar transparentes para o brilho de fundo aparecer.
    return FundoBrilho(
      child: Scaffold(
        backgroundColor: AppColors.transparente,
        appBar: AppBar(
          title: const Text('Criar conta'),
          backgroundColor: AppColors.transparente,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Cadastre-se para agendar atendimentos nas clínicas-escola.',
                    style: AppTextStyles.corpo,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  LocusTextField(
                    label: 'Nome completo',
                    dica: 'Maria da Silva',
                    controller: _nome,
                    acaoTeclado: TextInputAction.next,
                    validator: Validadores.nome,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  LocusTextField(
                    label: 'E-mail',
                    dica: 'voce@email.com',
                    controller: _email,
                    tipoTeclado: TextInputType.emailAddress,
                    acaoTeclado: TextInputAction.next,
                    validator: Validadores.email,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  LocusTextField(
                    label: 'Telefone (WhatsApp)',
                    dica: '(81) 99999-9999',
                    controller: _telefone,
                    tipoTeclado: TextInputType.phone,
                    acaoTeclado: TextInputAction.next,
                    validator: Validadores.telefone,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  LocusTextField(
                    label: 'Senha',
                    controller: _senha,
                    senha: true,
                    acaoTeclado: TextInputAction.next,
                    validator: Validadores.senha,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  LocusTextField(
                    label: 'Confirmar senha',
                    controller: _confirmarSenha,
                    senha: true,
                    acaoTeclado: TextInputAction.done,
                    validator: (v) =>
                        v != _senha.text ? 'As senhas não conferem.' : null,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('VOCÊ É', style: AppTextStyles.rotulo),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final tipo in TipoUsuario.tiposPaciente)
                        LocusFilterChip(
                          label: tipo.label,
                          selecionado: tipo == _tipo,
                          onTap: () => setState(() => _tipo = tipo),
                        ),
                    ],
                  ),
                  if (_erro != null) ...[
                    const SizedBox(height: AppSpacing.lg),
                    MensagemErro(_erro!),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  LocusButton(
                    label: 'Criar conta',
                    carregando: _carregando,
                    onPressed: _cadastrar,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
