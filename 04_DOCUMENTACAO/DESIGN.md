# ZelaCidade — Design System & Arquitetura Visual (v1.0)

> **Direção de Arte:** Tema Claro prioritário, limpo, moderno, confiável e acessível (WCAG 2.2 AA/AAA).  
> **Arquétipos (`flutter-production-craft`):** *Tonal Utility & M3 Expressive* (App do Cidadão) + *Operations Dense* (Ambiente Operacional & Painel Administrativo).  
> **Frase-Assinatura do Design:** Fundo frio limpo (`#F8FAFC`), superfícies brancas com borda hairline `1px` (`#E2E8F0`) sem sombras pesadas ou neon, Azul Cívico de alta legibilidade (`#1E40AF` / `#2563EB`), ícones vetoriais coerentes (`Lucide`), tipografia humanista (`Plus Jakarta Sans`) com numerais tabulares em protocolos/SLA e fluxo de abertura de ocorrência em 3 passos com ação principal na Thumb Zone.

---

## 1. Paleta Semântica (Light Mode Principal & Dark Mode Composto)

### Tema Claro (Padrão do Ecossistema)
| Token | Hex | Uso |
|:------|:----|:----|
| `canvas` / `background` | `#F8FAFC` | Fundo geral limpo para leitura ao ar livre |
| `civicTint` | `#F0F9FF` | Destaques cívicos e cabeçalhos sutis |
| `surface` / `card` | `#FFFFFF` | Cards, formulários, modais e tabela de triagem |
| `surfaceMuted` | `#F1F5F9` | Inputs, chips inativos, containers secundários |
| `border` | `#E2E8F0` | Bordas estruturais `1px` (substitui ghost cards) |
| `primary` | `#1E40AF` | Botão principal, foco, cabeçalho institucional |
| `primaryInteractive` | `#2563EB` | Links, ícones ativos, seleção de texto e pino |
| `onPrimary` | `#FFFFFF` | Texto/ícone sobre primária (Contraste >= 5.17:1 / 8.72:1) |
| `secondary` / `success` | `#047857` | Ocorrência resolvida, OS validada, confirmação |
| `successContainer` | `#ECFDF5` | Badge de resolução |
| `warning` | `#B45309` | Aguardando informação, pausada, atenção |
| `warningContainer` | `#FFFBEB` | Badge de atenção |
| `error` / `critical` | `#B91C1C` | Prioridade crítica, impedimento, erro (Contraste 5.96:1 em `#FEF2F2`) |
| `errorContainer` | `#FEF2F2` | Badge crítico e erro humanizado |
| `textPrimary` | `#0F172A` | Títulos e corpo principal (Contraste > 16:1) |
| `textSecondary` | `#475569` | Rótulos, datas, bairros e descrições auxiliares |

### Tema Escuro (Composto Independentemente — Sem Inversão Mecânica)
| Token | Hex | Uso |
|:------|:----|:----|
| `canvas` | `#0B0F17` | Canvas dark profundo anti-smear |
| `surface` | `#131A2A` | Cards elevados com borda `Color(0x14FFFFFF)` |
| `surfaceMuted` | `#1E293B` | Inputs e chips |
| `primary` | `#60A5FA` | Azul dessaturado para contraste >= 4.5:1 no escuro |
| `onPrimary` | `#0B0F17` | Alto contraste em botões escuros |
| `textPrimary` | `#F8FAFC` | Texto principal |
| `textSecondary` | `#94A3B8` | Metadados |

---

## 2. Tipografia & Numerais Tabulares
* **Família:** `Plus Jakarta Sans` pré-carregada no boot via `GoogleFonts.pendingFonts` (`w400`, `w500`, `w600`, `w700`).
* **`FontFeature.tabularFigures()`:** Obrigatório em números de protocolo (`ZC-2026-XXXXXX`), contagens de apoio, KPIs do dashboard, timers de SLA e distâncias.
* **Escala do Sistema:** Clamp seguro `[0.90, 1.35]` no `MediaQuery.textScalerOf(context)`.

---

## 3. Ergonomia, Acessibilidade & Regras de Craft
1. **Multi-sinal obrigatório:** Nenhum status ou prioridade depende apenas de cor — sempre exibe **ícone Lucide + rótulo textual + cor semântica**.
2. **Área de toque:** Mínimo `48×48dp` em controles interativos (`AppPressable` com `HitTestBehavior.opaque` e `Semantics`).
3. **Edge-to-Edge real:** `SystemUiMode.edgeToEdge`, listas roláveis com `MediaQuery.viewPaddingOf(context).bottom + 24`, sem `SafeArea` cortando rolagem.
4. **State Triad em toda tela assíncrona:** `Skeletonizer` (loading), `AppEmptyState` (ilustração vetorial + CTA) e `AppErrorView` (linguagem humana + Retry).
5. **Motion:** `Curves.easeOutCubic` (140–300ms), press scale `0.96` com `HapticFeedback`, respeitando `MediaQuery.disableAnimationsOf(context)`.
6. **Zero emojis estruturais:** Toda iconografia utiliza `lucide_icons_flutter`.
