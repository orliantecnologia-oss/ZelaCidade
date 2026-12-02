# Banco de Dados Supabase, PostGIS & RLS — ZelaCidade

As migrations completas estão em [`../supabase/migrations/`](../supabase/migrations/) prontas para execução em sequência numérica estrita.

---

## 1. Sequência das Migrations SQL

| Arquivo | Responsabilidade |
|:--------|:-----------------|
| `0001_extensions_and_enums.sql` | Habilita `pgcrypto`, `postgis` e `pg_trgm`; define os `ENUM`s oficiais (`occurrence_status`, `work_order_status`, `occurrence_priority`, `app_role_code`, `tenant_institutional_mode`, `notification_channel`). |
| `0002_core_tables.sql` | Cria as tabelas multi-tenant particionadas logicamente por `municipality_id`, chaves estrangeiras estritas, índices GIST em `GEOGRAPHY(Point, 4326)`, tabelas RBAC (`roles`, `permissions`, `role_permissions`, `user_role_assignments`), fluxo operacional (`work_orders`, `work_order_assignments`, `work_order_evidence`), governança (`audit_logs`, `consent_records`, `data_requests`, `abuse_reports`) e IA (`ai_analyses`). |
| `0003_rls_policies_and_rpc.sql` | Ativa `ROW LEVEL SECURITY` em 100% das tabelas; cria `public_occurrence_cards` sincronizada por trigger com coordenadas anonimizadas (~110m); protege `audit_logs` contra `UPDATE`/`DELETE` (append-only); cria as RPCs `find_nearby_occurrences`, `create_occurrence_idempotent`, `toggle_occurrence_support` e `triage_occurrence`. |
| `0004_storage_buckets.sql` | Configura os buckets privados `occurrence-attachments` e `work-order-evidence` (URL assinada por perfil autorizado) e o bucket público `announcements-media`. |
| `0005_seed_itaperuna.sql` | Insere o município piloto `itaperuna-rj` em modo `independent`, papéis RBAC base, 12 bairros reais de Itaperuna, 5 departamentos, 9 categorias configuráveis com 39 subcategorias e comunicado inicial. |
| `0006_additional_rpcs.sql` | Implementa as RPCs `create_work_order`, `update_work_order_operational` e `reopen_occurrence_by_citizen` mantendo consistência transacional entre `work_orders` e `occurrences`. |

---

## 2. Expansão Multi-Município (SaaS)

Para adicionar novos municípios além de Itaperuna–RJ:
1. Insira uma linha em `public.municipalities` definindo `slug`, `center_lat`, `center_lng` e `institutional_mode`.
2. Cadastre bairros em `public.neighborhoods`, departamentos em `public.departments` e categorias personalizadas em `public.categories` vinculados ao novo `municipality_id`.
3. Toda consulta via `SupabaseZelaRepository` e toda política RLS respeita `municipality_id` sem necessidade de novo build de código para o cidadão.
