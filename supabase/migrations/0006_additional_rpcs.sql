-- ============================================================================
-- ZelaCidade — Migration 0006: RPCs de Ordens de Serviço, Reabertura & LGPD
-- ============================================================================

-- 1. Criar Ordem de Serviço vinculada a uma ocorrência (RN009, RN010)
CREATE OR REPLACE FUNCTION public.create_work_order(
  p_occurrence_id uuid,
  p_department_id uuid,
  p_team_id uuid,
  p_assigned_user_id uuid,
  p_title text,
  p_instructions text,
  p_priority public.occurrence_priority,
  p_scheduled_for timestamptz DEFAULT NULL,
  p_checklist jsonb DEFAULT '[]'::jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_actor uuid;
  v_occ public.occurrences%ROWTYPE;
  v_os_number text;
  v_wo_id uuid;
BEGIN
  v_actor := (SELECT auth.uid());
  SELECT * INTO v_occ FROM public.occurrences WHERE id = p_occurrence_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Ocorrência não encontrada.'; END IF;

  IF NOT public.is_admin_or_triage(v_occ.municipality_id) THEN
    RAISE EXCEPTION 'Permissão insuficiente para emitir Ordem de Serviço.';
  END IF;

  v_os_number := 'OS-' || to_char(now(), 'YYYY') || '-' || upper(substring(replace(gen_random_uuid()::text, '-', '') from 1 for 6));

  INSERT INTO public.work_orders (
    municipality_id, os_number, occurrence_id, department_id, team_id,
    assigned_user_id, title, instructions, normalized_address,
    exact_latitude, exact_longitude, priority,
    status, checklist, scheduled_for, sla_due_at, created_by
  )
  VALUES (
    v_occ.municipality_id, v_os_number, v_occ.id, p_department_id, p_team_id,
    p_assigned_user_id, trim(p_title), trim(p_instructions), v_occ.normalized_address,
    v_occ.exact_latitude, v_occ.exact_longitude, COALESCE(p_priority, v_occ.priority),
    CASE WHEN p_scheduled_for IS NOT NULL THEN 'scheduled'::public.work_order_status
         WHEN p_team_id IS NOT NULL OR p_assigned_user_id IS NOT NULL THEN 'assigned'::public.work_order_status
         ELSE 'awaiting_assignment'::public.work_order_status END,
    COALESCE(p_checklist, '[]'::jsonb), p_scheduled_for,
    now() + interval '72 hours', v_actor
  )
  RETURNING id INTO v_wo_id;

  INSERT INTO public.work_order_assignments (work_order_id, team_id, user_id, assigned_by)
  VALUES (v_wo_id, p_team_id, p_assigned_user_id, v_actor);

  UPDATE public.occurrences
  SET status = CASE WHEN p_scheduled_for IS NOT NULL THEN 'scheduled'::public.occurrence_status ELSE 'forwarded'::public.occurrence_status END,
      department_id = p_department_id
  WHERE id = v_occ.id;

  INSERT INTO public.occurrence_status_history (
    occurrence_id, from_status, to_status, changed_by, public_note
  ) VALUES (
    v_occ.id, v_occ.status,
    CASE WHEN p_scheduled_for IS NOT NULL THEN 'scheduled'::public.occurrence_status ELSE 'forwarded'::public.occurrence_status END,
    v_actor,
    'Ordem de Serviço ' || v_os_number || ' emitida para atendimento.'
  );

  INSERT INTO public.audit_logs (
    municipality_id, actor_id, action, entity_name, entity_id, new_values
  ) VALUES (
    v_occ.municipality_id, v_actor, 'create_work_order', 'work_orders', v_wo_id::text,
    jsonb_build_object('os_number', v_os_number, 'occurrence_id', v_occ.id, 'team_id', p_team_id)
  );

  RETURN jsonb_build_object('id', v_wo_id, 'os_number', v_os_number);
END;
$$;

-- 2. Atualização operacional da OS pela equipe em campo (RN011 / RN012)
CREATE OR REPLACE FUNCTION public.update_work_order_operational(
  p_work_order_id uuid,
  p_new_status public.work_order_status,
  p_notes text DEFAULT NULL,
  p_impediment_reason text DEFAULT NULL,
  p_materials_used text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_actor uuid;
  v_wo public.work_orders%ROWTYPE;
BEGIN
  v_actor := (SELECT auth.uid());
  SELECT * INTO v_wo FROM public.work_orders WHERE id = p_work_order_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Ordem de serviço não encontrada.'; END IF;

  IF NOT (public.is_admin_or_triage(v_wo.municipality_id)
          OR v_wo.assigned_user_id = v_actor
          OR (v_wo.team_id IS NOT NULL AND public.is_team_assigned(v_wo.team_id))) THEN
    RAISE EXCEPTION 'Permissão insuficiente para atualizar esta OS.';
  END IF;

  IF p_new_status = 'impeded' AND COALESCE(trim(p_impediment_reason), '') = '' THEN
    RAISE EXCEPTION 'Informe o motivo do impedimento operacional.';
  END IF;

  UPDATE public.work_orders
  SET
    status = p_new_status,
    started_at = CASE WHEN p_new_status = 'in_execution' AND started_at IS NULL THEN now() ELSE started_at END,
    paused_at = CASE WHEN p_new_status = 'paused' THEN now() ELSE paused_at END,
    completed_at = CASE WHEN p_new_status IN ('completed_by_team', 'awaiting_validation') THEN now() ELSE completed_at END,
    validated_at = CASE WHEN p_new_status = 'validated' THEN now() ELSE validated_at END,
    validated_by = CASE WHEN p_new_status = 'validated' THEN v_actor ELSE validated_by END,
    impediment_reason = COALESCE(NULLIF(trim(p_impediment_reason), ''), impediment_reason),
    materials_used = COALESCE(NULLIF(trim(p_materials_used), ''), materials_used),
    completion_notes = COALESCE(NULLIF(trim(p_notes), ''), completion_notes)
  WHERE id = p_work_order_id;

  -- Sincroniza ocorrência associada quando entra em execução, impedimento ou validação
  IF p_new_status = 'in_execution' THEN
    UPDATE public.occurrences SET status = 'in_execution' WHERE id = v_wo.occurrence_id;
  ELSIF p_new_status = 'impeded' THEN
    UPDATE public.occurrences SET status = 'suspended' WHERE id = v_wo.occurrence_id;
  ELSIF p_new_status = 'validated' THEN
    -- RN009/RN010: só marca como resolvida se não houver outras OS abertas na mesma ocorrência
    IF NOT EXISTS (
      SELECT 1 FROM public.work_orders
      WHERE occurrence_id = v_wo.occurrence_id
        AND id <> p_work_order_id
        AND status NOT IN ('validated', 'cancelled')
    ) THEN
      UPDATE public.occurrences SET status = 'resolved', resolved_at = now() WHERE id = v_wo.occurrence_id;
    END IF;
  END IF;

  INSERT INTO public.audit_logs (
    municipality_id, actor_id, action, entity_name, entity_id, old_values, new_values
  ) VALUES (
    v_wo.municipality_id, v_actor, 'update_work_order_operational', 'work_orders', p_work_order_id::text,
    jsonb_build_object('status', v_wo.status),
    jsonb_build_object('status', p_new_status, 'impediment_reason', p_impediment_reason)
  );
END;
$$;

-- 3. Reabertura / Contestação pelo cidadão preservando histórico (RN029)
CREATE OR REPLACE FUNCTION public.reopen_occurrence_by_citizen(
  p_occurrence_id uuid,
  p_reason text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_actor uuid;
  v_occ public.occurrences%ROWTYPE;
BEGIN
  v_actor := (SELECT auth.uid());
  SELECT * INTO v_occ FROM public.occurrences WHERE id = p_occurrence_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Ocorrência não encontrada.'; END IF;
  IF v_occ.citizen_id <> v_actor AND NOT public.is_admin_or_triage(v_occ.municipality_id) THEN
    RAISE EXCEPTION 'Somente o solicitante ou triagem pode solicitar reabertura.';
  END IF;

  UPDATE public.occurrences
  SET status = 'reopened', reopened_count = reopened_count + 1
  WHERE id = p_occurrence_id;

  INSERT INTO public.occurrence_status_history (
    occurrence_id, from_status, to_status, changed_by, reason, public_note
  ) VALUES (
    p_occurrence_id, v_occ.status, 'reopened', v_actor, p_reason,
    'Solicitação de verificação: cidadão informou que o problema persiste.'
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.create_work_order(uuid, uuid, uuid, uuid, text, text, public.occurrence_priority, timestamptz, jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_work_order_operational(uuid, public.work_order_status, text, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.reopen_occurrence_by_citizen(uuid, text) TO authenticated;
