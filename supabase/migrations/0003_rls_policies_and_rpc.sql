-- ============================================================================
-- ZelaCidade — Migration 0003: RLS, Triggers, Public Anonymized Feed & RPCs
-- Segurança Estrita (Zero exposição de PII ou notas internas ao cidadão)
-- ============================================================================

-- 1. Trigger padrão de updated_at
CREATE OR REPLACE FUNCTION public.tg_set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

DO $$
DECLARE tbl text;
BEGIN
  FOREACH tbl IN ARRAY ARRAY[
    'municipalities', 'users_profiles', 'citizen_profiles', 'staff_profiles',
    'departments', 'teams', 'categories', 'occurrences', 'work_orders',
    'notification_preferences', 'service_level_policies', 'integrations', 'app_configurations'
  ] LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS set_updated_at_%I ON public.%I;', tbl, tbl);
    EXECUTE format(
      'CREATE TRIGGER set_updated_at_%I BEFORE UPDATE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.tg_set_updated_at();',
      tbl, tbl
    );
  END LOOP;
END $$;

-- 2. Auditoria estritamente imutável (append-only)
CREATE OR REPLACE FUNCTION public.tg_immutable_audit_log()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  RAISE EXCEPTION 'audit_logs is append-only and cannot be modified or deleted';
END;
$$;

DROP TRIGGER IF EXISTS trg_audit_immutable_upd ON public.audit_logs;
CREATE TRIGGER trg_audit_immutable_upd
  BEFORE UPDATE OR DELETE ON public.audit_logs
  FOR EACH ROW EXECUTE FUNCTION public.tg_immutable_audit_log();

-- 3. Tabela sanitizada para o Mapa Público (Seção 6.2 e RN025 — ZERO PII / ZERO coordenada exata)
CREATE TABLE IF NOT EXISTS public.public_occurrence_cards (
  occurrence_id uuid PRIMARY KEY REFERENCES public.occurrences(id) ON DELETE CASCADE,
  municipality_id uuid NOT NULL REFERENCES public.municipalities(id) ON DELETE CASCADE,
  protocol text NOT NULL,
  category_id uuid NOT NULL REFERENCES public.categories(id) ON DELETE CASCADE,
  subcategory_id uuid REFERENCES public.subcategories(id) ON DELETE SET NULL,
  neighborhood_id uuid REFERENCES public.neighborhoods(id) ON DELETE SET NULL,
  department_id uuid REFERENCES public.departments(id) ON DELETE SET NULL,
  title text NOT NULL,
  public_summary text NOT NULL,
  approximate_address text NOT NULL,
  public_latitude double precision NOT NULL,
  public_longitude double precision NOT NULL,
  public_location extensions.geography(Point, 4326) NOT NULL,
  status public.occurrence_status NOT NULL,
  priority public.occurrence_priority NOT NULL,
  support_count integer NOT NULL DEFAULT 1,
  is_visible boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL,
  updated_at timestamptz NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_public_cards_muni_status
  ON public.public_occurrence_cards (municipality_id, is_visible, status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_public_cards_geo
  ON public.public_occurrence_cards USING GIST (public_location);

-- Trigger que sincroniza automaticamente o feed público anonimizando coordenadas (~110m)
CREATE OR REPLACE FUNCTION public.tg_sync_public_occurrence_card()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_pub_lat double precision;
  v_pub_lng double precision;
BEGIN
  -- Snap aproximado a ~110m (0.001 grau) para proteger privacidade residencial (Seção 6.2)
  v_pub_lat := round(NEW.exact_latitude::numeric, 3)::double precision;
  v_pub_lng := round(NEW.exact_longitude::numeric, 3)::double precision;

  NEW.exact_location := ST_SetSRID(ST_MakePoint(NEW.exact_longitude, NEW.exact_latitude), 4326)::geography;
  NEW.public_latitude := v_pub_lat;
  NEW.public_longitude := v_pub_lng;
  NEW.public_location := ST_SetSRID(ST_MakePoint(v_pub_lng, v_pub_lat), 4326)::geography;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_occurrences_before_write ON public.occurrences;
CREATE TRIGGER trg_occurrences_before_write
  BEFORE INSERT OR UPDATE OF exact_latitude, exact_longitude ON public.occurrences
  FOR EACH ROW EXECUTE FUNCTION public.tg_sync_public_occurrence_card();

CREATE OR REPLACE FUNCTION public.tg_upsert_public_occurrence_card()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
BEGIN
  INSERT INTO public.public_occurrence_cards (
    occurrence_id, municipality_id, protocol, category_id, subcategory_id,
    neighborhood_id, department_id, title, public_summary, approximate_address,
    public_latitude, public_longitude, public_location, status, priority,
    support_count, is_visible, created_at, updated_at
  )
  VALUES (
    NEW.id, NEW.municipality_id, NEW.protocol, NEW.category_id, NEW.subcategory_id,
    NEW.neighborhood_id, NEW.department_id, NEW.title, left(NEW.description, 220),
    split_part(NEW.normalized_address, ',', 1),
    NEW.public_latitude, NEW.public_longitude, NEW.public_location,
    NEW.status, NEW.priority, NEW.support_count,
    (NEW.is_public AND NOT NEW.moderation_hidden),
    NEW.created_at, NEW.updated_at
  )
  ON CONFLICT (occurrence_id) DO UPDATE SET
    category_id = EXCLUDED.category_id,
    subcategory_id = EXCLUDED.subcategory_id,
    neighborhood_id = EXCLUDED.neighborhood_id,
    department_id = EXCLUDED.department_id,
    title = EXCLUDED.title,
    public_summary = EXCLUDED.public_summary,
    approximate_address = EXCLUDED.approximate_address,
    public_latitude = EXCLUDED.public_latitude,
    public_longitude = EXCLUDED.public_longitude,
    public_location = EXCLUDED.public_location,
    status = EXCLUDED.status,
    priority = EXCLUDED.priority,
    support_count = EXCLUDED.support_count,
    is_visible = EXCLUDED.is_visible,
    updated_at = EXCLUDED.updated_at;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_occurrences_after_write ON public.occurrences;
CREATE TRIGGER trg_occurrences_after_write
  AFTER INSERT OR UPDATE ON public.occurrences
  FOR EACH ROW EXECUTE FUNCTION public.tg_upsert_public_occurrence_card();

-- 4. Funções de autorização baseadas em tabelas controladas pelo servidor (nunca user_metadata)
CREATE OR REPLACE FUNCTION public.has_municipality_role(
  p_municipality_id uuid,
  p_roles public.app_role_code[]
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.user_role_assignments ura
    WHERE ura.user_id = (SELECT auth.uid())
      AND ura.municipality_id = p_municipality_id
      AND ura.is_active = true
      AND ura.role_code = ANY(p_roles)
  );
$$;

CREATE OR REPLACE FUNCTION public.is_staff(p_municipality_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT public.has_municipality_role(
    p_municipality_id,
    ARRAY[
      'triage_agent'::public.app_role_code,
      'sector_manager'::public.app_role_code,
      'field_team'::public.app_role_code,
      'institutional_admin'::public.app_role_code,
      'platform_admin'::public.app_role_code
    ]
  );
$$;

CREATE OR REPLACE FUNCTION public.is_admin_or_triage(p_municipality_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT public.has_municipality_role(
    p_municipality_id,
    ARRAY[
      'triage_agent'::public.app_role_code,
      'sector_manager'::public.app_role_code,
      'institutional_admin'::public.app_role_code,
      'platform_admin'::public.app_role_code
    ]
  );
$$;

CREATE OR REPLACE FUNCTION public.is_team_assigned(p_team_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.team_members tm
    WHERE tm.team_id = p_team_id
      AND tm.user_id = (SELECT auth.uid())
      AND tm.is_active = true
  );
$$;

-- 5. Bootstrap automático de perfil no Auth Signup
CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_default_muni uuid;
BEGIN
  SELECT id INTO v_default_muni
  FROM public.municipalities
  WHERE slug = 'itaperuna-rj'
  LIMIT 1;

  INSERT INTO public.users_profiles (id, preferred_municipality_id, full_name, phone, email)
  VALUES (
    NEW.id,
    v_default_muni,
    COALESCE(NULLIF(trim(NEW.raw_user_meta_data ->> 'full_name'), ''), 'Cidadão'),
    NEW.phone,
    NEW.email
  )
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO public.citizen_profiles (user_id)
  VALUES (NEW.id)
  ON CONFLICT (user_id) DO NOTHING;

  INSERT INTO public.notification_preferences (user_id)
  VALUES (NEW.id)
  ON CONFLICT (user_id) DO NOTHING;

  IF v_default_muni IS NOT NULL THEN
    INSERT INTO public.user_role_assignments (user_id, municipality_id, role_code)
    VALUES (NEW.id, v_default_muni, 'citizen')
    ON CONFLICT (user_id, municipality_id, role_code) DO NOTHING;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_auth_user();

-- 6. Habilitação obrigatória de RLS em TODAS as tabelas
ALTER TABLE public.municipalities ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.neighborhoods ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.users_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.citizen_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.staff_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.role_permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_role_assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.departments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.teams ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.team_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subcategories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.occurrences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.public_occurrence_cards ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.occurrence_attachments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.occurrence_status_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.occurrence_comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.occurrence_supports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.duplicate_links ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.work_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.work_order_assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.work_order_evidence ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_preferences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.announcements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.service_level_policies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.integrations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.webhook_deliveries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.app_configurations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.consent_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.data_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.feedbacks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_analyses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.abuse_reports ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- Políticas RLS Mínimas (Least Privilege)
-- ============================================================================

-- Catálogos públicos (somente leitura para anon/authenticated)
CREATE POLICY "muni_public_read" ON public.municipalities FOR SELECT TO anon, authenticated USING (is_active = true);
CREATE POLICY "muni_admin_write" ON public.municipalities FOR ALL TO authenticated USING (public.has_municipality_role(id, ARRAY['institutional_admin'::public.app_role_code, 'platform_admin'::public.app_role_code]));

CREATE POLICY "neighborhoods_public_read" ON public.neighborhoods FOR SELECT TO anon, authenticated USING (is_active = true);
CREATE POLICY "neighborhoods_admin_write" ON public.neighborhoods FOR ALL TO authenticated USING (public.has_municipality_role(municipality_id, ARRAY['institutional_admin'::public.app_role_code, 'platform_admin'::public.app_role_code]));

CREATE POLICY "categories_public_read" ON public.categories FOR SELECT TO anon, authenticated USING (is_active = true);
CREATE POLICY "categories_admin_write" ON public.categories FOR ALL TO authenticated USING (public.has_municipality_role(municipality_id, ARRAY['institutional_admin'::public.app_role_code, 'platform_admin'::public.app_role_code]));

CREATE POLICY "subcategories_public_read" ON public.subcategories FOR SELECT TO anon, authenticated USING (is_active = true);

CREATE POLICY "departments_read" ON public.departments FOR SELECT TO authenticated USING (true);
CREATE POLICY "departments_admin_write" ON public.departments FOR ALL TO authenticated USING (public.has_municipality_role(municipality_id, ARRAY['institutional_admin'::public.app_role_code, 'platform_admin'::public.app_role_code]));

CREATE POLICY "announcements_public_read" ON public.announcements FOR SELECT TO anon, authenticated USING (published_at <= now() AND (expires_at IS NULL OR expires_at > now()));
CREATE POLICY "announcements_admin_write" ON public.announcements FOR ALL TO authenticated USING (public.is_admin_or_triage(municipality_id));

-- Feed público sanitizado (ZERO PII)
CREATE POLICY "public_cards_read" ON public.public_occurrence_cards FOR SELECT TO anon, authenticated USING (is_visible = true);

-- Perfis e LGPD
CREATE POLICY "users_profile_self_or_staff" ON public.users_profiles FOR SELECT TO authenticated
  USING (id = (SELECT auth.uid()) OR EXISTS (SELECT 1 FROM public.user_role_assignments ura WHERE ura.user_id = (SELECT auth.uid()) AND ura.role_code IN ('triage_agent','sector_manager','institutional_admin','platform_admin')));
CREATE POLICY "users_profile_update_own" ON public.users_profiles FOR UPDATE TO authenticated
  USING (id = (SELECT auth.uid())) WITH CHECK (id = (SELECT auth.uid()));

CREATE POLICY "citizen_profile_own" ON public.citizen_profiles FOR ALL TO authenticated
  USING (user_id = (SELECT auth.uid())) WITH CHECK (user_id = (SELECT auth.uid()));

CREATE POLICY "staff_profile_read" ON public.staff_profiles FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()) OR public.is_admin_or_triage(municipality_id));

CREATE POLICY "roles_read" ON public.roles FOR SELECT TO authenticated USING (true);
CREATE POLICY "role_assignments_read" ON public.user_role_assignments FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()) OR public.has_municipality_role(municipality_id, ARRAY['institutional_admin'::public.app_role_code, 'platform_admin'::public.app_role_code]));

CREATE POLICY "teams_staff_read" ON public.teams FOR SELECT TO authenticated USING (public.is_staff(municipality_id));
CREATE POLICY "teams_admin_write" ON public.teams FOR ALL TO authenticated USING (public.has_municipality_role(municipality_id, ARRAY['sector_manager'::public.app_role_code, 'institutional_admin'::public.app_role_code, 'platform_admin'::public.app_role_code]));
CREATE POLICY "team_members_read" ON public.team_members FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()) OR EXISTS (SELECT 1 FROM public.teams t WHERE t.id = team_id AND public.is_admin_or_triage(t.municipality_id)));

-- Ocorrências: cidadão vê somente as suas; equipe vê somente atribuídas/município; admin/triagem vê do município
CREATE POLICY "occurrences_citizen_or_staff_read" ON public.occurrences FOR SELECT TO authenticated
  USING (citizen_id = (SELECT auth.uid()) OR public.is_staff(municipality_id));
CREATE POLICY "occurrences_citizen_insert" ON public.occurrences FOR INSERT TO authenticated
  WITH CHECK (citizen_id = (SELECT auth.uid()));
CREATE POLICY "occurrences_staff_update" ON public.occurrences FOR UPDATE TO authenticated
  USING (public.is_admin_or_triage(municipality_id));

-- Anexos & Histórico
CREATE POLICY "attachments_read" ON public.occurrence_attachments FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.occurrences o WHERE o.id = occurrence_id AND (o.citizen_id = (SELECT auth.uid()) OR public.is_staff(o.municipality_id))));
CREATE POLICY "attachments_insert" ON public.occurrence_attachments FOR INSERT TO authenticated
  WITH CHECK (uploaded_by = (SELECT auth.uid()));

CREATE POLICY "history_read" ON public.occurrence_status_history FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.occurrences o WHERE o.id = occurrence_id AND (o.citizen_id = (SELECT auth.uid()) OR public.is_staff(o.municipality_id))));

-- Comentários: RN008 — cidadão JAMAIS enxerga is_internal = true
CREATE POLICY "comments_read" ON public.occurrence_comments FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.occurrences o
      WHERE o.id = occurrence_id
        AND (
          public.is_staff(o.municipality_id)
          OR (o.citizen_id = (SELECT auth.uid()) AND is_internal = false)
        )
    )
  );
CREATE POLICY "comments_insert" ON public.occurrence_comments FOR INSERT TO authenticated
  WITH CHECK (
    author_id = (SELECT auth.uid())
    AND (
      is_internal = false
      OR EXISTS (SELECT 1 FROM public.occurrences o WHERE o.id = occurrence_id AND public.is_staff(o.municipality_id))
    )
  );

-- Apoios, Duplicidades e Avaliações
CREATE POLICY "supports_read" ON public.occurrence_supports FOR SELECT TO authenticated USING (true);
CREATE POLICY "supports_own_write" ON public.occurrence_supports FOR ALL TO authenticated
  USING (user_id = (SELECT auth.uid())) WITH CHECK (user_id = (SELECT auth.uid()));

CREATE POLICY "dup_links_staff" ON public.duplicate_links FOR ALL TO authenticated
  USING (EXISTS (SELECT 1 FROM public.occurrences o WHERE o.id = primary_occurrence_id AND public.is_staff(o.municipality_id)));

CREATE POLICY "feedbacks_own_or_staff" ON public.feedbacks FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()) OR EXISTS (SELECT 1 FROM public.occurrences o WHERE o.id = occurrence_id AND public.is_admin_or_triage(o.municipality_id)));
CREATE POLICY "feedbacks_own_insert" ON public.feedbacks FOR INSERT TO authenticated
  WITH CHECK (user_id = (SELECT auth.uid()));

-- Ordens de Serviço e Evidências
CREATE POLICY "work_orders_staff_read" ON public.work_orders FOR SELECT TO authenticated
  USING (
    public.is_admin_or_triage(municipality_id)
    OR assigned_user_id = (SELECT auth.uid())
    OR (team_id IS NOT NULL AND public.is_team_assigned(team_id))
  );
CREATE POLICY "work_orders_admin_manage" ON public.work_orders FOR ALL TO authenticated
  USING (public.is_admin_or_triage(municipality_id));
CREATE POLICY "work_orders_team_update" ON public.work_orders FOR UPDATE TO authenticated
  USING (assigned_user_id = (SELECT auth.uid()) OR (team_id IS NOT NULL AND public.is_team_assigned(team_id)));

CREATE POLICY "wo_evidence_read" ON public.work_order_evidence FOR SELECT TO authenticated
  USING (
    is_public_publishable = true
    OR EXISTS (SELECT 1 FROM public.work_orders w WHERE w.id = work_order_id AND public.is_staff(w.municipality_id))
  );
CREATE POLICY "wo_evidence_insert" ON public.work_order_evidence FOR INSERT TO authenticated
  WITH CHECK (uploaded_by = (SELECT auth.uid()));

-- Notificações, Preferências, LGPD, Moderação, Auditoria
CREATE POLICY "notifications_own" ON public.notifications FOR ALL TO authenticated
  USING (user_id = (SELECT auth.uid())) WITH CHECK (user_id = (SELECT auth.uid()));
CREATE POLICY "notif_prefs_own" ON public.notification_preferences FOR ALL TO authenticated
  USING (user_id = (SELECT auth.uid())) WITH CHECK (user_id = (SELECT auth.uid()));
CREATE POLICY "consents_own" ON public.consent_records FOR ALL TO authenticated
  USING (user_id = (SELECT auth.uid())) WITH CHECK (user_id = (SELECT auth.uid()));
CREATE POLICY "data_requests_own_or_admin" ON public.data_requests FOR ALL TO authenticated
  USING (user_id = (SELECT auth.uid()) OR (municipality_id IS NOT NULL AND public.has_municipality_role(municipality_id, ARRAY['institutional_admin'::public.app_role_code, 'platform_admin'::public.app_role_code])));
CREATE POLICY "abuse_reports_insert" ON public.abuse_reports FOR INSERT TO authenticated
  WITH CHECK (reporter_id = (SELECT auth.uid()));
CREATE POLICY "abuse_reports_admin" ON public.abuse_reports FOR ALL TO authenticated
  USING (EXISTS (SELECT 1 FROM public.occurrences o WHERE o.id = occurrence_id AND public.is_admin_or_triage(o.municipality_id)));
CREATE POLICY "audit_admin_read" ON public.audit_logs FOR SELECT TO authenticated
  USING (municipality_id IS NOT NULL AND public.has_municipality_role(municipality_id, ARRAY['institutional_admin'::public.app_role_code, 'platform_admin'::public.app_role_code]));
CREATE POLICY "ai_staff_all" ON public.ai_analyses FOR ALL TO authenticated
  USING (EXISTS (SELECT 1 FROM public.occurrences o WHERE o.id = occurrence_id AND public.is_admin_or_triage(o.municipality_id)));
CREATE POLICY "sla_admin" ON public.service_level_policies FOR ALL TO authenticated
  USING (public.is_admin_or_triage(municipality_id));
CREATE POLICY "integrations_admin" ON public.integrations FOR ALL TO authenticated
  USING (public.has_municipality_role(municipality_id, ARRAY['institutional_admin'::public.app_role_code, 'platform_admin'::public.app_role_code]));
CREATE POLICY "app_config_read" ON public.app_configurations FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "app_config_admin" ON public.app_configurations FOR ALL TO authenticated
  USING (public.has_municipality_role(municipality_id, ARRAY['institutional_admin'::public.app_role_code, 'platform_admin'::public.app_role_code]));

-- ============================================================================
-- RPCs Atômicas & PostGIS (RN001-RN003, RN006, RN013, RN019)
-- ============================================================================

-- A. Busca espacial anti-duplicidade via PostGIS (Seção 12.2 / 4.10)
CREATE OR REPLACE FUNCTION public.find_nearby_occurrences(
  p_municipality_id uuid,
  p_category_id uuid,
  p_latitude double precision,
  p_longitude double precision,
  p_radius_meters integer DEFAULT 60
)
RETURNS TABLE (
  occurrence_id uuid,
  protocol text,
  title text,
  approximate_address text,
  status public.occurrence_status,
  support_count integer,
  distance_meters double precision,
  created_at timestamptz
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, extensions
AS $$
  SELECT
    c.occurrence_id,
    c.protocol,
    c.title,
    c.approximate_address,
    c.status,
    c.support_count,
    ST_Distance(
      c.public_location,
      ST_SetSRID(ST_MakePoint(p_longitude, p_latitude), 4326)::geography
    ) AS distance_meters,
    c.created_at
  FROM public.public_occurrence_cards c
  WHERE c.municipality_id = p_municipality_id
    AND c.category_id = p_category_id
    AND c.is_visible = true
    AND c.status NOT IN ('resolved', 'closed_without_execution')
    AND ST_DWithin(
      c.public_location,
      ST_SetSRID(ST_MakePoint(p_longitude, p_latitude), 4326)::geography,
      GREATEST(p_radius_meters, 30)
    )
  ORDER BY distance_meters ASC
  LIMIT 5;
$$;

-- B. Criação idempotente de ocorrência (RN001, RN002, RN003, RN006, RN019)
CREATE OR REPLACE FUNCTION public.create_occurrence_idempotent(
  p_client_request_id uuid,
  p_municipality_id uuid,
  p_category_id uuid,
  p_subcategory_id uuid,
  p_neighborhood_id uuid,
  p_title text,
  p_description text,
  p_normalized_address text,
  p_reference_point text,
  p_latitude double precision,
  p_longitude double precision,
  p_accuracy_meters integer DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_user_id uuid;
  v_existing public.occurrences%ROWTYPE;
  v_protocol text;
  v_dept_id uuid;
  v_priority public.occurrence_priority;
  v_sla_hours integer;
  v_occ_id uuid;
BEGIN
  v_user_id := (SELECT auth.uid());
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Autenticação obrigatória para registrar ocorrência.';
  END IF;

  -- Idempotência RN019: se client_request_id já existe, devolve o mesmo registro sem duplicar
  SELECT * INTO v_existing
  FROM public.occurrences
  WHERE client_request_id = p_client_request_id;

  IF FOUND THEN
    RETURN jsonb_build_object(
      'id', v_existing.id,
      'protocol', v_existing.protocol,
      'status', v_existing.status,
      'created_at', v_existing.created_at,
      'idempotent_hit', true
    );
  END IF;

  -- RN002: Protocolo único não previsível
  v_protocol := 'ZC-' || to_char(now(), 'YYYY') || '-' || upper(substring(replace(gen_random_uuid()::text, '-', '') from 1 for 6));

  SELECT default_department_id, default_priority, triage_sla_hours
  INTO v_dept_id, v_priority, v_sla_hours
  FROM public.categories
  WHERE id = p_category_id;

  INSERT INTO public.occurrences (
    municipality_id, protocol, client_request_id, citizen_id,
    category_id, subcategory_id, department_id, neighborhood_id,
    title, description, normalized_address, reference_point,
    exact_latitude, exact_longitude,
    exact_location, public_latitude, public_longitude, public_location,
    location_accuracy_meters, status, priority,
    sla_triage_due_at
  )
  VALUES (
    p_municipality_id, v_protocol, p_client_request_id, v_user_id,
    p_category_id, p_subcategory_id, v_dept_id, p_neighborhood_id,
    trim(p_title), trim(p_description), trim(p_normalized_address), NULLIF(trim(p_reference_point), ''),
    p_latitude, p_longitude,
    ST_SetSRID(ST_MakePoint(p_longitude, p_latitude), 4326)::geography,
    round(p_latitude::numeric, 3)::double precision,
    round(p_longitude::numeric, 3)::double precision,
    ST_SetSRID(ST_MakePoint(round(p_longitude::numeric, 3)::double precision, round(p_latitude::numeric, 3)::double precision), 4326)::geography,
    p_accuracy_meters, 'received', COALESCE(v_priority, 'medium'),
    now() + make_interval(hours => COALESCE(v_sla_hours, 24))
  )
  RETURNING id INTO v_occ_id;

  INSERT INTO public.occurrence_supports (occurrence_id, user_id)
  VALUES (v_occ_id, v_user_id)
  ON CONFLICT DO NOTHING;

  INSERT INTO public.occurrence_status_history (
    occurrence_id, from_status, to_status, changed_by, public_note
  ) VALUES (
    v_occ_id, NULL, 'received', v_user_id,
    'Registro recebido pela plataforma ZelaCidade e aguardando análise inicial.'
  );

  INSERT INTO public.notifications (
    user_id, municipality_id, occurrence_id, channel, title, body, route
  ) VALUES (
    v_user_id, p_municipality_id, v_occ_id, 'in_app',
    'Protocolo ' || v_protocol || ' gerado',
    'Sua ocorrência foi registrada com sucesso e entrou na fila de triagem.',
    '/occurrences/' || v_occ_id::text
  );

  RETURN jsonb_build_object(
    'id', v_occ_id,
    'protocol', v_protocol,
    'status', 'received',
    'created_at', now(),
    'idempotent_hit', false
  );
END;
$$;

-- C. Apoiar ocorrência existente (+1 anti-abuso)
CREATE OR REPLACE FUNCTION public.toggle_occurrence_support(p_occurrence_id uuid)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id uuid;
  v_exists boolean;
  v_new_count integer;
BEGIN
  v_user_id := (SELECT auth.uid());
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Autenticação obrigatória para apoiar ocorrência.';
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.occurrence_supports
    WHERE occurrence_id = p_occurrence_id AND user_id = v_user_id
  ) INTO v_exists;

  IF v_exists THEN
    DELETE FROM public.occurrence_supports
    WHERE occurrence_id = p_occurrence_id AND user_id = v_user_id;
  ELSE
    INSERT INTO public.occurrence_supports (occurrence_id, user_id)
    VALUES (p_occurrence_id, v_user_id);
  END IF;

  SELECT count(*)::integer INTO v_new_count
  FROM public.occurrence_supports
  WHERE occurrence_id = p_occurrence_id;

  UPDATE public.occurrences
  SET support_count = GREATEST(v_new_count, 1)
  WHERE id = p_occurrence_id;

  RETURN GREATEST(v_new_count, 1);
END;
$$;

-- D. Triagem administrativa com justificativa & auditoria obrigatórias (RN006, RN007, RN027)
CREATE OR REPLACE FUNCTION public.triage_occurrence(
  p_occurrence_id uuid,
  p_new_status public.occurrence_status,
  p_priority public.occurrence_priority,
  p_department_id uuid,
  p_reason text,
  p_public_note text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id uuid;
  v_occ public.occurrences%ROWTYPE;
BEGIN
  v_user_id := (SELECT auth.uid());
  SELECT * INTO v_occ FROM public.occurrences WHERE id = p_occurrence_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Ocorrência não encontrada.'; END IF;

  IF NOT public.is_admin_or_triage(v_occ.municipality_id) THEN
    RAISE EXCEPTION 'Permissão insuficiente para triagem.';
  END IF;

  IF p_new_status = 'closed_without_execution' AND COALESCE(trim(p_reason), '') = '' THEN
    RAISE EXCEPTION 'RN007: Encerramento sem execução exige motivo.';
  END IF;

  IF p_priority <> v_occ.priority AND COALESCE(trim(p_reason), '') = '' THEN
    RAISE EXCEPTION 'RN027: Mudança de prioridade exige justificativa.';
  END IF;

  UPDATE public.occurrences
  SET
    status = p_new_status,
    priority = p_priority,
    priority_reason = CASE WHEN p_priority <> v_occ.priority THEN p_reason ELSE priority_reason END,
    department_id = COALESCE(p_department_id, department_id),
    rejection_reason = CASE WHEN p_new_status = 'closed_without_execution' THEN p_reason ELSE rejection_reason END,
    resolved_at = CASE WHEN p_new_status = 'resolved' THEN now() ELSE resolved_at END,
    closed_at = CASE WHEN p_new_status = 'closed_without_execution' THEN now() ELSE closed_at END
  WHERE id = p_occurrence_id;

  INSERT INTO public.occurrence_status_history (
    occurrence_id, from_status, to_status, changed_by, reason, public_note
  ) VALUES (
    p_occurrence_id, v_occ.status, p_new_status, v_user_id, p_reason, p_public_note
  );

  INSERT INTO public.audit_logs (
    municipality_id, actor_id, action, entity_name, entity_id, old_values, new_values
  ) VALUES (
    v_occ.municipality_id, v_user_id, 'triage_occurrence', 'occurrences', p_occurrence_id::text,
    jsonb_build_object('status', v_occ.status, 'priority', v_occ.priority, 'department_id', v_occ.department_id),
    jsonb_build_object('status', p_new_status, 'priority', p_priority, 'department_id', p_department_id, 'reason', p_reason)
  );

  INSERT INTO public.notifications (
    user_id, municipality_id, occurrence_id, channel, title, body, route
  ) VALUES (
    v_occ.citizen_id, v_occ.municipality_id, p_occurrence_id, 'in_app',
    'Atualização no protocolo ' || v_occ.protocol,
    COALESCE(NULLIF(trim(p_public_note), ''), 'Sua solicitação recebeu uma nova atualização de atendimento.'),
    '/occurrences/' || p_occurrence_id::text
  );
END;
$$;

GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT SELECT ON public.municipalities, public.neighborhoods, public.categories, public.subcategories, public.announcements, public.public_occurrence_cards, public.app_configurations TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.find_nearby_occurrences(uuid, uuid, double precision, double precision, integer) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.create_occurrence_idempotent(uuid, uuid, uuid, uuid, uuid, text, text, text, text, double precision, double precision, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.toggle_occurrence_support(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.triage_occurrence(uuid, public.occurrence_status, public.occurrence_priority, uuid, text, text) TO authenticated;
