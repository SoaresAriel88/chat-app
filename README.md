# chat-app

Flutter mobile app of a multi-tenant, real-time omnichannel chat platform. It talks to [chat-api](https://github.com/SoaresAriel88/chat-api) over REST and Socket.IO.

Part of the [chat-omnichannel](https://github.com/SoaresAriel88/chat-omnichannel) project.

## Features

- **Account flow:** register, email verification, login, forgot password and reset password.
- **Real-time chat:** new messages, joining rooms, sending messages, typing indicator and online users.
- **Attachments:** pick files, record audio and send them to a conversation.
- **Push notifications:** Firebase Cloud Messaging with local notifications.

## Tech stack

Flutter (Dart `^3.12`), provider, dio, socket_io_client, firebase_core, firebase_messaging, flutter_local_notifications, audioplayers, record, file_picker and flutter_image_compress.

## Getting started

### Requirements

- Flutter SDK
- A running [chat-api](https://github.com/SoaresAriel88/chat-api)
- Your own Firebase project

### Firebase configuration

The Firebase configuration files are not committed. Create your own Firebase project and generate them with the FlutterFire CLI:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

The repository includes `*.example` files that show the expected structure with placeholder values. The app does not build without the real configuration.

### Run

Set the API and socket addresses in `lib/environment.dart`, then:

```bash
flutter pub get
flutter run
```

## Known limitations

- Message edit, delete and reactions are available in the web client but not in the mobile app yet.
- API and socket addresses are set in `lib/environment.dart` instead of environment variables.
- There are no automated tests yet.

## Repository history

This repository is a clean snapshot of the project. The original development history was not published.

## Author

Ariel Soares Lobo · [LinkedIn](https://linkedin.com/in/ariel-soares772) · [GitHub](https://github.com/SoaresAriel88)
