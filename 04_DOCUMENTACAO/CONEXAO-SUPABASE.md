# Guia de Conexão ao Supabase — ZelaCidade

Todas as tabelas, políticas de Row Level Security (RLS), funções PostGIS espaciais, RPCs idempotentes, buckets de Storage e seed inicial de **Itaperuna – RJ** já estão prontas na pasta [`../supabase/migrations/`](../supabase/migrations/).

---

## 1. Estrutura de Migrations SQL Pronta para Execução

Execute em ordem (via **Supabase CLI** ou **SQL Editor** do painel Supabase):

1. `0001_extensions_and_enums.sql` — Extensões (`pgcrypto`, `postgis`, `pg_trgm`) e tipos `ENUM` (13 status de ocorrência, 12 status de OS, prioridades, papéis RBAC e modo institucional).
2. `0002_core_tables.sql` — Todas as 30+ tabelas multi-tenant (`municipalities`, `neighborhoods`, `users_profiles`, `citizen_profiles`, `staff_profiles`, `roles`, `permissions`, `departments`, `teams`, `categories`, `subcategories`, `occurrences`, `occurrence_attachments`, `occurrence_status_history`, `occurrence_comments`, `occurrence_supports`, `duplicate_links`, `work_orders`, `work_order_assignments`, `work_order_evidence`, `notifications`, `notification_preferences`, `announcements`, `service_level_policies`, `audit_logs`, `integrations`, `webhook_deliveries`, `app_configurations`, `consent_records`, `data_requests`, `feedbacks`, `ai_analyses`, `abuse_reports`) + índices GIST e RLS.
3. `0003_rls_policies_and_rpc.sql` — Tabela pública anonimizada `public_occurrence_cards` (~110m snap automático via trigger), isolamento estrito de `is_internal` e PII, e RPCs atômicas (`create_occurrence_idempotent`, `find_nearby_occurrences`, `toggle_occurrence_support`, `triage_occurrence`).
4. `0004_storage_buckets.sql` — Buckets privados `occurrence-attachments` e `work-order-evidence` + bucket público `announcements-media` com políticas Storage RLS.
5. `0005_seed_itaperuna.sql` — Município piloto Itaperuna-RJ em modo independente, 12 bairros reais, 5 secretarias, 9 categorias + subcategorias configuráveis e comunicado inicial.
6. `0006_additional_rpcs.sql` — RPCs de emissão e atualização de Ordens de Serviço (`create_work_order`, `update_work_order_operational`) e reabertura (`reopen_occurrence_by_citizen`).

---

## 2. Como Subir no Seu Projeto Supabase

### Opção A — Via Supabase CLI
```powershell
cd C:\Users\SnyX\Desktop\ZelaCidade
supabase login
supabase link --project-ref SEU_PROJECT_REF
supabase db push
```

### Opção B — Via Painel Web do Supabase (SQL Editor)
Cole e execute cada arquivo de `supabase/migrations/0001_*.sql` até `0006_*.sql` em sequência no **SQL Editor**.

---

## 3. Como Conectar os 3 Apps Flutter ao Supabase

Os três aplicativos (`01_APLICATIVO_CIDADAO`, `02_AMBIENTE_OPERACIONAL_EQUIPES`, `03_PAINEL_ADMINISTRATIVO`) operam em **Modo Dual**:
- **Sem variáveis Supabase (`APP_ENV=development` padrão):** rodam com o **Motor Piloto Local Persistente (Itaperuna-RJ)** para demonstração imediata e testes ponta a ponta sem depender de servidor externo.
- **Com variáveis Supabase configuradas:** inicializam automaticamente `Supabase.initialize(...)` uma única vez no boot (`lib/main.dart`) e alternam os repositórios para **Supabase Auth + PostgREST + Storage + RPCs**.

Crie um arquivo `config/prod.json` baseado em `supabase/env.prod.example.json`:
```json
{
  "APP_ENV": "production",
  "SUPABASE_URL": "https://SEU-PROJETO.supabase.co",
  "SUPABASE_ANON_KEY": "SUA-CHAVE-ANON-PUBLICA",
  "MUNICIPALITY_SLUG": "itaperuna-rj"
}
```
E rode ou compile passando `--dart-define-from-file`:
```powershell
flutter build apk --release --split-per-abi --dart-define-from-file=..\supabase\config.prod.json
```

> **Segurança:** Nunca coloque `service_role` key em nenhum arquivo Flutter ou `.json` do cliente. Apenas `SUPABASE_URL` e `SUPABASE_ANON_KEY` pertencem ao cliente.
