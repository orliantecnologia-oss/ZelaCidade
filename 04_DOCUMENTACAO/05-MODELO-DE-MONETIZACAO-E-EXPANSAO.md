# Estratégia de Monetização & Expansão Municipal — ZelaCidade (SaaS B2G / GovTech)

## 1. Modelo de Negócio Recomendado (Zero Custo ao Cidadão + SaaS Multi-Tenant Municipal)

O **Aplicativo do Cidadão é 100% gratuito**, sem anúncios intrusivos e sem paywall — maximizando adoção comunitária e efeito de rede em Itaperuna–RJ. A monetização ocorre via **licenciamento SaaS recorrente (MRR/ARR)** para municípios, autarquias, concessionárias e redes associativas:

| Faixa / Plano | Público-Alvo | Recursos Incluídos | Faixa Sugerida (MRR) |
|:--------------|:-------------|:-------------------|:---------------------|
| **Piloto Comunitário** | Operação independente em bairros-piloto (ex.: Itaperuna) | App Cidadão gratuito, mapa anonimizado, triagem comunitária, modo independente `RN020` | Custo zero (aquisição e prova de valor local) |
| **Município Essencial** | Prefeituras até 100 mil hab. / Câmaras / Associações | Convênio `official_partner`, Painel Admin Web completo, até 5 secretarias e 15 equipes em campo | R$ 3.900 – R$ 6.500 / mês |
| **Cidade Conectada** | Municípios médios (100–350 mil hab.) + concessionárias | SLAs configuráveis por categoria, alertas multicanal, API/Webhooks para ouvidoria legada, relatórios RN030 e auditoria | R$ 8.900 – R$ 14.900 / mês |
| **Módulo Operacional Enterprise** | Concessionárias de iluminação, saneamento ou consórcios intermunicipais | White-label territorial, múltiplos tenants, triagem assistida por IA (`RN024`) com revisão humana e suporte dedicado | Sob proposta (ARR anual) |

---

## 2. Estratégia Go-to-Market a partir de Itaperuna – RJ
1. **Fase 1 — Lançamento Independente e Prova de Demanda Real:** Operar em Itaperuna-RJ no regime `independent` (`RN020`), acumulando mapa térmico de demandas reais nos bairros (Centro, Cidade Nova, Niterói, Aeroporto, São Mateus etc.) com transparência jurídica total.
2. **Fase 2 — Relatório Diagnóstico por Bairro para Parceria Institucional:** Com base nos dados organizados (protocolos, fotos e recorrência sem duplicidade), apresentar métricas concretas à gestão pública municipal, associações comerciais ou concessionárias locais para conversão em contrato `official_partner`.
3. **Fase 3 — Expansão Regional (Noroeste Fluminense):** Replicar o mesmo aplicativo e infraestrutura Supabase para municípios vizinhos (Bom Jesus do Itabapoana, Santo Antônio de Pádua, Cardoso Moreira, Muriaé-MG) inserindo apenas registros em `municipalities`, `neighborhoods`, `departments` e `categories`.

---

## 3. Unit Economics & Estrutura Enxuta de Custos
* **Infraestrutura Supabase (PostgreSQL + PostGIS + Auth + Storage + RLS):** escalonamento previsível sob demanda sem custo fixo de servidores dedicados na etapa inicial.
* **Apps Nativos + Web sobre código compartilhado (`zela_core`):** reduz em > 60% o custo de manutenção e evolução entre Aplicativo do Cidadão, App das Equipes e Painel Web Administrativo.
