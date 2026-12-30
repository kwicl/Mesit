# Mesit

Suivi des habitudes quotidiennes et des objectifs personnels (iPhone, Android, Windows).

```powershell
flutter pub get
dart run build_runner build   # après une modification de lib/data/database.dart
flutter analyze
flutter test
flutter run -d windows
```

Les images de `test/widgets/goldens` sont générées sous Windows. Après un changement visuel voulu : `flutter test --update-goldens test/widgets`.
