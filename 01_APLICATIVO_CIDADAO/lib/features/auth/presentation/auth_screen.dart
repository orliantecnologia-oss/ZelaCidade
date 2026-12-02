import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

/// Autenticação do Cidadão: Login (A06), Cadastro sem CPF (A07),
/// Confirmação de telefone (A08) e Recuperação de senha (A09-A10).
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({
    super.key,
    this.initialRegister = false,
    this.returnRoute,
  });

  final bool initialRegister;
  final String? returnRoute;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

enum _AuthViewMode { login, register, verifyPhone, forgotPassword }

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _identifierCtrl =
      TextEditingController(text: 'mariana.oliveira@exemplo.com.br');
  final _passwordCtrl = TextEditingController(text: '123456');
  final _otpCtrl = TextEditingController();

  late _AuthViewMode _mode;
  bool _obscurePassword = true;
  bool _acceptedTerms = false;
  bool _submitting = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialRegister ? _AuthViewMode.register : _AuthViewMode.login;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _identifierCtrl.dispose();
    _passwordCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _errorMsg = null;
    });
    final res = await ref.read(sessionProvider.notifier).signIn(
          identifier: _identifierCtrl.text,
          password: _passwordCtrl.text,
        );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (res is AppError<UserProfile>) {
      await HapticFeedback.heavyImpact();
      setState(() => _errorMsg = res.failure.message);
      return;
    }
    await HapticFeedback.mediumImpact();
    if (!mounted) return;
    context.go(widget.returnRoute ?? '/home');
  }

  Future<void> _submitRegister() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_acceptedTerms) {
      await HapticFeedback.heavyImpact();
      setState(() {
        _errorMsg =
            'Confirme o aceite dos Termos de Uso e da Política de Privacidade.';
      });
      return;
    }
    setState(() {
      _submitting = true;
      _errorMsg = null;
    });
    final res = await ref.read(sessionProvider.notifier).registerCitizen(
          fullName: _nameCtrl.text,
          phone: _phoneCtrl.text,
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
        );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (res is AppError<UserProfile>) {
      await HapticFeedback.heavyImpact();
      setState(() => _errorMsg = res.failure.message);
      return;
    }
    await HapticFeedback.mediumImpact();
    setState(() => _mode = _AuthViewMode.verifyPhone);
  }

  Future<void> _submitOtp() async {
    if (_otpCtrl.text.trim().length < 4) {
      await HapticFeedback.heavyImpact();
      setState(() => _errorMsg = 'Digite o código de 4 ou 6 dígitos enviado.');
      return;
    }
    await HapticFeedback.mediumImpact();
    if (!mounted) return;
    context.go(widget.returnRoute ?? '/home');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Title(
      title: 'Acesso Cidadão • ZelaCidade',
      color: Theme.of(context).colorScheme.primary,
      child: Scaffold(
        appBar: AppBar(
          title: Text(switch (_mode) {
            _AuthViewMode.login => 'Entrar na plataforma',
            _AuthViewMode.register => 'Criar conta cidadã',
            _AuthViewMode.verifyPhone => 'Confirmar celular',
            _AuthViewMode.forgotPassword => 'Recuperar senha',
          }),
        ),
        body: SafeArea(
          child: Scrollbar(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: edgeToEdgeScrollPadding(context, horizontal: 20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: ZelaLogoMark(compact: true)),
                      const SizedBox(height: 18),
                      if (_mode == _AuthViewMode.login ||
                          _mode == _AuthViewMode.register)
                        _buildModeSwitcher(tokens),
                      const SizedBox(height: 16),
                      if (_errorMsg != null) ...[
                        _ErrorBanner(message: _errorMsg!),
                        const SizedBox(height: 14),
                      ],
                      Form(
                        key: _formKey,
                        child: switch (_mode) {
                          _AuthViewMode.login => _buildLoginForm(tokens),
                          _AuthViewMode.register => _buildRegisterForm(tokens),
                          _AuthViewMode.verifyPhone => _buildVerifyPhoneForm(tokens),
                          _AuthViewMode.forgotPassword =>
                            _buildForgotPasswordForm(tokens),
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModeSwitcher(AppBrandTokens tokens) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              label: 'Já tenho conta',
              selected: _mode == _AuthViewMode.login,
              onTap: () => setState(() {
                _mode = _AuthViewMode.login;
                _errorMsg = null;
              }),
            ),
          ),
          Expanded(
            child: _SegmentButton(
              label: 'Criar conta',
              selected: _mode == _AuthViewMode.register,
              onTap: () => setState(() {
                _mode = _AuthViewMode.register;
                _errorMsg = null;
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginForm(AppBrandTokens tokens) {
    return AppCard(
      elevated: true,
      radius: 22,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Acesse seus protocolos',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            'Use seu telefone celular ou e-mail cadastrado.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 18),
          TextFormField(
            controller: _identifierCtrl,
            textInputAction: TextInputAction.next,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.username],
            decoration: const InputDecoration(
              labelText: 'Telefone ou e-mail',
              hintText: 'nome@exemplo.com.br',
              prefixIcon: Icon(LucideIcons.user, size: 18),
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Informe seu telefone ou e-mail'
                : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _passwordCtrl,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            onFieldSubmitted: (_) => _submitLogin(),
            decoration: InputDecoration(
              labelText: 'Senha',
              prefixIcon: const Icon(LucideIcons.lock, size: 18),
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Mostrar senha' : 'Ocultar senha',
                icon: Icon(
                  _obscurePassword ? LucideIcons.eye : LucideIcons.eyeOff,
                  size: 18,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            validator: (v) =>
                (v == null || v.length < 4) ? 'Informe sua senha' : null,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => setState(() {
                _mode = _AuthViewMode.forgotPassword;
                _errorMsg = null;
              }),
              child: const Text('Esqueci minha senha'),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 52),
              shape: const StadiumBorder(),
            ),
            onPressed: _submitting ? null : _submitLogin,
            child: Text(_submitting ? 'Entrando...' : 'Entrar'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
              shape: const StadiumBorder(),
            ),
            onPressed: _submitting
                ? null
                : () {
                    _identifierCtrl.text = 'mariana.oliveira@exemplo.com.br';
                    _passwordCtrl.text = '123456';
                    _submitLogin();
                  },
            icon: const Icon(LucideIcons.sparkles, size: 16),
            label: const Text('Entrar no modo demonstração (Mariana)'),
          ),
          const SizedBox(height: 10),
          Text(
            'Acesso rápido de demonstração para Itaperuna-RJ ou use sua própria conta.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildRegisterForm(AppBrandTokens tokens) {
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Cadastro rápido do morador',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            'Pedimos apenas o essencial — não exigimos CPF.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 18),
          TextFormField(
            controller: _nameCtrl,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            decoration: const InputDecoration(
              labelText: 'Nome completo',
              hintText: 'Ex.: Mariana Oliveira',
              prefixIcon: Icon(LucideIcons.user, size: 18),
            ),
            validator: (v) => (v == null || v.trim().length < 3)
                ? 'Informe seu nome completo'
                : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _phoneCtrl,
            textInputAction: TextInputAction.next,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            inputFormatters: [PhoneBrInputFormatter()],
            decoration: const InputDecoration(
              labelText: 'Telefone celular (com DDD)',
              hintText: '(22) 99999-9999',
              prefixIcon: Icon(LucideIcons.phone, size: 18),
            ),
            validator: (v) {
              final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
              return digits.length < 10 ? 'Informe um celular válido' : null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _emailCtrl,
            textInputAction: TextInputAction.next,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
              labelText: 'E-mail (para recuperação e notificações)',
              hintText: 'nome@exemplo.com.br',
              prefixIcon: Icon(LucideIcons.mail, size: 18),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _passwordCtrl,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitRegister(),
            decoration: InputDecoration(
              labelText: 'Criar senha',
              helperText: 'Use ao menos 6 caracteres.',
              prefixIcon: const Icon(LucideIcons.lock, size: 18),
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Mostrar senha' : 'Ocultar senha',
                icon: Icon(
                  _obscurePassword ? LucideIcons.eye : LucideIcons.eyeOff,
                  size: 18,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            validator: (v) => (v == null || v.length < 6)
                ? 'Escolha uma senha com pelo menos 6 caracteres'
                : null,
          ),
          const SizedBox(height: 14),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _acceptedTerms,
            onChanged: (v) {
              HapticFeedback.selectionClick();
              setState(() => _acceptedTerms = v ?? false);
            },
            title: Text(
              'Li e aceito os Termos de Uso e o Aviso de Privacidade (LGPD).',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: tokens.textPrimary,
                  ),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              TextButton(
                onPressed: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  context.push('/legal?tab=1');
                },
                child: const Text('Ler Termos de Uso'),
              ),
              TextButton(
                onPressed: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  context.push('/legal?tab=2');
                },
                child: const Text('Política de Privacidade'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: _submitting ? null : _submitRegister,
            child: Text(_submitting ? 'Criando conta...' : 'Criar conta'),
          ),
        ],
      ),
    );
  }

  Widget _buildVerifyPhoneForm(AppBrandTokens tokens) {
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Confirme seu celular',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            'Digite o código enviado para ${_phoneCtrl.text.orPlaceholder('seu celular')}. No modo piloto, informe 123456.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 18),
          TextFormField(
            controller: _otpCtrl,
            autofocus: true,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitOtp(),
            decoration: const InputDecoration(
              labelText: 'Código de confirmação',
              hintText: '123456',
              prefixIcon: Icon(LucideIcons.shieldCheck, size: 18),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _submitOtp,
            child: const Text('Confirmar código'),
          ),
        ],
      ),
    );
  }

  Widget _buildForgotPasswordForm(AppBrandTokens tokens) {
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Recuperação segura de acesso',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            'Informe o telefone ou e-mail cadastrado para receber o código de redefinição.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 18),
          TextFormField(
            controller: _identifierCtrl,
            autofocus: true,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Telefone ou e-mail cadastrado',
              hintText: 'nome@exemplo.com.br',
            ),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () {
              HapticFeedback.mediumImpact();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Instruções enviadas ao seu contato cadastrado.',
                  ),
                ),
              );
              setState(() => _mode = _AuthViewMode.login);
            },
            child: const Text('Enviar código de recuperação'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => setState(() => _mode = _AuthViewMode.login),
            child: const Text('Voltar para login'),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AppPressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: label,
      minSize: 48,
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? tokens.surfaceElevated : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: selected
                    ? Theme.of(context).colorScheme.primary
                    : tokens.textSecondary,
              ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tokens.dangerBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: tokens.danger.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(LucideIcons.triangleAlert, size: 18, color: tokens.danger),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: tokens.danger, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
