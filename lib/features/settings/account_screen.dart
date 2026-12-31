import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/sync_controller.dart';
import '../../app/theme.dart';
import '../../services/cloud.dart';
import '../../shared/page_scaffold.dart';
import '../../shared/panel.dart';

String syncLabel(SyncStatus status) => switch (status) {
  SyncStatus.signedOut => 'Non connecté : habitudes sur cet appareil seulement',
  SyncStatus.syncing => 'Synchronisation…',
  SyncStatus.upToDate => 'À jour',
  SyncStatus.offline => 'En attente : nouvel essai automatique',
  SyncStatus.otherAccount =>
    'Cet appareil contient les habitudes d’un autre compte',
};

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final cloud = ref.watch(cloudProvider);
    final status = ref.watch(syncProvider);
    if (cloud == null) {
      return const PageScaffold(title: 'Compte', children: []);
    }
    if (status == SyncStatus.signedOut) {
      return PageScaffold(title: 'Compte', children: [_SignInForm(cloud)]);
    }
    return PageScaffold(
      title: 'Compte',
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(cloud.email ?? '', style: text.titleMedium),
              const SizedBox(height: 4),
              Semantics(
                liveRegion: true,
                child: Text(syncLabel(status), style: text.bodyMedium),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: status == SyncStatus.syncing
              ? null
              : ref.read(syncProvider.notifier).syncNow,
          child: const Text('Synchroniser maintenant'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: cloud.signOut,
          child: const Text('Se déconnecter'),
        ),
        const SizedBox(height: 12),
        Text(
          'Après déconnexion, tes habitudes restent sur cet appareil.',
          style: text.bodySmall,
        ),
      ],
    );
  }
}

class _SignInForm extends StatefulWidget {
  const _SignInForm(this.cloud);

  final Cloud cloud;

  @override
  State<_SignInForm> createState() => _SignInFormState();
}

class _SignInFormState extends State<_SignInForm> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    if (_busy) return;
    if (email.isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Entre ton adresse e-mail et ton mot de passe');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      await widget.cloud.signIn(email, _password.text);
    } on WrongCredentialsException {
      error = 'Adresse e-mail ou mot de passe incorrect';
    } on Exception catch (cause) {
      debugPrint('Connexion impossible : $cause');
      error = 'Connexion impossible. Vérifie le réseau et réessaie.';
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Connecte-toi pour retrouver tes habitudes sur tous tes appareils. '
            'Celles de cet appareil seront ajoutées à ton compte.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _email,
            decoration: const InputDecoration(labelText: 'Adresse e-mail'),
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.username],
            autocorrect: false,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _password,
            decoration: const InputDecoration(labelText: 'Mot de passe'),
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            onSubmitted: (_) => _submit(),
          ),
          if (_error case final error?)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: text.bodyMedium!.copyWith(color: AppColors.danger),
                ),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(_busy ? 'Connexion…' : 'Se connecter'),
          ),
        ],
      ),
    );
  }
}
