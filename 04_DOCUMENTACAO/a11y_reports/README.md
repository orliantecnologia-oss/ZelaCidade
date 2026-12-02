# Relatórios de Auditoria & Remediação de Acessibilidade (WCAG 2.2 AA) — ZelaCidade

As auditorias independentes realizadas por `flutter_a11y_agent` encontram-se nos três relatórios desta pasta:
- [citizen_home_a11y.md](./citizen_home_a11y.md) — `HomeScreen` (`01_APLICATIVO_CIDADAO`) e base compartilhada `zela_core`
- [field_work_order_a11y.md](./field_work_order_a11y.md) — `WorkOrderDetailScreen` (`02_AMBIENTE_OPERACIONAL_EQUIPES`)
- [admin_detail_a11y.md](./admin_detail_a11y.md) — `AdminOccurrenceDetailScreen` (`03_PAINEL_ADMINISTRATIVO`)

---

## Principais Remediações Aplicadas e Validadas em Teste

1. **Navegação por Teclado, Switch Access e Semântica Única (`packages/zela_core`):**
   * `AppPressable` migrado de `GestureDetector` puro para `MergeSemantics` + `Semantics(button: true)` + `FocusableActionDetector` (`Enter`/`Space` + anel de foco visível `2.2dp`) + `ExcludeSemantics` configurável para evitar leitura duplicada em leitores de tela.
   * `AppAttachmentPreview` passou a anunciar descrição contextual com estágio da imagem (`Foto antes do serviço`, `Foto depois do serviço`, `Fotografia anexada`) via `Semantics(image: true)` e `ExcludeSemantics` interno.
   * Marcadores do mapa (`ZelaMapCanvas`) passaram a utilizar `AppPressable` quando interativos (alcançáveis via teclado + 48×48dp) e `Semantics` somente leitura quando não interativos.
2. **Contraste WCAG 1.4.3 & 1.4.11 em Modo Claro e Escuro (`app_brand_tokens.dart`, `app_theme.dart`, `itaperuna_seed.dart`):**
   * Adicionados tokens `lightControlOutline` (`#64748B`, >= 4.76:1 em `#FFFFFF`) e `darkControlOutline` (`#94A3B8`, >= 5.71:1 em `#131A2A`/`#1E293B`) para bordas de `TextField`, `DropdownButtonFormField` e estado desativado de `Switch`.
   * Corrigido `danger` (`#B91C1C`, contraste 5.96:1 em `#FEF2F2`), `lightTextMuted` (`#475569`), cores das categorias urbanas em `ItaperunaSeed`, `inversePrimary`, `selectedPin` (`onPrimary` em vez de branco fixo no modo escuro), badge de notificação (`colorScheme.onError`) e contraste do botão CTA hero em Dark Mode.
   * Configurado `visualDensity: VisualDensity.standard` em `AppTheme` para preservar áreas de toque >= 48×48dp em telas desktop.
3. **Escala de Texto até 200% (`WCAG 1.4.4`) & Reflow:**
   * `applySafeTextScaler` elevado de `1.35` para `maxScaleFactor: 2.0`.
   * `AppEmptyState` e `AppErrorView` tornaram-se roláveis (`SingleChildScrollView`) com `Semantics(header: true)` e `liveRegion: true`.
   * `_QuickShortcutsStrip` e grade de categorias do assistente em 3 passos (`ReportOccurrenceScreen`), `OccurrenceTimelineView`, `_PublicOccurrenceTile` e `OccurrenceDetailScreen` adaptados para escalar até `2.0x` sem cortes ou overflows.
4. **Cobertura Automatizada Expandida:**
   * Testes de widget/goldens nos 3 aplicativos + `zela_core_test.dart` validam `textContrastGuideline`, `androidTapTargetGuideline`, `iOSTapTargetGuideline` e `labeledTapTargetGuideline` em Modo Claro, Modo Escuro e escalas ampliadas (`1.3x` / `2.0x`).
