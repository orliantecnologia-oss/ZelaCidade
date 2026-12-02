-- ============================================================================
-- ZelaCidade — Migration 0007: Gestão Avançada de Catálogos, Equipes & Engajamento
-- ============================================================================

-- 1. Tabela de seguidores de ocorrências públicas (acompanhamento comunitário)
CREATE TABLE IF NOT EXISTS public.occurrence_followers (
  occurrence_id uuid NOT NULL REFERENCES public.occurrences(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (occurrence_id, user_id)
);

ALTER TABLE public.occurrence_followers ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "occurrence_followers_self_manage" ON public.occurrence_followers;
CREATE POLICY "occurrence_followers_self_manage"
ON public.occurrence_followers
FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- 2. Políticas de escrita administrativa para catálogos e equipes (RN003 / RBAC)
DROP POLICY IF EXISTS "categories_admin_manage" ON public.categories;
CREATE POLICY "categories_admin_manage"
ON public.categories
FOR ALL
USING (public.is_admin_or_triage(municipality_id))
WITH CHECK (public.is_admin_or_triage(municipality_id));

DROP POLICY IF EXISTS "teams_admin_manage" ON public.teams;
CREATE POLICY "teams_admin_manage"
ON public.teams
FOR ALL
USING (public.is_admin_or_triage(municipality_id))
WITH CHECK (public.is_admin_or_triage(municipality_id));

DROP POLICY IF EXISTS "announcements_admin_update" ON public.announcements;
CREATE POLICY "announcements_admin_update"
ON public.announcements
FOR UPDATE
USING (public.is_admin_or_triage(municipality_id))
WITH CHECK (public.is_admin_or_triage(municipality_id));
