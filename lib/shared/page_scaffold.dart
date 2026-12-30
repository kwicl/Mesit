import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/router.dart';
import '../app/theme.dart';

/// Page secondaire : barre de titre et contenu centré sur grand écran.
class PageScaffold extends StatelessWidget {
  const PageScaffold({
    required this.title,
    required this.children,
    this.actions = const [],
    this.bottom,
    super.key,
  });

  final String title;
  final List<Widget> children;
  final List<Widget> actions;

  /// Zone fixe sous le contenu, pour l'action principale.
  final Widget? bottom;

  static const _maxWidth = 640.0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: BackButton(onPressed: GoRouter.of(context).leave),
      title: Text(title, style: Theme.of(context).textTheme.titleLarge),
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      actions: [...actions, const SizedBox(width: 8)],
    ),
    body: SafeArea(
      top: false,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: _centered(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ),
          if (bottom case final bottom?)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: _centered(bottom),
            ),
        ],
      ),
    ),
  );

  Widget _centered(Widget child) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _maxWidth),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}
