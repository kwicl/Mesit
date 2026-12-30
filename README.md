# Mesit

Suivi des habitudes quotidiennes et des objectifs personnels (iPhone, Android, Windows, navigateur).

```powershell
flutter pub get
dart run build_runner build   # après une modification de lib/data/database.dart
flutter analyze
flutter test
flutter run -d windows
```

## Version web

`tool/build_web.sh` (sous Windows, dans Git Bash) construit le site dans `build/web`. Vercel lance ce script grâce à `vercel.json`.

- Les habitudes et les photos restent dans le navigateur utilisé. Effacer les données du site les supprime.
- Les rappels ne sont pas disponibles.
- `web/sqlite3.wasm` vient de la version de [sqlite3.dart](https://github.com/simolus3/sqlite3.dart/releases) indiquée dans `pubspec.lock`. Il faut les mettre à jour ensemble.

## Tests visuels

Les images de `test/widgets/goldens` sont générées sous Windows. Après un changement visuel voulu : `flutter test --update-goldens test/widgets`.
