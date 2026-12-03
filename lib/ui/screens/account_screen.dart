import 'package:flutter/material.dart';
import 'package:kees_ds/kees_ds.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/controllers/account_controller.dart';
import '../../app/scope.dart';
import '../theme.dart';
import '../widgets/common.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late final _controller = AccountController(AppScope.of(context));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    final isConnected = await _controller.connect();
    if (isConnected && mounted) showToast(context, 'Connected. Syncing your lists');
  }

  Future<void> _disconnect() async {
    final isConfirmed = await HDialog.confirm(
      context,
      title: 'Sign out?',
      description: 'Your lists leave this phone. They stay on the server.',
      confirmLabel: 'Sign out',
      destructive: true,
    );
    if (isConfirmed) await _controller.disconnect();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final state = _controller.state;
      return Scaffold(
        appBar: AppBar(title: const Text('Account and sync')),
        body: ListView(
          padding: const EdgeInsets.all(HeroSpacing.s4),
          children: state.isConnected
              ? [
                  HListGroup(
                    children: [
                      HListRow(
                        title: state.connectedUsername!,
                        subtitle: state.connectedServerUrl,
                        icon: PhosphorIconsRegular.userCircle,
                      ),
                      HListRow(
                        title: state.syncStatusText,
                        icon: PhosphorIconsRegular.arrowsClockwise,
                        trailing: HButton(
                          variant: HButtonVariant.outline,
                          size: HButtonSize.sm,
                          onPressed: _controller.syncNow,
                          child: const Text('Sync now'),
                        ),
                      ),
                    ],
                  ),
                  Gap.s6,
                  HButton(
                    variant: HButtonVariant.danger,
                    expand: true,
                    onPressed: opensRouteOrDialog(_disconnect),
                    child: const Text('Sign out'),
                  ),
                ]
              : [
                  Text(
                    'Sync your lists with any CalDAV server, such as Nextcloud, Fastmail or Radicale. Use an app '
                    'password if your server offers them.',
                    style: HeroType.textSm.c(HeroTheme.of(context).textMuted),
                  ),
                  Gap.s4,
                  HTextField(
                    label: 'Server',
                    placeholder: 'nextcloud.example.com',
                    helper: 'Nextcloud users: https://your.server/remote.php/dav',
                    value: state.serverUrl,
                    keyboardType: TextInputType.url,
                    onChanged: _controller.setServerUrl,
                  ),
                  Gap.s4,
                  HTextField(label: 'Username', value: state.username, onChanged: _controller.setUsername),
                  Gap.s4,
                  HTextField(
                    label: 'Password',
                    value: state.password,
                    obscureText: true,
                    error: state.errorMessage,
                    onChanged: _controller.setPassword,
                    onSubmitted: (_) => _connect(),
                  ),
                  Gap.s6,
                  HButton(expand: true, onPressed: _connect, child: const Text('Connect')),
                ],
        ),
      );
    },
  );
}
