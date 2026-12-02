# ZelaCidade — Índice Geral da Documentação Técnica (v1.0)

**Mercado Piloto Inicial:** Itaperuna – RJ – Brasil  
**Categoria:** GovTech / SaaS de Participação Cidadã e Gestão de Ocorrências Urbanas  
**Modelo Arquitetural:** Multi-Município (Multi-Tenant), Modo Dual (Piloto Local Persistente + Supabase Produção/PostGIS/RLS)

---

## 1. Visão do Ecossistema

O **ZelaCidade** centraliza relatos urbanos que antes se dispersavam em redes sociais, grupos de mensagens e ligações isoladas, oferecendo três frentes integradas sobre o núcleo compartilhado [`packages/zela_core`](../packages/zela_core/):

1. **Aplicativo do Cidadão (`01_APLICATIVO_CIDADAO` — Android APK/AAB + Web):**
   * Onboarding explicativo com seleção de município piloto e banner de transparência institucional.
   * Cadastro e login simples + modo visitante para consultar mapa público e protocolos sem barreiras iniciais.
   * Assistente de abertura em **3 passos** (Categoria e detalhes → GPS/Endereço no mapa com detector anti-duplicidade em 85m → Fotografias, revisão e envio idempotente `clientRequestId`).
   * Linha do tempo simplificada em **5 marcos cidadãos** alimentada pelos 13 status internos reais.
   * Apoio comunitário, complemento de fotos/informações, avaliação pós-resolução, reabertura ("O problema continua") e sinalização de conteúdo impróprio.
2. **Ambiente Operacional para Equipes (`02_AMBIENTE_OPERACIONAL_EQUIPES` — Android APK/AAB + Web PWA):**
   * Fila de Ordens de Serviço (OS) atribuídas à equipe com indicadores de urgência e SLA.
   * Modo offline de campo simulado com fila de sincronização pendente e mapa operacional exato.
   * Checklist executável, captura de evidências antes/durante/depois, registro de materiais utilizados, justificativa obrigatória de impedimento e envio para validação.
3. **Painel Administrativo (`03_PAINEL_ADMINISTRATIVO` — Flutter Web Responsivo):**
   * Acesso RBAC com verificação em duas etapas (MFA) para Atendentes, Gestores de Setor e Administradores.
   * Painel Executivo com KPIs tabulares, distribuição por categoria e bairro e transparência metodológica (`RN030`).
   * Central de Triagem com filtros combinados, inspeção detalhada, revisão humana de sugestões de IA (`RN024`), vínculo de duplicidades (`RN013–RN014`), notas internas isoladas (`RN008`) e emissão de Ordens de Serviço.
   * Catálogos configuráveis por município (9 categorias, 39 subcategorias, 5 secretarias, equipes e comunicados), alternância auditada de regime institucional (`RN020–RN022`), moderação de denúncias, exportação CSV e trilha de auditoria imutável.

---

## 2. Mapa de Documentos

| Documento | Conteúdo |
|:----------|:---------|
| [DESIGN.md](./DESIGN.md) | Sistema visual completo (Tema Claro prioritário, Dark Mode composto, tokens, tipografia e acessibilidade). |
| [CONEXAO-SUPABASE.md](./CONEXAO-SUPABASE.md) | Passo a passo direto para ligar os 3 apps ao seu projeto Supabase em segundos. |
| [01-ARQUITETURA-E-REGRAS-DE-NEGOCIO.md](./01-ARQUITETURA-E-REGRAS-DE-NEGOCIO.md) | Arquitetura compartilhada, máquinas de estado (13 status de ocorrência / 12 de OS) e regras RN001–RN030. |
| [02-BANCO-DE-DADOS-SUPABASE-E-RLS.md](./02-BANCO-DE-DADOS-SUPABASE-E-RLS.md) | Migrations `0001`–`0006`, PostGIS, tabelas públicas anonimizadas e políticas RLS. |
| [03-MANUAL-DE-PRODUCAO-APK-WEB.md](./03-MANUAL-DE-PRODUCAO-APK-WEB.md) | Compilação release (`--split-per-abi` + AAB + Web), R8/ProGuard e assinatura com keystore. |
| [04-GUIA-DE-SEGURANCA-PRIVACIDADE-LGPD.md](./04-GUIA-DE-SEGURANCA-PRIVACIDADE-LGPD.md) | Isolamento de PII, anonimização geográfica (~110m), RBAC, auditoria append-only e LGPD. |
