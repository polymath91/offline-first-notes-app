![EasyNotes project banner](assets/banner.svg)

# EasyNotes

Notes should stay available offline and be easy to reach from the Android home screen. EasyNotes is an independently implemented learning project informed by studying existing application behavior and reverse-engineering techniques.

## Implemented functionality

- Flutter screens and data access objects organize notes, categories, tags and reminders in SQLite.
- Kotlin providers implement notes, categories, shortcuts and calendar home widgets.
- The lock repository handles verification and lockout state. Companion modules integrate local authentication and screen protection.
- The snapshot includes localization, sharing and input handling, plus selected sync related code.

## Technology stack

Flutter, Dart, Riverpod, go_router, sqflite, Kotlin, home_widget, local_auth and flutter_secure_storage.

## Architecture

```mermaid
flowchart LR
    U[Flutter screens] --> S[Riverpod providers] --> D[SQLite data access objects]
    D --> L[(Local database)]
    S --> K[Lock repository and local authentication]
    S --> H[Home widget coordination] --> W[Kotlin widget providers]
```

## Data and execution flow

UI changes flow through providers and data access objects into SQLite. Native widget providers surface selected content. Lock state is evaluated separately from ordinary note editing.

## Engineering decisions

SQLite is the primary local store. Flutter owns the main interface while native widget providers integrate with Android home surfaces. Lock verification is separate from notes data access.

## Repository structure

| Path | Responsibility |
| --- | --- |
| [`lib/app/`](lib/app/) | App shell, routing and state |
| [`lib/core/database/`](lib/core/database/) | SQLite schema and data access |
| [`lib/core/security/`](lib/core/security/) | Locks and authentication |
| [`lib/features/`](lib/features/) | Feature screens and models |
| [`android/app/src/main/kotlin/`](android/app/src/main/kotlin/) | Native widgets |
| [`test/`](test/) | Selected tests |

## Setup and limitations

Selected modules and assets are omitted. Packaged builds and full sync behavior were unverified. Third party names and rights belong to their respective owners. No ownership of third party assets or implementations is claimed.

## Security and privacy

Local lock behavior does not establish whole database encryption. Keep real notes, signing files and sync credentials outside the published snapshot.

## Developer

Nihar Thatikonda · Applied AI and Software Developer

[GitHub profile](https://github.com/polymath91) · [Developer portfolio](https://nihar-thatikonda.pages.dev)
