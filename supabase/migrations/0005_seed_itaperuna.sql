-- ============================================================================
-- ZelaCidade — Migration 0005: Seed Inicial Piloto Itaperuna - RJ
-- Multi-tenant pronto para expansão futura. Dados institucionais transparentes.
-- ============================================================================

-- 1. Papéis RBAC base
INSERT INTO public.roles (code, name, description) VALUES
  ('citizen', 'Cidadão', 'Morador que registra e acompanha ocorrências urbanas.'),
  ('visitor', 'Visitante', 'Acesso público somente leitura ao mapa e comunicados.'),
  ('triage_agent', 'Atendente / Triagem', 'Analisa, categoriza, verifica duplicidades e encaminha demandas.'),
  ('sector_manager', 'Gestor de Setor', 'Prioriza demandas do setor, cria e valida ordens de serviço.'),
  ('field_team', 'Equipe Operacional', 'Executa ordens de serviço em campo e envia evidências.'),
  ('institutional_admin', 'Administrador Institucional', 'Configura categorias, bairros, setores, usuários e SLA.'),
  ('platform_admin', 'Administrador da Plataforma', 'Operação técnica multi-município e auditoria.')
ON CONFLICT (code) DO NOTHING;

-- 2. Município piloto: Itaperuna - RJ
WITH muni AS (
  INSERT INTO public.municipalities (
    slug, name, state_code, institutional_mode, institutional_disclaimer,
    public_map_enabled, community_support_enabled, center_lat, center_lng, radius_km
  ) VALUES (
    'itaperuna-rj',
    'Itaperuna',
    'RJ',
    'independent',
    'Plataforma independente de participação cidadã em Itaperuna-RJ. Sem convênio formal ativo, os registros não constituem protocolo oficial da Prefeitura Municipal e não possuem promessa automática de execução.',
    true,
    true,
    -21.2047,
    -41.8886,
    30.00
  )
  ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name
  RETURNING id
),
-- 3. Bairros reais de Itaperuna - RJ
bairros AS (
  INSERT INTO public.neighborhoods (municipality_id, name, zone, centroid, is_pilot)
  SELECT
    muni.id,
    b.name,
    b.zone,
    extensions.ST_SetSRID(extensions.ST_MakePoint(b.lng, b.lat), 4326)::extensions.geography,
    true
  FROM muni
  CROSS JOIN (VALUES
    ('Centro', 'Central', -21.2047, -41.8886),
    ('Cidade Nova', 'Leste', -21.2089, -41.8745),
    ('Vinhosa', 'Sul', -21.2138, -41.8898),
    ('Aeroporto', 'Oeste', -21.2131, -41.9032),
    ('Surubi', 'Norte', -21.1924, -41.8842),
    ('Niterói', 'Norte', -21.1965, -41.8944),
    ('Guaritá', 'Leste', -21.2025, -41.8680),
    ('Fiteiro', 'Norte', -21.1879, -41.8918),
    ('São Mateus', 'Oeste', -21.2072, -41.9011),
    ('Carulas', 'Sul', -21.2192, -41.8841),
    ('Lions', 'Central', -21.2008, -41.8816),
    ('Frigorífico', 'Leste', -21.2136, -41.8698)
  ) AS b(name, zone, lat, lng)
  ON CONFLICT (municipality_id, name) DO NOTHING
  RETURNING id
),
-- 4. Setores / Secretarias configuráveis
depts AS (
  INSERT INTO public.departments (municipality_id, name, acronym, description, triage_sla_hours, update_sla_hours)
  SELECT muni.id, d.name, d.acronym, d.description, d.triage_sla, d.update_sla
  FROM muni
  CROSS JOIN (VALUES
    ('Infraestrutura e Vias Urbanas', 'SEINFRA', 'Pavimentação, calçadas, tapa-buracos e drenagem pluvial.', 24, 72),
    ('Iluminação Pública e Energia', 'COSIP', 'Manutenção de postes, lâmpadas apagadas e rede pública.', 12, 48),
    ('Limpeza Urbana e Meio Ambiente', 'SELURB', 'Coleta de resíduos, entulho, poda de árvores e praças.', 24, 48),
    ('Mobilidade, Trânsito e Sinalização', 'SEMOB', 'Placas, semáforos, faixas, acessibilidade e abrigos.', 24, 72),
    ('Zeladoria e Patrimônio Público', 'SEZEL', 'Mobiliário urbano, parques, bancos e equipamentos públicos.', 36, 96)
  ) AS d(name, acronym, description, triage_sla, update_sla)
  ON CONFLICT (municipality_id, acronym) DO UPDATE SET name = EXCLUDED.name
  RETURNING id, acronym, municipality_id
)
-- 5. 9 Categorias oficiais (Seção 5)
INSERT INTO public.categories (
  municipality_id, slug, name, description, icon_key, color_hex,
  default_department_id, default_priority, triage_sla_hours, citizen_guidance, display_order
)
SELECT
  d.municipality_id,
  c.slug, c.name, c.description, c.icon_key, c.color_hex,
  d.id, c.priority::public.occurrence_priority, c.sla_h, c.guidance, c.ord
FROM (VALUES
  ('vias-pavimentacao', 'Vias e pavimentação', 'Buracos, asfalto danificado, calçadas e tampas de bueiro.', 'construction', '#2563EB', 'SEINFRA', 'high', 24, 'Evite fotografar placas de veículos ou rostos; mostre a via ao redor para referência.', 1),
  ('iluminacao-publica', 'Iluminação pública', 'Poste apagado, lâmpada piscando ou ponto escuro.', 'lightbulb', '#D97706', 'COSIP', 'high', 12, 'Se houver fio partido energizado na via, mantenha distância e acione também a concessionária ou 193.', 2),
  ('limpeza-urbana', 'Limpeza urbana', 'Lixo acumulado, entulho irregular e lixeiras danificadas.', 'trash_2', '#059669', 'SELURB', 'medium', 24, 'Informe se o acúmulo obstrui calçada, córrego ou passagem escolar.', 3),
  ('drenagem-pluvial', 'Drenagem e águas pluviais', 'Bueiro entupido, boca de lobo quebrada ou alagamento.', 'droplets', '#0284C7', 'SEINFRA', 'high', 12, 'Em alagamento ativo com risco imediato a moradores, ligue para a Defesa Civil (199) ou Bombeiros (193).', 4),
  ('arvores-vegetacao', 'Árvores e vegetação', 'Árvore caída, galhos com risco ou poda necessária.', 'trees', '#16A34A', 'SELURB', 'high', 12, 'Indique se há contato próximo com rede elétrica ou bloqueio total da pista.', 5),
  ('sinalizacao-mobilidade', 'Sinalização e mobilidade', 'Placa caída, semáforo com falha, faixa apagada e acessibilidade.', 'traffic_cone', '#EA580C', 'SEMOB', 'high', 12, 'Em cruzamentos movimentados sem semáforo, informe o sentido da via.', 6),
  ('pracas-espacos', 'Praças e espaços públicos', 'Bancos, parquinhos, academias ao ar livre e conservação.', 'landmark', '#0D9488', 'SEZEL', 'low', 48, 'Descreva o equipamento afetado para facilitar o envio da equipe correta.', 7),
  ('patrimonio-mobiliario', 'Patrimônio e mobiliário urbano', 'Abrigo de ônibus, corrimão, grades e danos em estruturas.', 'shield_alert', '#4F46E5', 'SEZEL', 'medium', 36, 'Registre apenas danos físicos no equipamento público, sem exposição pessoal.', 8),
  ('outros-servicos', 'Outros serviços urbanos', 'Outras demandas de zeladoria urbana do piloto Itaperuna.', 'layers', '#475569', 'SEZEL', 'low', 48, 'Use esta opção quando o problema urbano não se encaixar nas categorias anteriores.', 9)
) AS c(slug, name, description, icon_key, color_hex, dept_acronym, priority, sla_h, guidance, ord)
JOIN depts d ON d.acronym = c.dept_acronym
ON CONFLICT (municipality_id, slug) DO NOTHING;

-- 6. Subcategorias da Seção 5
INSERT INTO public.subcategories (category_id, name, suggested_priority, display_order)
SELECT cat.id, sub.name, sub.prio::public.occurrence_priority, sub.ord
FROM public.categories cat
JOIN (VALUES
  ('vias-pavimentacao', 'Buraco na rua', 'high', 1),
  ('vias-pavimentacao', 'Asfalto danificado', 'medium', 2),
  ('vias-pavimentacao', 'Paralelepípedo solto', 'medium', 3),
  ('vias-pavimentacao', 'Calçada danificada', 'medium', 4),
  ('vias-pavimentacao', 'Obstáculo na via', 'high', 5),
  ('vias-pavimentacao', 'Tampa de bueiro danificada ou ausente', 'critical', 6),
  ('iluminacao-publica', 'Poste apagado', 'high', 1),
  ('iluminacao-publica', 'Lâmpada piscando', 'medium', 2),
  ('iluminacao-publica', 'Poste danificado', 'critical', 3),
  ('iluminacao-publica', 'Fio ou equipamento exposto', 'critical', 4),
  ('iluminacao-publica', 'Iluminação insuficiente em espaço público', 'medium', 5),
  ('limpeza-urbana', 'Lixo não recolhido', 'medium', 1),
  ('limpeza-urbana', 'Entulho em local irregular', 'medium', 2),
  ('limpeza-urbana', 'Descarte irregular', 'medium', 3),
  ('limpeza-urbana', 'Acúmulo de resíduos', 'medium', 4),
  ('limpeza-urbana', 'Lixeira pública danificada', 'low', 5),
  ('drenagem-pluvial', 'Bueiro entupido', 'high', 1),
  ('drenagem-pluvial', 'Boca de lobo danificada', 'high', 2),
  ('drenagem-pluvial', 'Alagamento', 'critical', 3),
  ('drenagem-pluvial', 'Canaleta obstruída', 'medium', 4),
  ('drenagem-pluvial', 'Erosão relacionada ao escoamento', 'high', 5),
  ('arvores-vegetacao', 'Árvore caída', 'critical', 1),
  ('arvores-vegetacao', 'Galho com risco aparente', 'high', 2),
  ('arvores-vegetacao', 'Vegetação obstruindo passeio ou sinalização', 'medium', 3),
  ('arvores-vegetacao', 'Necessidade de poda em área pública', 'low', 4),
  ('sinalizacao-mobilidade', 'Placa danificada', 'medium', 1),
  ('sinalizacao-mobilidade', 'Sinalização horizontal apagada', 'medium', 2),
  ('sinalizacao-mobilidade', 'Semáforo com defeito', 'critical', 3),
  ('sinalizacao-mobilidade', 'Ponto de ônibus danificado', 'medium', 4),
  ('sinalizacao-mobilidade', 'Problema de acessibilidade', 'high', 5),
  ('pracas-espacos', 'Banco danificado', 'low', 1),
  ('pracas-espacos', 'Brinquedo de parquinho quebrado', 'high', 2),
  ('pracas-espacos', 'Equipamento de academia ao ar livre danificado', 'medium', 3),
  ('pracas-espacos', 'Banheiro público com problema', 'medium', 4),
  ('pracas-espacos', 'Conservação de praça', 'low', 5),
  ('patrimonio-mobiliario', 'Abrigo de ônibus danificado', 'medium', 1),
  ('patrimonio-mobiliario', 'Grade ou corrimão danificado', 'high', 2),
  ('patrimonio-mobiliario', 'Vandalismo em equipamento público', 'medium', 3),
  ('patrimonio-mobiliario', 'Estrutura pública danificada', 'medium', 4),
  ('outros-servicos', 'Demanda urbana configurável (Piloto)', 'low', 1)
) AS sub(cat_slug, name, prio, ord)
  ON sub.cat_slug = cat.slug
ON CONFLICT (category_id, name) DO NOTHING;

-- 7. Comunicado inicial de transparência do Piloto Itaperuna
INSERT INTO public.announcements (municipality_id, title, body, origin_label, category, is_pinned)
SELECT
  id,
  'Piloto ZelaCidade ativo em Itaperuna – RJ',
  'Você já pode registrar problemas urbanos em todos os bairros de Itaperuna. Esta é uma plataforma cidadã independente: cada relato gera protocolo único, histórico transparente e encaminhamento organizado sem prometer execução pública oficial.',
  'Plataforma ZelaCidade • Operação Independente',
  'orientacao',
  true
FROM public.municipalities
WHERE slug = 'itaperuna-rj'
ON CONFLICT DO NOTHING;
