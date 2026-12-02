-- ============================================================================
-- ZelaCidade — Migration 0001: Extensions & Canonical Enums
-- PostgreSQL 15+ / Supabase Ready + PostGIS
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto" WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS "postgis" WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS "pg_trgm" WITH SCHEMA extensions;

-- Modo institucional do município (RN020 / RN021 / Seção 1.5 e 24)
DO $$ BEGIN
  CREATE TYPE public.tenant_institutional_mode AS ENUM (
    'independent',
    'community_partner',
    'official_partner'
  );
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

-- Papéis do ecossistema (Seção 3)
DO $$ BEGIN
  CREATE TYPE public.app_role_code AS ENUM (
    'citizen',
    'visitor',
    'triage_agent',
    'sector_manager',
    'field_team',
    'institutional_admin',
    'platform_admin'
  );
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

-- 13 Status internos da ocorrência (Seção 4.8)
DO $$ BEGIN
  CREATE TYPE public.occurrence_status AS ENUM (
    'received',
    'in_triage',
    'awaiting_info',
    'validated',
    'possible_duplicate',
    'forwarded',
    'in_analysis',
    'scheduled',
    'in_execution',
    'suspended',
    'resolved',
    'closed_without_execution',
    'reopened'
  );
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

-- Prioridade da ocorrência e da OS (Seção 7.9)
DO $$ BEGIN
  CREATE TYPE public.occurrence_priority AS ENUM (
    'critical',
    'high',
    'medium',
    'low'
  );
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

-- 12 Status da Ordem de Serviço (Seção 10)
DO $$ BEGIN
  CREATE TYPE public.work_order_status AS ENUM (
    'open',
    'awaiting_assignment',
    'assigned',
    'scheduled',
    'in_transit',
    'in_execution',
    'paused',
    'impeded',
    'completed_by_team',
    'awaiting_validation',
    'validated',
    'cancelled'
  );
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

-- Canais de notificação (Seção 4.11)
DO $$ BEGIN
  CREATE TYPE public.notification_channel AS ENUM (
    'in_app',
    'push',
    'email',
    'sms',
    'whatsapp'
  );
EXCEPTION WHEN duplicate_object THEN NULL; END $$;
