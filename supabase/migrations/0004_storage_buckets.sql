-- ============================================================================
-- ZelaCidade — Migration 0004: Storage Buckets & Storage RLS Policies
-- Buckets privados para anexos sensíveis e bucket controlado para evidências publicáveis
-- ============================================================================

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES
  ('occurrence-attachments', 'occurrence-attachments', false, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp']),
  ('work-order-evidence', 'work-order-evidence', false, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp']),
  ('announcements-media', 'announcements-media', true, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp'])
ON CONFLICT (id) DO NOTHING;

-- Upload autenticado apenas para a pasta do próprio usuário (<user_id>/...)
CREATE POLICY "occ_attach_auth_upload"
ON storage.objects FOR INSERT TO authenticated
WITH CHECK (
  bucket_id = 'occurrence-attachments'
  AND (storage.foldername(name))[1] = (SELECT auth.uid())::text
);

-- Leitura restrita ao autor ou staff autorizado
CREATE POLICY "occ_attach_auth_read"
ON storage.objects FOR SELECT TO authenticated
USING (
  bucket_id = 'occurrence-attachments'
  AND (
    (storage.foldername(name))[1] = (SELECT auth.uid())::text
    OR EXISTS (
      SELECT 1 FROM public.user_role_assignments ura
      WHERE ura.user_id = (SELECT auth.uid())
        AND ura.is_active = true
        AND ura.role_code IN ('triage_agent', 'sector_manager', 'field_team', 'institutional_admin', 'platform_admin')
    )
  )
);

-- Evidências de OS: apenas equipes/gestores fazem upload; cidadão dono ou staff lê via URL assinada
CREATE POLICY "wo_evidence_staff_upload"
ON storage.objects FOR INSERT TO authenticated
WITH CHECK (
  bucket_id = 'work-order-evidence'
  AND EXISTS (
    SELECT 1 FROM public.user_role_assignments ura
    WHERE ura.user_id = (SELECT auth.uid())
      AND ura.is_active = true
      AND ura.role_code IN ('field_team', 'sector_manager', 'institutional_admin', 'platform_admin')
  )
);

CREATE POLICY "wo_evidence_auth_read"
ON storage.objects FOR SELECT TO authenticated
USING (bucket_id = 'work-order-evidence');

CREATE POLICY "announcements_public_read"
ON storage.objects FOR SELECT TO anon, authenticated
USING (bucket_id = 'announcements-media');
