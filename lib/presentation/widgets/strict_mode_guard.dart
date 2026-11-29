import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:safeshield/core/constants/app_colors.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';

/// Prompts the user to authenticate via PIN or Biometrics if Strict Mode is locked.
/// Returns `true` if settings are unlocked (or Strict Mode is not active).
Future<bool> ensureStrictModeUnlocked(BuildContext context, WidgetRef ref) async {
  final state = ref.read(appControllerProvider);
  if (!state.isSettingsLocked) return true;

  final controller = ref.read(appControllerProvider.notifier);

  if (state.settings.biometricUnlockEnabled && state.canUseBiometrics) {
    final bioOk = await controller.unlockWithBiometrics();
    if (bioOk) return true;
  }

  if (!context.mounted) return false;

  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _StrictModePinDialog(),
  );

  return result ?? false;
}

class _StrictModePinDialog extends ConsumerStatefulWidget {
  const _StrictModePinDialog();

  @override
  ConsumerState<_StrictModePinDialog> createState() => _StrictModePinDialogState();
}

class _StrictModePinDialogState extends ConsumerState<_StrictModePinDialog> {
  final TextEditingController _pinController = TextEditingController();
  String? _errorText;
  bool _showRecovery = false;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hint = ref.read(appControllerProvider).trustedContactHint;
    final controller = ref.read(appControllerProvider.notifier);

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.lock_outline, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          const Expanded(child: Text('Strict Mode Protected')),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your SafeShield PIN to modify filtering or protection settings.',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _pinController,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 12,
              autofocus: true,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'PIN',
                errorText: _errorText,
                counterText: '',
              ),
            ),
            if (hint != null && hint.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Trusted contact / hint: $hint',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => setState(() => _showRecovery = !_showRecovery),
              child: const Text('Forgot PIN? Recovery options'),
            ),
            if (_showRecovery) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.amberCaution.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.amberCaution.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Transparent Recovery',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'If your trusted contact is unavailable or you forgot your PIN, you can reset Strict Mode here. '
                      'For transparency, this disables Strict Mode PIN lock on this device without wiping your blocklists.',
                      style: TextStyle(fontSize: 12.5),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.tonal(
                      onPressed: () async {
                        await controller.completePinRecovery();
                        if (context.mounted) Navigator.of(context).pop(true);
                      },
                      child: const Text('Reset PIN & Unlock'),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            final ok = await controller.verifyAndUnlockWithPin(_pinController.text);
            if (!context.mounted) return;
            if (ok) {
              Navigator.of(context).pop(true);
            } else {
              setState(() => _errorText = 'Incorrect PIN. Please try again.');
            }
          },
          child: const Text('Unlock'),
        ),
      ],
    );
  }
}
