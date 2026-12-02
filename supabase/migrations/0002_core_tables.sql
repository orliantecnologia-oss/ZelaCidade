-- ============================================================================
-- ZelaCidade — Migration 0002: Complete Multi-Tenant Relational & Spatial Schema
-- Cobre integralmente as Seções 19.3, 20, 21 e Regras RN001-RN030
-- ============================================================================

-- 1. Municípios / Tenants (Itaperuna-RJ + expansão futura)
CREATE TABLE IF NOT EXISTS public.municipalities (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slug text NOT NULL UNIQUE,
  name text NOT NULL,
  state_code char(2) NOT NULL,
  country_code char(2) NOT NULL DEFAULT 'BR',
  institutional_mode public.tenant_institutional_mode NOT NULL DEFAULT 'independent',
  institutional_disclaimer text NOT NULL,
  emergency_notice text NOT NULL DEFAULT 'Em emergências com risco imediato, acione 190 (Polícia), 192 (SAMU) ou 193 (Bombeiros).',
  public_map_enabled boolean NOT NULL DEFAULT true,
  community_support_enabled boolean NOT NULL DEFAULT true,
  center_lat double precision NOT NULL,
  center_lng double precision NOT NULL,
  radius_km numeric(6,2) NOT NULL DEFAULT 35.00,
  boundary extensions.geography(MultiPolygon, 4326),
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- 2. Bairros e distritos
CREATE TABLE IF NOT EXISTS public.neighborhoods (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  municipality_id uuid NOT NULL REFERENCES public.municipalities(id) ON DELETE CASCADE,
  name text NOT NULL,
  zone text,
  centroid extensions.geography(Point, 4326),
  boundary extensions.geography(MultiPolygon, 4326),
  is_pilot boolean NOT NULL DEFAULT true,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (municipality_id, name)
);

-- 3. Perfis de Usuários (espelha auth.users sem expor dados privados publicamente)
CREATE TABLE IF NOT EXISTS public.users_profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  preferred_municipality_id uuid REFERENCES public.municipalities(id) ON DELETE SET NULL,
  full_name text NOT NULL,
  phone text,
  email text,
  avatar_url text,
  is_active boolean NOT NULL DEFAULT true,
  blocked_until timestamptz,
  block_reason text,
  deleted_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.citizen_profiles (
  user_id uuid PRIMARY KEY REFERENCES public.users_profiles(id) ON DELETE CASCADE,
  default_neighborhood_id uuid REFERENCES public.neighborhoods(id) ON DELETE SET NULL,
  phone_verified_at timestamptz,
  email_verified_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- 4. Secretarias / Setores
CREATE TABLE IF NOT EXISTS public.departments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  municipality_id uuid NOT NULL REFERENCES public.municipalities(id) ON DELETE CASCADE,
  name text NOT NULL,
  acronym text NOT NULL,
  description text,
  manager_user_id uuid REFERENCES public.users_profiles(id) ON DELETE SET NULL,
  contact_email text,
  contact_phone text,
  working_hours text NOT NULL DEFAULT 'Seg-Sex 08:00-17:00',
  triage_sla_hours integer NOT NULL DEFAULT 24,
  update_sla_hours integer NOT NULL DEFAULT 72,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (municipality_id, acronym)
);

-- 5. Perfis Internos, RBAC, Equipes
CREATE TABLE IF NOT EXISTS public.roles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code public.app_role_code NOT NULL UNIQUE,
  name text NOT NULL,
  description text
);

CREATE TABLE IF NOT EXISTS public.permissions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL UNIQUE,
  description text NOT NULL
);

CREATE TABLE IF NOT EXISTS public.role_permissions (
  role_id uuid NOT NULL REFERENCES public.roles(id) ON DELETE CASCADE,
  permission_id uuid NOT NULL REFERENCES public.permissions(id) ON DELETE CASCADE,
  PRIMARY KEY (role_id, permission_id)
);

CREATE TABLE IF NOT EXISTS public.user_role_assignments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.users_profiles(id) ON DELETE CASCADE,
  municipality_id uuid NOT NULL REFERENCES public.municipalities(id) ON DELETE CASCADE,
  role_code public.app_role_code NOT NULL,
  department_id uuid REFERENCES public.departments(id) ON DELETE SET NULL,
  granted_by uuid REFERENCES public.users_profiles(id) ON DELETE SET NULL,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, municipality_id, role_code)
);

CREATE TABLE IF NOT EXISTS public.staff_profiles (
  user_id uuid PRIMARY KEY REFERENCES public.users_profiles(id) ON DELETE CASCADE,
  municipality_id uuid NOT NULL REFERENCES public.municipalities(id) ON DELETE CASCADE,
  department_id uuid REFERENCES public.departments(id) ON DELETE SET NULL,
  job_title text NOT NULL,
  mfa_enforced boolean NOT NULL DEFAULT true,
  last_login_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.teams (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  municipality_id uuid NOT NULL REFERENCES public.municipalities(id) ON DELETE CASCADE,
  department_id uuid NOT NULL REFERENCES public.departments(id) ON DELETE CASCADE,
  name text NOT NULL,
  leader_user_id uuid REFERENCES public.users_profiles(id) ON DELETE SET NULL,
  service_area text,
  service_types text[] NOT NULL DEFAULT '{}',
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.team_members (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  team_id uuid NOT NULL REFERENCES public.teams(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.users_profiles(id) ON DELETE CASCADE,
  role_in_team text NOT NULL DEFAULT 'operador',
  is_active boolean NOT NULL DEFAULT true,
  joined_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (team_id, user_id)
);

-- 6. Categorias e Subcategorias configuráveis (Seção 5)
CREATE TABLE IF NOT EXISTS public.categories (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  municipality_id uuid NOT NULL REFERENCES public.municipalities(id) ON DELETE CASCADE,
  slug text NOT NULL,
  name text NOT NULL,
  description text NOT NULL,
  icon_key text NOT NULL,
  color_hex text NOT NULL,
  default_department_id uuid REFERENCES public.departments(id) ON DELETE SET NULL,
  default_priority public.occurrence_priority NOT NULL DEFAULT 'medium',
  is_public_default boolean NOT NULL DEFAULT true,
  triage_sla_hours integer NOT NULL DEFAULT 24,
  citizen_guidance text NOT NULL,
  display_order integer NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (municipality_id, slug)
);

CREATE TABLE IF NOT EXISTS public.subcategories (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  category_id uuid NOT NULL REFERENCES public.categories(id) ON DELETE CASCADE,
  name text NOT NULL,
  description text,
  required_fields jsonb NOT NULL DEFAULT '[]'::jsonb,
  suggested_priority public.occurrence_priority NOT NULL DEFAULT 'medium',
  is_active boolean NOT NULL DEFAULT true,
  display_order integer NOT NULL DEFAULT 0,
  UNIQUE (category_id, name)
);

-- 7. Ocorrências Urbanas (RN001-RN030 + Separação exata vs pública 6.2)
CREATE TABLE IF NOT EXISTS public.occurrences (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  municipality_id uuid NOT NULL REFERENCES public.municipalities(id) ON DELETE CASCADE,
  protocol text NOT NULL UNIQUE,
  client_request_id uuid NOT NULL UNIQUE, -- Garante idempotência RN019
  citizen_id uuid NOT NULL REFERENCES public.users_profiles(id) ON DELETE RESTRICT,
  category_id uuid NOT NULL REFERENCES public.categories(id) ON DELETE RESTRICT,
  subcategory_id uuid REFERENCES public.subcategories(id) ON DELETE SET NULL,
  department_id uuid REFERENCES public.departments(id) ON DELETE SET NULL,
  assigned_agent_id uuid REFERENCES public.users_profiles(id) ON DELETE SET NULL,
  neighborhood_id uuid REFERENCES public.neighborhoods(id) ON DELETE SET NULL,
  title text NOT NULL,
  description text NOT NULL,
  normalized_address text NOT NULL,
  reference_point text,
  -- Coordenadas operacionais privadas
  exact_latitude double precision NOT NULL,
  exact_longitude double precision NOT NULL,
  exact_location extensions.geography(Point, 4326) NOT NULL,
  -- Coordenadas aproximadas (~110m) para mapa público (Seção 6.2 / RN025)
  public_latitude double precision NOT NULL,
  public_longitude double precision NOT NULL,
  public_location extensions.geography(Point, 4326) NOT NULL,
  location_accuracy_meters integer,
  status public.occurrence_status NOT NULL DEFAULT 'received',
  priority public.occurrence_priority NOT NULL DEFAULT 'medium',
  priority_reason text,
  is_public boolean NOT NULL DEFAULT true,
  is_moderated boolean NOT NULL DEFAULT false,
  moderation_hidden boolean NOT NULL DEFAULT false,
  support_count integer NOT NULL DEFAULT 1,
  duplicate_of_id uuid REFERENCES public.occurrences(id) ON DELETE SET NULL,
  rejection_reason text,
  sla_triage_due_at timestamptz,
  sla_update_due_at timestamptz,
  expected_resolution_at timestamptz,
  resolved_at timestamptz,
  closed_at timestamptz,
  reopened_count integer NOT NULL DEFAULT 0,
  server_received_at timestamptz NOT NULL DEFAULT now(), -- RN003: data/hora do servidor
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.occurrence_attachments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  occurrence_id uuid NOT NULL REFERENCES public.occurrences(id) ON DELETE CASCADE,
  uploaded_by uuid NOT NULL REFERENCES public.users_profiles(id) ON DELETE RESTRICT,
  storage_bucket text NOT NULL DEFAULT 'occurrence-attachments',
  storage_path text NOT NULL,
  mime_type text NOT NULL,
  size_bytes bigint NOT NULL,
  is_public_approved boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.occurrence_status_history (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  occurrence_id uuid NOT NULL REFERENCES public.occurrences(id) ON DELETE CASCADE,
  from_status public.occurrence_status,
  to_status public.occurrence_status NOT NULL,
  changed_by uuid REFERENCES public.users_profiles(id) ON DELETE SET NULL,
  reason text,
  public_note text,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Comentários públicos vs notas internas (RN008: notas internas nunca visíveis ao cidadão)
CREATE TABLE IF NOT EXISTS public.occurrence_comments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  occurrence_id uuid NOT NULL REFERENCES public.occurrences(id) ON DELETE CASCADE,
  author_id uuid NOT NULL REFERENCES public.users_profiles(id) ON DELETE RESTRICT,
  body text NOT NULL,
  is_internal boolean NOT NULL DEFAULT false,
  attachment_path text,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Apoios comunitários anti-abuso (Seção 4.10)
CREATE TABLE IF NOT EXISTS public.occurrence_supports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  occurrence_id uuid NOT NULL REFERENCES public.occurrences(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.users_profiles(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (occurrence_id, user_id)
);

-- Vínculo de duplicidade sem apagar protocolo original (RN013 / RN014)
CREATE TABLE IF NOT EXISTS public.duplicate_links (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  primary_occurrence_id uuid NOT NULL REFERENCES public.occurrences(id) ON DELETE CASCADE,
  duplicate_occurrence_id uuid NOT NULL UNIQUE REFERENCES public.occurrences(id) ON DELETE CASCADE,
  similarity_score numeric(4,3),
  linked_by uuid NOT NULL REFERENCES public.users_profiles(id) ON DELETE RESTRICT,
  link_reason text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (primary_occurrence_id <> duplicate_occurrence_id)
);

-- 8. Ordens de Serviço e Execução em Campo (Seção 9 e 10)
CREATE TABLE IF NOT EXISTS public.work_orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  municipality_id uuid NOT NULL REFERENCES public.municipalities(id) ON DELETE CASCADE,
  os_number text NOT NULL UNIQUE,
  occurrence_id uuid NOT NULL REFERENCES public.occurrences(id) ON DELETE CASCADE,
  department_id uuid NOT NULL REFERENCES public.departments(id) ON DELETE RESTRICT,
  team_id uuid REFERENCES public.teams(id) ON DELETE SET NULL,
  assigned_user_id uuid REFERENCES public.users_profiles(id) ON DELETE SET NULL,
  title text NOT NULL,
  instructions text NOT NULL,
  normalized_address text NOT NULL,
  exact_latitude double precision NOT NULL,
  exact_longitude double precision NOT NULL,
  priority public.occurrence_priority NOT NULL DEFAULT 'medium',
  status public.work_order_status NOT NULL DEFAULT 'open',
  checklist jsonb NOT NULL DEFAULT '[]'::jsonb,
  scheduled_for timestamptz,
  sla_due_at timestamptz,
  started_at timestamptz,
  paused_at timestamptz,
  completed_at timestamptz,
  validated_at timestamptz,
  validated_by uuid REFERENCES public.users_profiles(id) ON DELETE SET NULL,
  impediment_reason text,
  materials_used text,
  completion_notes text,
  validation_rejection_reason text,
  created_by uuid REFERENCES public.users_profiles(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.work_order_assignments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  work_order_id uuid NOT NULL REFERENCES public.work_orders(id) ON DELETE CASCADE,
  team_id uuid REFERENCES public.teams(id) ON DELETE SET NULL,
  user_id uuid REFERENCES public.users_profiles(id) ON DELETE SET NULL,
  assigned_by uuid NOT NULL REFERENCES public.users_profiles(id) ON DELETE RESTRICT,
  assigned_at timestamptz NOT NULL DEFAULT now(),
  unassigned_at timestamptz
);

CREATE TABLE IF NOT EXISTS public.work_order_evidence (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  work_order_id uuid NOT NULL REFERENCES public.work_orders(id) ON DELETE CASCADE,
  uploaded_by uuid NOT NULL REFERENCES public.users_profiles(id) ON DELETE RESTRICT,
  evidence_stage text NOT NULL CHECK (evidence_stage IN ('before', 'during', 'after', 'impediment')),
  storage_bucket text NOT NULL DEFAULT 'work-order-evidence',
  storage_path text NOT NULL,
  caption text,
  is_public_publishable boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 9. Notificações, Comunicados, SLA, Auditoria e Governança
CREATE TABLE IF NOT EXISTS public.notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.users_profiles(id) ON DELETE CASCADE,
  municipality_id uuid NOT NULL REFERENCES public.municipalities(id) ON DELETE CASCADE,
  occurrence_id uuid REFERENCES public.occurrences(id) ON DELETE CASCADE,
  work_order_id uuid REFERENCES public.work_orders(id) ON DELETE CASCADE,
  channel public.notification_channel NOT NULL DEFAULT 'in_app',
  title text NOT NULL,
  body text NOT NULL,
  route text NOT NULL,
  is_read boolean NOT NULL DEFAULT false,
  read_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.notification_preferences (
  user_id uuid PRIMARY KEY REFERENCES public.users_profiles(id) ON DELETE CASCADE,
  push_enabled boolean NOT NULL DEFAULT true,
  email_enabled boolean NOT NULL DEFAULT true,
  sms_enabled boolean NOT NULL DEFAULT false,
  whatsapp_enabled boolean NOT NULL DEFAULT false,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.announcements (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  municipality_id uuid NOT NULL REFERENCES public.municipalities(id) ON DELETE CASCADE,
  title text NOT NULL,
  body text NOT NULL,
  origin_label text NOT NULL,
  category text NOT NULL DEFAULT 'aviso',
  is_pinned boolean NOT NULL DEFAULT false,
  published_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz,
  created_by uuid REFERENCES public.users_profiles(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.service_level_policies (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  municipality_id uuid NOT NULL REFERENCES public.municipalities(id) ON DELETE CASCADE,
  category_id uuid REFERENCES public.categories(id) ON DELETE CASCADE,
  department_id uuid REFERENCES public.departments(id) ON DELETE CASCADE,
  triage_hours integer NOT NULL DEFAULT 24,
  forward_hours integer NOT NULL DEFAULT 48,
  first_update_hours integer NOT NULL DEFAULT 72,
  execution_estimate_hours integer,
  business_hours_only boolean NOT NULL DEFAULT true,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- Auditoria imutável (Seção 7.13 / RN016)
CREATE TABLE IF NOT EXISTS public.audit_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  municipality_id uuid REFERENCES public.municipalities(id) ON DELETE SET NULL,
  actor_id uuid REFERENCES public.users_profiles(id) ON DELETE SET NULL,
  action text NOT NULL,
  entity_name text NOT NULL,
  entity_id text NOT NULL,
  old_values jsonb,
  new_values jsonb,
  ip_address text,
  user_agent text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.integrations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  municipality_id uuid NOT NULL REFERENCES public.municipalities(id) ON DELETE CASCADE,
  provider_key text NOT NULL,
  name text NOT NULL,
  integration_type text NOT NULL,
  status text NOT NULL DEFAULT 'configured',
  config_public jsonb NOT NULL DEFAULT '{}'::jsonb,
  last_healthcheck_at timestamptz,
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (municipality_id, provider_key)
);

CREATE TABLE IF NOT EXISTS public.webhook_deliveries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  integration_id uuid NOT NULL REFERENCES public.integrations(id) ON DELETE CASCADE,
  event_name text NOT NULL,
  idempotency_key text NOT NULL UNIQUE,
  payload jsonb NOT NULL,
  response_status integer,
  attempts integer NOT NULL DEFAULT 0,
  next_retry_at timestamptz,
  delivered_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.app_configurations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  municipality_id uuid NOT NULL REFERENCES public.municipalities(id) ON DELETE CASCADE,
  config_key text NOT NULL,
  config_value jsonb NOT NULL,
  updated_by uuid REFERENCES public.users_profiles(id) ON DELETE SET NULL,
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (municipality_id, config_key)
);

-- LGPD (Consentimentos + Solicitações de Titulares)
CREATE TABLE IF NOT EXISTS public.consent_records (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.users_profiles(id) ON DELETE CASCADE,
  municipality_id uuid REFERENCES public.municipalities(id) ON DELETE SET NULL,
  consent_type text NOT NULL,
  document_version text NOT NULL,
  accepted boolean NOT NULL,
  accepted_at timestamptz NOT NULL DEFAULT now(),
  revoked_at timestamptz
);

CREATE TABLE IF NOT EXISTS public.data_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.users_profiles(id) ON DELETE CASCADE,
  municipality_id uuid REFERENCES public.municipalities(id) ON DELETE SET NULL,
  request_type text NOT NULL CHECK (request_type IN ('export', 'correction', 'deletion')),
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'in_review', 'completed', 'rejected')),
  notes text,
  requested_at timestamptz NOT NULL DEFAULT now(),
  processed_at timestamptz,
  processed_by uuid REFERENCES public.users_profiles(id) ON DELETE SET NULL
);

-- Avaliações de atendimento (Seção 4.13)
CREATE TABLE IF NOT EXISTS public.feedbacks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  occurrence_id uuid NOT NULL UNIQUE REFERENCES public.occurrences(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.users_profiles(id) ON DELETE CASCADE,
  problem_resolved boolean NOT NULL,
  rating integer NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment text,
  requests_reopen boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Análises assistidas por IA com revisão humana obrigatória (Seção 12 / RN024)
CREATE TABLE IF NOT EXISTS public.ai_analyses (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  occurrence_id uuid NOT NULL REFERENCES public.occurrences(id) ON DELETE CASCADE,
  analysis_type text NOT NULL CHECK (analysis_type IN ('image_classification', 'duplicate_detection', 'description_assist', 'triage_suggestion')),
  model_name text NOT NULL,
  model_version text NOT NULL,
  suggested_payload jsonb NOT NULL,
  confidence_score numeric(4,3) NOT NULL CHECK (confidence_score >= 0 AND confidence_score <= 1),
  human_decision text NOT NULL DEFAULT 'pending' CHECK (human_decision IN ('pending', 'accepted', 'rejected', 'edited')),
  reviewed_by uuid REFERENCES public.users_profiles(id) ON DELETE SET NULL,
  reviewed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Moderação e prevenção de abusos (Seção 13)
CREATE TABLE IF NOT EXISTS public.abuse_reports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  occurrence_id uuid NOT NULL REFERENCES public.occurrences(id) ON DELETE CASCADE,
  reporter_id uuid NOT NULL REFERENCES public.users_profiles(id) ON DELETE CASCADE,
  reason text NOT NULL,
  details text,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'hidden', 'dismissed', 'confirmed')),
  reviewed_by uuid REFERENCES public.users_profiles(id) ON DELETE SET NULL,
  reviewed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- ============================================================================
-- Índices de Performance & Índices RLS / Espaciais (PostGIS)
-- ============================================================================
CREATE INDEX IF NOT EXISTS idx_neighborhoods_municipality ON public.neighborhoods (municipality_id);
CREATE INDEX IF NOT EXISTS idx_neighborhoods_centroid ON public.neighborhoods USING GIST (centroid);
CREATE INDEX IF NOT EXISTS idx_role_assignments_user ON public.user_role_assignments (user_id, municipality_id, is_active);
CREATE INDEX IF NOT EXISTS idx_departments_municipality ON public.departments (municipality_id);
CREATE INDEX IF NOT EXISTS idx_teams_dept ON public.teams (municipality_id, department_id);
CREATE INDEX IF NOT EXISTS idx_categories_muni ON public.categories (municipality_id, display_order);

CREATE INDEX IF NOT EXISTS idx_occurrences_muni_status ON public.occurrences (municipality_id, status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_occurrences_citizen ON public.occurrences (citizen_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_occurrences_dept ON public.occurrences (department_id, status);
CREATE INDEX IF NOT EXISTS idx_occurrences_neighborhood ON public.occurrences (neighborhood_id);
CREATE INDEX IF NOT EXISTS idx_occurrences_exact_geo ON public.occurrences USING GIST (exact_location);
CREATE INDEX IF NOT EXISTS idx_occurrences_public_geo ON public.occurrences USING GIST (public_location);

CREATE INDEX IF NOT EXISTS idx_occ_comments_occ ON public.occurrence_comments (occurrence_id, is_internal, created_at);
CREATE INDEX IF NOT EXISTS idx_occ_history_occ ON public.occurrence_status_history (occurrence_id, created_at);
CREATE INDEX IF NOT EXISTS idx_work_orders_muni_status ON public.work_orders (municipality_id, status, priority);
CREATE INDEX IF NOT EXISTS idx_work_orders_team ON public.work_orders (team_id, status);
CREATE INDEX IF NOT EXISTS idx_work_orders_occ ON public.work_orders (occurrence_id);
CREATE INDEX IF NOT EXISTS idx_notifications_user_unread ON public.notifications (user_id, is_read, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_logs_muni_time ON public.audit_logs (municipality_id, created_at DESC);
