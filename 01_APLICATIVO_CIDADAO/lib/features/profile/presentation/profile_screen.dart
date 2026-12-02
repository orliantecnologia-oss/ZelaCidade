import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:zela_core/zela_core.dart';

/// Perfil, preferências de notificação, privacidade LGPD e versão do app (A39–A49).
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  String _versionLabel = '1.0.0+1';

  @override
  void initState() {
    super.initState();
    _loadPackageInfo();
  }

  Future<void> _loadPackageInfo() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() => _versionLabel = '${info.version}+${info.buildNumber}');
      }
    } catch (_) {}
  }

  Future<void> _openEditProfileSheet(UserProfile user) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: user.fullName);
    final phoneCtrl = TextEditingController(text: user.phone);
    final emailCtrl = TextEditingController(text: user.email);

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.viewInsetsOf(ctx).bottom + 24,
        ),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Editar dados pessoais',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: nameCtrl,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Nome completo'),
                validator: (v) => (v == null || v.trim().length < 3)
                    ? 'Informe seu nome completo.'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                inputFormatters: [PhoneBrInputFormatter()],
                decoration: const InputDecoration(labelText: 'Celular'),
                validator: (v) {
                  final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                  if (digits.length < 10) {
                    return 'Informe um celular válido com DDD.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(labelText: 'E-mail'),
                validator: (v) {
                  final trimmed = v?.trim() ?? '';
                  if (trimmed.isNotEmpty && !trimmed.contains('@')) {
                    return 'Informe um e-mail válido ou deixe em branco.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () {
                  if (formKey.currentState?.validate() ?? false) {
                    Navigator.of(ctx).pop(true);
                  }
                },
                child: const Text('Salvar alterações'),
              ),
            ],
          ),
        ),
      ),
    );

    final fullName = nameCtrl.text;
    final phone = phoneCtrl.text;
    final email = emailCtrl.text;
    nameCtrl.dispose();
    phoneCtrl.dispose();
    emailCtrl.dispose();

    if (ok == true && mounted) {
      await ref.read(zelaRepositoryProvider).updateProfile(
            fullName: fullName,
            phone: phone,
            email: email,
          );
      if (!mounted) return;
      await HapticFeedback.mediumImpact();
      ref.read(dataRevisionProvider.notifier).bump();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil atualizado com sucesso.')),
      );
    }
  }

  Future<void> _confirmDataAction({
    required String type,
    required String title,
    required String description,
    required String actionLabel,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(description),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await ref
          .read(zelaRepositoryProvider)
          .requestDataAction(requestType: type);
      if (!mounted) return;
      await HapticFeedback.mediumImpact();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Solicitação LGPD registrada. Acompanhe pelo e-mail cadastrado.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final session = ref.watch(sessionProvider).asData?.value;
    final prefs = ref.watch(notificationPreferencesProvider).asData?.value ??
        const NotificationPreferences();
    final themeMode = ref.watch(themeModeProvider);
    final isOffline = ref.watch(offlineModeProvider);
    final isSupabase = ref.watch(zelaRepositoryProvider).isRemoteSupabase;
    final neighborhoods = ref.watch(neighborhoodsProvider).asData?.value ??
        ItaperunaSeed.neighborhoods;
    final preferredNbId = ref.watch(preferredNeighborhoodProvider);
    final allOccs =
        ref.watch(allOccurrencesProvider).asData?.value ?? const <Occurrence>[];
    final followedCount = ref.watch(followedOccurrencesProvider).length;
    final myCount = session == null
        ? 0
        : allOccs.where((o) => o.citizenId == session.id).length;
    final supportedCount =
        allOccs.where((o) => o.supportedByCurrentUser).length;

    return Title(
      title: 'Perfil e configurações • ZelaCidade',
      color: Theme.of(context).colorScheme.primary,
      child: Scaffold(
        appBar: AppBar(title: const Text('Perfil e configurações')),
        body: Scrollbar(
          child: ListView(
            padding: edgeToEdgeScrollPadding(
              context,
              horizontal: 16,
              extraBottom: 32,
            ),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
              AppCard(
                child: session == null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Modo visitante',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Entre ou cadastre-se sem CPF para registrar ocorrências e receber atualizações.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: () =>
                                context.push('/auth?mode=login&from=/profile'),
                            icon: const Icon(LucideIcons.user, size: 17),
                            label: const Text('Entrar ou criar conta'),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: tokens.primarySoft,
                            child: Text(
                              session.fullName.isNotEmpty
                                  ? session.fullName[0].toUpperCase()
                                  : 'C',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  session.fullName,
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  AppFormatters.formatPhoneBr(session.phone),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.tabular,
                                ),
                                Text(
                                  session.email.orPlaceholder('Sem e-mail'),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Editar dados pessoais',
                            icon: const Icon(LucideIcons.settings, size: 19),
                            onPressed: () => _openEditProfileSheet(session),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  'Meu bairro e participação cívica',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              const SizedBox(height: 8),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String?>(
                      initialValue: preferredNbId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Meu bairro principal',
                        prefixIcon: Icon(LucideIcons.mapPin, size: 17),
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Todos os bairros da cidade'),
                        ),
                        for (final nb in neighborhoods)
                          DropdownMenuItem<String?>(
                            value: nb.id,
                            child: Text('${nb.name} (Zona ${nb.zone})'),
                          ),
                      ],
                      onChanged: (v) async {
                        await ref
                            .read(zelaRepositoryProvider)
                            .setPreferredNeighborhood(v);
                        ref.read(dataRevisionProvider.notifier).bump();
                      },
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        _ProfileMetricChip(
                          label: 'Registros',
                          value: '$myCount',
                        ),
                        _ProfileMetricChip(
                          label: 'Apoios',
                          value: '$supportedCount',
                        ),
                        _ProfileMetricChip(
                          label: 'Seguindo',
                          value: '$followedCount',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Aparência e conectividade',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: Icon(
                        themeMode == ThemeMode.dark
                            ? LucideIcons.moon
                            : LucideIcons.sun,
                      ),
                      title: const Text('Tema escuro'),
                      subtitle: const Text(
                        'Tema claro é o padrão recomendado para leitura na rua.',
                      ),
                      value: themeMode == ThemeMode.dark,
                      onChanged: (_) {
                        HapticFeedback.selectionClick();
                        ref.read(themeModeProvider.notifier).toggle();
                      },
                    ),
                    const Divider(),
                    SwitchListTile(
                      secondary: const Icon(LucideIcons.wifiOff),
                      title: const Text('Simular modo sem internet'),
                      subtitle: const Text(
                        'Testa o envio em fila local e a sincronização automática.',
                      ),
                      value: isOffline,
                      onChanged: (v) {
                        HapticFeedback.selectionClick();
                        ref.read(offlineModeProvider.notifier).setOffline(v);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Preferências de notificação',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Notificações push no aparelho'),
                      value: prefs.pushEnabled,
                      onChanged: (v) => _savePrefs(prefs.copyWith(pushEnabled: v)),
                    ),
                    const Divider(),
                    SwitchListTile(
                      title: const Text('Atualizações por e-mail'),
                      value: prefs.emailEnabled,
                      onChanged: (v) =>
                          _savePrefs(prefs.copyWith(emailEnabled: v)),
                    ),
                    const Divider(),
                    SwitchListTile(
                      title: const Text('Alertas por SMS'),
                      value: prefs.smsEnabled,
                      onChanged: (v) => _savePrefs(prefs.copyWith(smsEnabled: v)),
                    ),
                    const Divider(),
                    SwitchListTile(
                      title: const Text('WhatsApp por provedor autorizado'),
                      value: prefs.whatsappEnabled,
                      onChanged: (v) =>
                          _savePrefs(prefs.copyWith(whatsappEnabled: v)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Privacidade, LGPD e suporte',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(LucideIcons.circleHelp),
                      title: const Text('Central de ajuda e FAQ'),
                      trailing: const Icon(LucideIcons.chevronRight, size: 18),
                      onTap: () => context.push('/help'),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(LucideIcons.fileText),
                      title: const Text('Termos de uso'),
                      trailing: const Icon(LucideIcons.chevronRight, size: 18),
                      onTap: () => context.push('/legal?tab=1'),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(LucideIcons.shieldCheck),
                      title: const Text('Política de privacidade'),
                      trailing: const Icon(LucideIcons.chevronRight, size: 18),
                      onTap: () => context.push('/legal?tab=2'),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(LucideIcons.download),
                      title: const Text('Solicitar cópia dos meus dados (LGPD)'),
                      onTap: () {
                        if (session == null) {
                          context.push('/auth?mode=login&from=/profile');
                          return;
                        }
                        _confirmDataAction(
                          type: 'export',
                          title: 'Solicitar cópia dos dados',
                          description:
                              'Enviaremos um resumo estruturado dos seus registros pessoais para o contato cadastrado.',
                          actionLabel: 'Solicitar cópia',
                        );
                      },
                    ),
                    const Divider(),
                    ListTile(
                      leading: Icon(LucideIcons.trash2, color: tokens.danger),
                      title: Text(
                        'Solicitar exclusão de conta (LGPD)',
                        style: TextStyle(color: tokens.danger),
                      ),
                      onTap: () {
                        if (session == null) {
                          context.push('/auth?mode=login&from=/profile');
                          return;
                        }
                        _confirmDataAction(
                          type: 'deletion',
                          title: 'Solicitar exclusão de conta',
                          description:
                              'Seus dados identificáveis serão excluídos ou anonimizados respeitando prazos legais de guarda e auditoria.',
                          actionLabel: 'Solicitar exclusão',
                        );
                      },
                    ),
                  ],
                ),
              ),
              if (session != null) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () async {
                    await HapticFeedback.mediumImpact();
                    await ref.read(sessionProvider.notifier).signOut();
                  },
                  icon: const Icon(LucideIcons.logOut, size: 18),
                  label: const Text('Encerrar sessão'),
                ),
              ],
              const SizedBox(height: 20),
              Center(
                child: Column(
                  children: [
                    Text(
                      'ZelaCidade • Versão $_versionLabel',
                      style: Theme.of(context).textTheme.labelMedium?.tabular,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isSupabase
                          ? 'Conectado ao Supabase (PostgreSQL + PostGIS)'
                          : 'Modo Piloto Local (Pronto para conectar ao Supabase)',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _savePrefs(NotificationPreferences updated) async {
    await HapticFeedback.selectionClick();
    await ref.read(zelaRepositoryProvider).saveNotificationPreferences(updated);
    ref.read(dataRevisionProvider.notifier).bump();
  }
}

class _ProfileMetricChip extends StatelessWidget {
  const _ProfileMetricChip({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: tokens.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: tokens.borderSubtle),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.titleSmall?.tabular.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(width: 6),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
