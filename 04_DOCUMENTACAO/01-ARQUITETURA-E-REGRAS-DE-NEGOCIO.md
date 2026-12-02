# Arquitetura & Regras de Negócio — ZelaCidade

## 1. Estrutura Arquitetural

O ecossistema adota arquitetura limpa modular orientada a funcionalidades (*Feature-First*), concentrando modelos imutáveis, contratos de repositório, provedores Riverpod, temas, formatadores e widgets acessíveis no pacote compartilhado [`packages/zela_core`](../packages/zela_core/):

* **`ZelaRepository` (`zela_core`):** interface única implementada por:
  * `PilotZelaRepository` — motor piloto local pré-populado com dados realistas de **Itaperuna – RJ** (12 bairros reais, 5 secretarias, 9 categorias e 39 subcategorias), fila offline em memória e regras de negócio espelhadas.
  * `SupabaseZelaRepository` — conector oficial de produção utilizando `supabase_flutter`, PostgREST, Storage buckets privados/públicos e RPCs PostgreSQL/PostGIS.
* **Troca automática por variáveis de compilação (`AppConfig`):** basta fornecer `--dart-define-from-file` com `SUPABASE_URL` e `SUPABASE_ANON_KEY` (ou `SUPABASE_PUBLISHABLE_KEY`) sem alterar nenhuma tela Flutter.

---

## 2. Regras de Negócio Críticas Implementadas (RN001–RN030)

1. **Idempotência de Criação (`RN019`):** todo rascunho de ocorrência carrega um `clientRequestId` (UUID v4). Reenvios por instabilidade de rede retornam o protocolo já criado sem duplicar registros no banco.
2. **Detecção Anti-Duplicidade (`RN013–RN014`):** ao selecionar local e categoria no passo 2 do aplicativo do cidadão, `findNearbyDuplicates` pesquisa ocorrências abertas em raio de `85m` via Haversine (local) ou `ST_DWithin` PostGIS (`0003_rls_policies_and_rpc.sql`). Vínculos preservam protocolos originais no histórico.
3. **Anonimização Geográfica Pública (`RN010`):** coordenadas exatas pertencem apenas ao solicitante dono e às equipes/gestores autorizados. O mapa público lê `public_occurrence_cards`, que aplica arredondamento espacial de ~110 metros via função/trigger no banco.
4. **Sigilo de Notas Internas (`RN008`):** `OccurrenceComment.isInternal == true` nunca aparece na propriedade `citizenVisibleComments` nem nas políticas RLS acessíveis ao papel `citizen`.
5. **Justificativa Obrigatória (`RN007` e `RN027`):** encerrar uma solicitação sem execução (`closedWithoutExecution`) ou alterar prioridade na triagem exige justificativa textual formal registrada no histórico auditável.
6. **Transparência Institucional Dinâmica (`RN020–RN023`):** `TenantInstitutionalMode` (`independent`, `communityPartner`, `officialPartner`) controla avisos de natureza independente vs. convênio oficial e orientações de emergência.
7. **IA Auditável com Supervisão Humana (`RN024`):** classificações sugeridas são exibidas com confiança percentual e justificativa no Painel Admin, exigindo decisão humana (`accepted` ou `rejected`) registrada antes de aplicar alterações.
8. **Transparência Metodológica de Métricas (`RN030`):** tempos médios e taxas de reabertura/duplicidade incluem demandas reabertas ou encerradas sem execução sem filtragem artificial.

---

## 3. Máquinas de Estado

### Ocorrências (13 Status Internos → 5 Marcos Cidadãos)
| Marco Cidadão | Status Internos Associados |
|:--------------|:---------------------------|
| **Recebida** | `received` |
| **Em análise** | `in_triage`, `awaiting_info`, `validated`, `possible_duplicate`, `reopened` |
| **Encaminhada** | `forwarded`, `in_analysis`, `scheduled` |
| **Em campo** | `in_execution`, `suspended` |
| **Finalizada** | `resolved`, `closed_without_execution` |

### Ordens de Serviço (12 Status Operacionais)
`open` → `awaiting_assignment` → `assigned` → `scheduled` → `in_transit` → `in_execution` ↔ (`paused` | `impeded`) → `completed_by_team` → `awaiting_validation` → (`validated` | `cancelled`).
