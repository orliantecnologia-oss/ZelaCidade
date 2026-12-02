# Manual de Compilação Release (APK, AAB e Web) — ZelaCidade

## 1. Pré-requisitos Locais Verificados
* **Flutter SDK 3.47.5+** / **Dart 3.13.4+**
* **Android SDK (API 36)** & **Java JDK 17** (`keytool`)
* **Keystore de Release:** gerado fora do código-fonte em `scripts/zelacidade-release.jks` e referenciado em `android/key.properties` de cada app mobile (nunca versionar senhas em repositórios públicos).

---

## 2. Comandos de Build de Produção

### Aplicativo do Cidadão (`01_APLICATIVO_CIDADAO`)
```powershell
cd C:\Users\SnyX\Desktop\ZelaCidade\01_APLICATIVO_CIDADAO
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi
flutter build appbundle --release
```
*(Para conectar ao Supabase em produção, adicione `--dart-define-from-file=..\supabase\config.prod.json`.)*

### Ambiente Operacional de Equipes (`02_AMBIENTE_OPERACIONAL_EQUIPES`)
```powershell
cd C:\Users\SnyX\Desktop\ZelaCidade\02_AMBIENTE_OPERACIONAL_EQUIPES
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi
flutter build appbundle --release
flutter build web --release
```

### Painel Administrativo Web (`03_PAINEL_ADMINISTRATIVO`)
```powershell
cd C:\Users\SnyX\Desktop\ZelaCidade\03_PAINEL_ADMINISTRATIVO
flutter pub get
flutter analyze
flutter test
flutter build web --release
```

---

## 3. Hardening Android Aplicado em Release
* **`isMinifyEnabled = true` e `isShrinkResources = true`** nos dois projetos Android móveis com regras estreitas em `android/app/proguard-rules.pro`.
* **Assinatura dedicada de upload** configurada em `signingConfigs.create("release")` via `android/key.properties`.
* **`android:allowBackup="false"`** no `AndroidManifest.xml` para evitar extração não autorizada de backups locais.
* **`--split-per-abi`** gera APKs enxutos por arquitetura (`arm64-v8a`, `armeabi-v7a`, `x86_64`) além do `.aab` único exigido pela Google Play Store.
