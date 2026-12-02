# ZelaCidade — Ecossistema GovTech de Participação Cidadã e Gestão de Ocorrências Urbanas

**Mercado Piloto Inicial:** Itaperuna – RJ – Brasil  
**Arquitetura:** Multi-Município (Multi-Tenant) • Flutter 3.x + Riverpod + GoRouter + Supabase / PostGIS / RLS  
**Tema Principal:** Claro, limpo, legível ao ar livre e acessível (WCAG 2.2 AA), com suporte completo a Modo Escuro e escala de texto até `2.0x`.

---

## 1. Estrutura do Projeto

```text
ZelaCidade/
├── 01_APLICATIVO_CIDADAO/            # App Mobile do Cidadão (Android APK/AAB + Web)
├── 02_AMBIENTE_OPERACIONAL_EQUIPES/  # App das Equipes em Campo (Android APK/AAB + Web PWA)
├── 03_PAINEL_ADMINISTRATIVO/         # Central de Triagem, OS e Auditoria (Flutter Web)
├── packages/zela_core/               # Núcleo compartilhado (modelos, tema, mapas, repositórios dual-mode)
├── supabase/                         # Migrations SQL 0001..0006 (PostGIS, RLS, RPCs, Storage e seed Itaperuna-RJ)
├── 04_DOCUMENTACAO/                  # Documentação técnica, Design System, Supabase, LGPD e Monetização
├── APKS_COMPILADOS/                  # APKs Release (--split-per-abi) e AABs assinados
└── scripts/                          # Scripts de assets, verificações, builds release e keystore
```

---

## 2. Banco de Dados Supabase Pronto para Conexão

Todas as tabelas multi-tenant, índices espaciais PostGIS, políticas RLS, anonimização automática em ~110 metros (`public_occurrence_cards`), buckets de Storage privados/públicos, RPCs atômicas e seed completo de **Itaperuna – RJ** (12 bairros reais, 5 secretarias, 9 categorias e 39 subcategorias) estão prontos em [`supabase/migrations/`](./supabase/migrations/):

1. `0001_extensions_and_enums.sql`
2. `0002_core_tables.sql`
3. `0003_rls_policies_and_rpc.sql`
4. `0004_storage_buckets.sql`
5. `0005_seed_itaperuna.sql`
6. `0006_additional_rpcs.sql`

* **Sem credenciais configuradas:** os três apps iniciam imediatamente no **Motor Piloto Local Persistente (`PilotZelaRepository`)** para validação completa em Itaperuna–RJ.
* **Com credenciais Supabase (`--dart-define-from-file`):** alternam automaticamente para `SupabaseZelaRepository` sem alterações de tela. Veja o guia passo a passo em [`04_DOCUMENTACAO/CONEXAO-SUPABASE.md`](./04_DOCUMENTACAO/CONEXAO-SUPABASE.md).

---

## 3. Artefatos Compilados (`APKS_COMPILADOS/` e Web)

Binários gerados em modo release com R8/ProGuard (`isMinifyEnabled = true`, `isShrinkResources = true`) e assinados via `scripts/zelacidade-release.jks` (`android/key.properties`):

| Artefato | Arquivo / Caminho | Finalidade |
|:---------|:------------------|:-----------|
| App Cidadão (`arm64-v8a`) | [`APKS_COMPILADOS/zelacidade-cidadao-app-arm64-v8a-release.apk`](./APKS_COMPILADOS/zelacidade-cidadao-app-arm64-v8a-release.apk) | Celulares Android modernos (21.931.240 bytes) |
| App Cidadão (`armeabi-v7a`) | [`APKS_COMPILADOS/zelacidade-cidadao-app-armeabi-v7a-release.apk`](./APKS_COMPILADOS/zelacidade-cidadao-app-armeabi-v7a-release.apk) | Android 32-bit (19.651.252 bytes) |
| App Cidadão (`x86_64`) | [`APKS_COMPILADOS/zelacidade-cidadao-app-x86_64-release.apk`](./APKS_COMPILADOS/zelacidade-cidadao-app-x86_64-release.apk) | Dispositivos/emuladores x86_64 (23.349.476 bytes) |
| App Cidadão Play Store | [`APKS_COMPILADOS/zelacidade-cidadao-release.aab`](./APKS_COMPILADOS/zelacidade-cidadao-release.aab) | Android App Bundle (59.893.861 bytes) |
| App Equipes (`arm64-v8a`) | [`APKS_COMPILADOS/zelacidade-equipes-app-arm64-v8a-release.apk`](./APKS_COMPILADOS/zelacidade-equipes-app-arm64-v8a-release.apk) | Celulares das equipes (21.010.672 bytes) |
| App Equipes (`armeabi-v7a`) | [`APKS_COMPILADOS/zelacidade-equipes-app-armeabi-v7a-release.apk`](./APKS_COMPILADOS/zelacidade-equipes-app-armeabi-v7a-release.apk) | Android 32-bit (18.714.300 bytes) |
| App Equipes (`x86_64`) | [`APKS_COMPILADOS/zelacidade-equipes-app-x86_64-release.apk`](./APKS_COMPILADOS/zelacidade-equipes-app-x86_64-release.apk) | Emuladores x86_64 (22.559.980 bytes) |
| App Equipes Play Store | [`APKS_COMPILADOS/zelacidade-equipes-release.aab`](./APKS_COMPILADOS/zelacidade-equipes-release.aab) | Android App Bundle (57.621.948 bytes) |
| Equipes Web PWA | `02_AMBIENTE_OPERACIONAL_EQUIPES/build/web/` | Acesso via navegador / campo |
| Painel Administrativo Web | `03_PAINEL_ADMINISTRATIVO/build/web/` | Central de triagem, mapas, catálogos e auditoria |

---

## 4. Documentação & Verificações Automatizadas

* **Documentação completa:** [`04_DOCUMENTACAO/00-INDICE-GERAL.md`](./04_DOCUMENTACAO/00-INDICE-GERAL.md), [`DESIGN.md`](./04_DOCUMENTACAO/DESIGN.md), [`CONEXAO-SUPABASE.md`](./04_DOCUMENTACAO/CONEXAO-SUPABASE.md), [`05-MODELO-DE-MONETIZACAO-E-EXPANSAO.md`](./04_DOCUMENTACAO/05-MODELO-DE-MONETIZACAO-E-EXPANSAO.md) e [`a11y_reports/README.md`](./04_DOCUMENTACAO/a11y_reports/README.md).
* **Executar análise estática e todos os testes:**
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\scripts\run-all-checks.ps1
  ```
* **Recompilar todos os pacotes Android & Web:**
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\scripts\build-release-all.ps1
  ```
