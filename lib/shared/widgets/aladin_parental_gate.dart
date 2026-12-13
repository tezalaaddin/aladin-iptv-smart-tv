import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/services/aladin_parental_service.dart';
import '../../core/state/aladin_app_state.dart';
import '../theme/aladin_app_theme.dart';

/// Requests the parental PIN when [protectedContent] is true.
Future<bool> requestParentalUnlock(
  BuildContext context, {
  required bool protectedContent,
  String? title,
}) async {
  final parental = ParentalService.instance;
  final strings = context.read<AppState>().s;
  if (!protectedContent || parental.isSessionUnlocked) return true;
  final controller = TextEditingController();
  final inputNode = FocusNode(debugLabel: 'parental_pin_input');
  final confirmNode = FocusNode(debugLabel: 'parental_confirm');
  String? error;
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) {
        Future<void> verify() async {
          final cooldown = parental.remainingCooldown;
          if (cooldown != null) {
            setDialogState(() => error =
                '${cooldown.inSeconds + 1} saniye sonra tekrar deneyin.');
            return;
          }
          if (await parental.verifyPin(controller.text)) {
            if (dialogContext.mounted) Navigator.pop(dialogContext, true);
          } else {
            controller.clear();
            setDialogState(() => error = 'PIN yanlış.');
          }
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (dialogContext.mounted && !inputNode.hasFocus) {
            inputNode.requestFocus();
            SystemChannels.textInput.invokeMethod<void>('TextInput.show');
          }
        });
        return AlertDialog(
          backgroundColor: AppTheme.card,
          title: Text(title ?? 'Kilitli içerik'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(strings.v49('enterPin')),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  focusNode: inputNode,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  onSubmitted: (_) => verify(),
                  decoration: InputDecoration(
                    labelText: 'PIN',
                    errorText: error,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(strings.cancel),
            ),
            FilledButton(
              focusNode: confirmNode,
              autofocus: false,
              onPressed: verify,
              style: FilledButton.styleFrom(backgroundColor: AppTheme.accent),
              child: Text(strings.v49('unlock')),
            ),
          ],
        );
      },
    ),
  );
  controller.dispose();
  inputNode.dispose();
  confirmNode.dispose();
  return result ?? false;
}
