import 'package:drift/wasm.dart';

/// Base de données du navigateur, partagée entre les onglets.
void main() => WasmDatabase.workerMainForOpen();
