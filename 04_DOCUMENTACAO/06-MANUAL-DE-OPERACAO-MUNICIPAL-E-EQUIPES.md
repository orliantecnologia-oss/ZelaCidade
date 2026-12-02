# Manual de Operação: Cidadão, Triagem e Equipes de Campo — ZelaCidade

---

## 1. Fluxo do Cidadão (`01_APLICATIVO_CIDADAO`)

1. **Acesso Inicial:** escolha a cidade (**Itaperuna – RJ**) na tela de boas-vindas e navegue livremente no modo visitante pelo mapa público anonimizado, comunicados e consulta por protocolo.
2. **Abertura de Ocorrência em 3 Passos:**
   * **Passo 1 (O que e onde):** escolha a categoria urbana e a subcategoria opcional, descreva o problema com título objetivo e selecione o bairro.
   * **Passo 2 (Localização e Duplicidade):** toque no mapa ou use o botão de GPS. O sistema consulta automaticamente solicitações abertas da mesma categoria em um raio de **85 metros** para evitar registros duplicados e permitir apoiar o protocolo existente.
   * **Passo 3 (Fotografias e Envio):** anexe fotos opcionais da câmera ou galeria, confira o resumo completo e toque em **Enviar solicitação** (idempotente por `clientRequestId`).
3. **Acompanhamento Transparente:** acompanhe os **5 marcos cidadãos** (*Recebida → Em análise → Encaminhada → Em campo → Finalizada*), complemente informações solicitadas pela triagem, avalie após a resolução ou solicite **reabertura** caso o problema persista.

---

## 2. Fluxo das Equipes Operacionais (`02_AMBIENTE_OPERACIONAL_EQUIPES`)

1. **Login Operacional:** entre com credenciais da equipe (ex.: `equipe.alfa@zelacidade.com.br` no modo piloto).
2. **Operação em Áreas de Sinal Fraco:** ative o modo offline de campo para registrar alterações de status, checklist e fotos de execução localmente e sincronize assim que a conexão retornar.
3. **Etapas da Ordem de Serviço:** avance de `Em deslocamento` → `Em execução`, marque itens do checklist, informe materiais usados, anexe fotos **antes** e **depois**, registre impedimento com justificativa se houver bloqueio e envie para **validação do gestor**.

---

## 3. Fluxo do Gestor e Triagem (`03_PAINEL_ADMINISTRATIVO`)

1. **Autenticação Institucional + MFA:** faça login com o perfil RBAC adequado e confirme o segundo fator (`202601` no piloto).
2. **Painel Executivo & SLA:** monitore volume por categoria, concentração por bairro e alertas de SLA vencido seguindo metodologia transparente (`RN030`).
3. **Triagem Técnica (`RN007`, `RN008`, `RN013`, `RN024`):**
   * Revise sugestões da IA antes de aplicar ou descartar (`RN024`).
   * Vincule eventuais duplicidades mantendo o histórico original (`RN013–RN014`).
   * Separe **notas internas da equipe** (ocultas ao cidadão) de **comunicações públicas**.
   * Emita e valide Ordens de Serviço e altere o regime institucional (`independent`, `community_partner`, `official_partner`) somente mediante formalização de convênio (`RN020–RN022`).
