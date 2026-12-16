# chat_real_time_flutter_app

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Firebase

Os arquivos reais do Firebase não são versionados, e o app **não compila sem eles** (`lib/main.dart` importa `lib/firebase_options.dart`, e o build Android exige `android/app/google-services.json`).

Para gerá-los com o seu próprio projeto Firebase:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

O comando cria `lib/firebase_options.dart`, `android/app/google-services.json` e `firebase.json`. Também é possível baixar o `google-services.json` (e o `GoogleService-Info.plist`, para iOS, em `ios/Runner/`) no console do Firebase. Os arquivos `*.example` mostram o formato esperado, com valores falsos.

## Configuração e segurança

- Este app não usa arquivo `.env`. Se passar a usar, versione apenas um `.env.example`.
- Nunca versione os arquivos reais do Firebase, chaves de assinatura (`key.properties`, `*.jks`), sessões do WhatsApp ou uploads.
