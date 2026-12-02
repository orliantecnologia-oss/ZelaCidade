# Guia de Segurança, Privacidade e LGPD — ZelaCidade

## 1. Minimização e Privacidade de Dados (Privacy by Design)
* Cadastro do cidadão exige apenas **nome completo**, **telefone celular** (formatado com máscara BR), **e-mail** e **senha** — sem exigir CPF por padrão.
* Na exibição pública do mapa (`PublicMapScreen` e tabela SQL `public_occurrence_cards`), nome completo, telefone, endereço textual exato e notas internas **nunca são expostos**.
* Coordenadas geográficas públicas sofrem arredondamento determinístico (~110 metros) na gravação e no trigger SQL (`RN010`).

## 2. Controle de Acesso Baseado em Papéis (RBAC Multi-Tenant)
Os 7 perfis definidos em `app_role_code` e `UserRole`:
1. `visitor` — consulta mapa público, comunicados e protocolo público.
2. `citizen` — cria ocorrências, complementa seus protocolos, apoia ocorrências públicas, avalia e solicita reabertura.
3. `triage_agent` — analisa fila, revisa IA, classifica e solicita complemento ao cidadão.
4. `sector_manager` — gerencia secretaria específica, emite e valida Ordens de Serviço.
5. `field_team` — visualiza apenas OS atribuídas e envia evidências em campo.
6. `institutional_admin` — administra catálogos, comunicados, moderação e auditoria do município.
7. `platform_admin` — gestão multi-tenant de novos municípios.

## 3. Auditoria Imutável e Direitos do Titular (LGPD)
* A tabela `public.audit_logs` possui trigger que bloqueia `UPDATE` e `DELETE` em nível de banco de dados.
* No Aplicativo do Cidadão (`ProfileScreen`), o usuário possui acesso direto para **atualizar seus dados** e registrar **solicitação de exportação ou anonimização/eliminação** (`data_requests`), além de consultar Termos de Uso e Política de Privacidade sem depender de conexão remota.
* Denúncias de conteúdo abusivo (`AbuseReport`) permitem ocultar rapidamente registros do mapa público preservando o log histórico de moderação.
