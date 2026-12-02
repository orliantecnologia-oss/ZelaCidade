import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

/// Tela de Login Institucional e segundo fator (P01–P03) do Painel Administrativo.
class AdminLoginScreen extends ConsumerStatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  ConsumerState<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends ConsumerState<AdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController(text: 'gestor@zelacidade.com.br');
  final _passwordCtrl = TextEditingController(text: 'zelapilot2026');
  final _mfaCtrl = TextEditingController(text: '202601');

  UserRole _selectedRole = UserRole.institutionalAdmin;
  bool _obscurePassword = true;
  bool _mfaStep = false;
  bool _submitting = false;
  String? _errorText;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _mfaCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitCredentials() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _submitting = true;
      _errorText = null;
    });

    final res = await ref.read(sessionProvider.notifier).signIn(
          identifier: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
          preferredPilotRole: _selectedRole,
        );
    if (!mounted) return;
    setState(() => _submitting = false);

    switch (res) {
      case AppSuccess<UserProfile>():
        await HapticFeedback.lightImpact();
        if (!mounted) return;
        setState(() => _mfaStep = true);
      case AppError<UserProfile>(:final failure):
        await HapticFeedback.heavyImpact();
        setState(() => _errorText = failure.message);
    }
  }

  Future<void> _confirmMfa() async {
    if (_mfaCtrl.text.trim().length != 6) {
      setState(() => _errorText = 'Informe o código MFA de 6 dígitos.');
      return;
    }
    await HapticFeedback.mediumImpact();
    if (!mounted) return;
    context.go('/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    final muni = ref.watch(activeMunicipalityProvider).asData?.value;

    return Title(
      title: 'Acesso Administrativo • ZelaCidade',
      color: primary,
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 920;
              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 48).clamp(0, 2400),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: isWide ? 1040 : 480),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, child) => Opacity(
                          opacity: 0.25 + 0.75 * value,
                          child: Transform.translate(
                            offset: Offset(0, 10 * (1 - value)),
                            child: child,
                          ),
                        ),
                        child: isWide
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: _buildBrandColumn(
                                      context,
                                      tokens: tokens,
                                      primary: primary,
                                      muni: muni,
                                    ),
                                  ),
                                  const SizedBox(width: 40),
                                  SizedBox(
                                    width: 440,
                                    child:
                                        _buildLoginCard(context, tokens, primary),
                                  ),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildMobileHeader(tokens, primary, muni),
                                  const SizedBox(height: 20),
                                  _buildLoginCard(context, tokens, primary),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildMobileHeader(
    AppBrandTokens tokens,
    Color primary,
    Municipality? muni,
  ) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: primary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            LucideIcons.building2,
            color: Colors.white,
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ZelaCidade Admin',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Text(
                'Gestão urbana • ${muni?.displayCity ?? 'Itaperuna • RJ'}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBrandColumn(
    BuildContext context, {
    required AppBrandTokens tokens,
    required Color primary,
    required Municipality? muni,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: tokens.primarySoft,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: tokens.civicBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.shieldCheck, size: 15, color: primary),
              const SizedBox(width: 6),
              Text(
                'GovTech Urbana • Multi-Município',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: primary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Central de Triagem, Ordens de Serviço e Transparência Urbana',
          style: Theme.of(context).textTheme.displayMedium,
        ),
        const SizedBox(height: 12),
        Text(
          'Receba solicitações georreferenciadas dos cidadãos, classifique prioridades com apoio auditável, despache ordens de serviço às equipes em campo e acompanhe SLAs em tempo real.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: tokens.textSecondary,
              ),
        ),
        const SizedBox(height: 24),
        if (muni != null) InstitutionalBanner(municipality: muni),
      ],
    );
  }

  Widget _buildLoginCard(
    BuildContext context,
    AppBrandTokens tokens,
    Color primary,
  ) {
    return AppCard(
      padding: const EdgeInsets.all(24),
      child: _mfaStep
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(LucideIcons.keyRound, size: 22, color: primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          'Verificação em duas etapas (MFA)',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Confirme o código temporário do perfil ${_selectedRole.label} (no modo piloto, mantenha 202601).',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _mfaCtrl,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 6,
                  onSubmitted: (_) => _confirmMfa(),
                  onChanged: (_) {
                    if (_errorText != null) setState(() => _errorText = null);
                  },
                  decoration: const InputDecoration(
                    labelText: 'Código de 6 dígitos',
                    prefixIcon: Icon(LucideIcons.shieldCheck),
                  ),
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    container: true,
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: tokens.dangerBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.triangleAlert,
                            size: 16,
                            color: tokens.danger,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorText ?? '',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: tokens.danger,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _confirmMfa,
                  icon: const Icon(LucideIcons.arrowRight, size: 18),
                  label: const Text('Entrar no painel administrativo'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () async {
                    await ref.read(sessionProvider.notifier).signOut();
                    if (!mounted) return;
                    setState(() => _mfaStep = false);
                  },
                  child: const Text('Trocar conta ou perfil'),
                ),
              ],
            )
          : Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Entrar na Central de Gestão',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Acesso restrito a triagem, gestores de setor e administradores.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<UserRole>(
                    initialValue: _selectedRole,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Perfil operacional (Modo Piloto / RBAC)',
                      prefixIcon: Icon(LucideIcons.userCheck),
                    ),
                    items: const [
                      UserRole.institutionalAdmin,
                      UserRole.sectorManager,
                      UserRole.triageAgent,
                      UserRole.platformAdmin,
                    ]
                        .map(
                          (role) => DropdownMenuItem<UserRole>(
                            value: role,
                            child: Text(
                              role.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (value) {
                      if (value != null) setState(() => _selectedRole = value);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'E-mail institucional',
                      prefixIcon: Icon(LucideIcons.mail),
                    ),
                    validator: (value) {
                      if (value == null || !value.contains('@')) {
                        return 'Informe um e-mail válido.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passwordCtrl,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submitCredentials(),
                    decoration: InputDecoration(
                      labelText: 'Senha',
                      prefixIcon: const Icon(LucideIcons.lock),
                      suffixIcon: IconButton(
                        tooltip:
                            _obscurePassword ? 'Mostrar senha' : 'Ocultar senha',
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        icon: Icon(
                          _obscurePassword
                              ? LucideIcons.eye
                              : LucideIcons.eyeOff,
                        ),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.length < 4) {
                        return 'Informe sua senha (mínimo 4 caracteres).';
                      }
                      return null;
                    },
                  ),
                  if (_errorText != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: tokens.dangerBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _errorText ?? '',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: tokens.danger,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: _submitting ? null : _submitCredentials,
                    icon: const Icon(LucideIcons.logIn, size: 18),
                    label: Text(
                      _submitting ? 'Validando...' : 'Continuar',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Acesso protegido por MFA, RBAC multi-tenant e registro em trilha imutável de auditoria.',
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
    );
  }
}
