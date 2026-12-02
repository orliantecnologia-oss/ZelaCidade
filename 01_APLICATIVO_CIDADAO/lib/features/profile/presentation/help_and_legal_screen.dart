import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

/// Central de Ajuda / FAQ (A43), Fale Conosco (A44), Termos (A45), Privacidade (A46) e Sobre (A47).
class HelpAndLegalScreen extends StatefulWidget {
  const HelpAndLegalScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<HelpAndLegalScreen> createState() => _HelpAndLegalScreenState();
}

class _HelpAndLegalScreenState extends State<HelpAndLegalScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _contactCtrl = TextEditingController();
  String? _contactError;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _contactCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Title(
      title: 'Ajuda e documentos legais • ZelaCidade',
      color: Theme.of(context).colorScheme.primary,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Ajuda e transparência'),
          bottom: TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: const [
              Tab(height: 48, text: 'Ajuda & Contato'),
              Tab(height: 48, text: 'Termos de Uso'),
              Tab(height: 48, text: 'Privacidade LGPD'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildHelpTab(context),
            _buildTermsTab(context),
            _buildPrivacyTab(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHelpTab(BuildContext context) {
    return Scrollbar(
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: edgeToEdgeScrollPadding(context, horizontal: 16),
        children: [
          AppCard(
            backgroundColor: context.tokens.warningBg,
            borderColor: context.tokens.warning.withValues(alpha: 0.3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  LucideIcons.triangleAlert,
                  size: 18,
                  color: context.tokens.warning,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'A ZelaCidade não é canal de emergência. Em risco imediato, ligue para 190 (Polícia), 192 (SAMU), 193 (Bombeiros) ou 199 (Defesa Civil).',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const _FaqItem(
            question: 'A plataforma é oficial da Prefeitura de Itaperuna?',
            answer:
                'Enquanto não houver convênio formal ativo, a ZelaCidade opera como plataforma cidadã independente e sinaliza isso claramente em todas as telas, sem prometer execução pública.',
          ),
          const _FaqItem(
            question: 'Meus dados pessoais ficam visíveis no mapa público?',
            answer:
                'Não. Nome, telefone, e-mail e coordenada exata são privados. O mapa público mostra apenas região aproximada (~110m), categoria, status e descrição moderada.',
          ),
          const _FaqItem(
            question: 'O que significa apoiar uma ocorrência existente?',
            answer:
                'Indica que você também observa o problema próximo daquele ponto, evitando protocolos repetidos. O apoio ajuda na priorização e não representa votação vinculante.',
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Fale conosco',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _contactCtrl,
                  maxLines: 3,
                  onChanged: (_) {
                    if (_contactError != null) {
                      setState(() => _contactError = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Envie sua dúvida ou sugestão',
                    hintText: 'Descreva como podemos ajudar...',
                    errorText: _contactError,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    if (_contactCtrl.text.trim().length < 5) {
                      HapticFeedback.heavyImpact();
                      setState(
                        () => _contactError =
                            'Escreva sua mensagem (mínimo 5 caracteres).',
                      );
                      return;
                    }
                    HapticFeedback.mediumImpact();
                    _contactCtrl.clear();
                    setState(() => _contactError = null);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Mensagem enviada à equipe de suporte.'),
                      ),
                    );
                  },
                  icon: const Icon(LucideIcons.send, size: 16),
                  label: const Text('Enviar mensagem'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTermsTab(BuildContext context) {
    return Scrollbar(
      child: ListView(
        padding: edgeToEdgeScrollPadding(context, horizontal: 16),
        children: const [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Termos de Uso — ZelaCidade (v1.0)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 10),
                Text(
                  '1. Finalidade: organizar relatos de problemas urbanos com protocolo único, histórico transparente e encaminhamento responsável.\n\n'
                  '2. Natureza independente ou conveniada: a plataforma informa de modo explícito seu vínculo vigente em cada município.\n\n'
                  '3. Uso responsável: é proibido enviar fotografias de terceiros identificáveis, placas sem necessidade, conteúdo ofensivo ou denúncias criminais pessoais.\n\n'
                  '4. Neutralidade: a plataforma não pode ser utilizada para propaganda partidária ou promoção eleitoral.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyTab(BuildContext context) {
    return Scrollbar(
      child: ListView(
        padding: edgeToEdgeScrollPadding(context, horizontal: 16),
        children: const [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aviso de Privacidade e LGPD (Lei nº 13.709/2018)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 10),
                Text(
                  '• Coleta mínima: solicitamos apenas nome, celular, e-mail e senha. CPF não é exigido no cadastro cidadão.\n\n'
                  '• Separação geográfica: coordenadas exatas ficam restritas à operação autorizada; o mapa público exibe coordenadas aproximadas.\n\n'
                  '• Direitos do titular: você pode solicitar cópia, correção ou exclusão de seus dados pessoais diretamente na tela de Perfil, observadas as obrigações legais de retenção.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqItem extends StatelessWidget {
  const _FaqItem({required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(
            question,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          childrenPadding: const EdgeInsets.only(bottom: 12),
          children: [
            Text(answer, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
