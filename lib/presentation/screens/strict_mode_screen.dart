import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:safeshield/core/constants/app_colors.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';
import 'package:safeshield/presentation/widgets/section_card.dart';
import 'package:safeshield/presentation/widgets/strict_mode_guard.dart';

class StrictModeScreen extends ConsumerWidget {
  const StrictModeScreen({super.key});

  Future<void> _setupPinDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (_) => const _SetupPinDialog(),
    );
  }

  Future<void> _disablePinDialog(BuildContext context, WidgetRef ref) async {
    final unlocked = await ensureStrictModeUnlocked(context, ref);
    if (!unlocked || !context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => const _DisablePinDialog(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final settings = state.settings;

    return Scaffold(
      appBar: AppBar(title: const Text('Strict Protection Mode')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      settings.strictModeEnabled
                          ? Icons.lock_rounded
                          : Icons.lock_open_rounded,
                      color: settings.strictModeEnabled
                          ? AppColors.emeraldGreen
                          : AppColors.slateGrey,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        settings.strictModeEnabled
                            ? 'Strict Mode PIN Active'
                            : 'Strict Mode Disabled',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'PIN verification hashes your PIN with PBKDF2-HMAC-SHA256 and seals metadata using Android Keystore.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: settings.strictModeEnabled
                      ? OutlinedButton(
                          onPressed: () => _disablePinDialog(context, ref),
                          child: const Text('Disable Strict Mode PIN'),
                        )
                      : FilledButton(
                          onPressed: () => _setupPinDialog(context),
                          child: const Text('Set Up PIN Lock'),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              title: const Text('Biometric Unlock'),
              subtitle: Text(
                state.canUseBiometrics
                    ? 'Allow fingerprint or face unlock for protected settings.'
                    : 'Biometric authentication is not enrolled on this device.',
              ),
              value: settings.biometricUnlockEnabled,
              onChanged: (settings.strictModeEnabled && state.canUseBiometrics)
                  ? (v) async {
                      if (!await ensureStrictModeUnlocked(context, ref)) return;
                      await ref
                          .read(appControllerProvider.notifier)
                          .updateSettings(
                            settings.copyWith(biometricUnlockEnabled: v),
                          );
                    }
                  : null,
            ),
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'Android Always-On VPN Guidance'),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Recommended System Configuration',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 8),
                Text(
                  '1. Tap "Open Android VPN Settings" below.\n'
                  '2. Select SafeShield → gear icon.\n'
                  '3. Enable "Always-on VPN" so Android restarts SafeShield automatically after reboot.\n'
                  '4. Optionally enable "Block connections without VPN" to prevent traffic during VPN transitions.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: () => ref.read(vpnBridgeProvider).openVpnSettings(),
                    icon: const Icon(Icons.settings_ethernet),
                    label: const Text('Open Android VPN Settings'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Honest Android Capability Disclosure',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 6),
                Text(
                  'Standard Android applications cannot prevent a device owner from uninstalling the app, altering system settings, or performing a factory reset. SafeShield avoids deceptive overlays or unauthorized accessibility abuse.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SetupPinDialog extends ConsumerStatefulWidget {
  const _SetupPinDialog();

  @override
  ConsumerState<_SetupPinDialog> createState() => _SetupPinDialogState();
}

class _SetupPinDialogState extends ConsumerState<_SetupPinDialog> {
  final TextEditingController _pinCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();
  final TextEditingController _hintCtrl = TextEditingController();
  bool _consentChecked = false;
  String? _error;

  @override
  void dispose() {
    _pinCtrl.dispose();
    _confirmCtrl.dispose();
    _hintCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Configure Strict Mode PIN'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Requires PIN or biometrics before disabling categories, changing DNS, or turning off Strict Mode.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pinCtrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 12,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'New PIN (4–12 digits)',
                counterText: '',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _confirmCtrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 12,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Confirm PIN',
                errorText: _error,
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _hintCtrl,
              decoration: const InputDecoration(
                labelText: 'Trusted person / accountability hint (optional)',
                hintText: 'e.g. Managed with Alex',
              ),
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _consentChecked,
              onChanged: (v) => setState(() => _consentChecked = v ?? false),
              title: const Text(
                'I understand this PIN lock applies to app settings and can be recovered transparently on-device.',
                style: TextStyle(fontSize: 12.5),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            final pin = _pinCtrl.text.trim();
            if (pin.length < 4) {
              setState(() => _error = 'PIN must be at least 4 digits.');
              return;
            }
            if (pin != _confirmCtrl.text.trim()) {
              setState(() => _error = 'PINs do not match.');
              return;
            }
            if (!_consentChecked) {
              setState(() => _error = 'Please acknowledge the consent checkbox.');
              return;
            }
            final ok = await ref.read(appControllerProvider.notifier).setStrictPin(
                  pin,
                  trustedContactHint: _hintCtrl.text.trim(),
                );
            if (ok && context.mounted) Navigator.of(context).pop();
          },
          child: const Text('Enable Strict Mode'),
        ),
      ],
    );
  }
}

class _DisablePinDialog extends ConsumerStatefulWidget {
  const _DisablePinDialog();

  @override
  ConsumerState<_DisablePinDialog> createState() => _DisablePinDialogState();
}

class _DisablePinDialogState extends ConsumerState<_DisablePinDialog> {
  final TextEditingController _pinCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Disable Strict Mode'),
      content: TextField(
        controller: _pinCtrl,
        obscureText: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          labelText: 'Confirm current PIN',
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            final ok = await ref
                .read(appControllerProvider.notifier)
                .disableStrictModeWithPin(_pinCtrl.text.trim());
            if (!context.mounted) return;
            if (ok) {
              Navigator.of(context).pop();
            } else {
              setState(() => _error = 'Incorrect PIN.');
            }
          },
          child: const Text('Disable'),
        ),
      ],
    );
  }
}
