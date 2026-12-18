import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

/// Opens a bottom sheet with two ways to pass a link on: copy it, or hand
/// [message] to another app (WhatsApp, Mail...) through the phone's share
/// menu. Used for posts and for community invites.
Future<void> showShareSheet(
  BuildContext context, {
  required String title,
  required String link,
  required String message,
}) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (BuildContext sheetContext) {
      return _ShareSheet(title: title, link: link, message: message);
    },
  );
}

class _ShareSheet extends StatelessWidget {
  const _ShareSheet({
    required this.title,
    required this.link,
    required this.message,
  });

  final String title;
  final String link;
  final String message;

  Future<void> _copy(BuildContext context) async {
    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: link));
    navigator.pop();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Link copied'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _shareVia(BuildContext context) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    try {
      await SharePlus.instance.share(
        ShareParams(text: message, subject: title),
      );
    } on Exception {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Sharing is not available on this device'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(title, style: context.text.heading),
            const SizedBox(height: AppSpacing.md),
            _LinkBox(link: link),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: <Widget>[
                Expanded(
                  child: _ShareOption(
                    icon: Icons.link_rounded,
                    label: 'Copy link',
                    onTap: () => _copy(context),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _ShareOption(
                    icon: Icons.ios_share_rounded,
                    label: 'Share via…',
                    onTap: () => _shareVia(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The link itself, in a soft grey box, so people see what they send.
class _LinkBox extends StatelessWidget {
  const _LinkBox({required this.link});

  final String link;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: p.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.public_rounded, size: 18, color: p.textSecondary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              link,
              style: context.text.label.copyWith(color: p.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// A big tappable tile: an icon in an accent circle with a label below.
class _ShareOption extends StatelessWidget {
  const _ShareOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Ink(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          decoration: BoxDecoration(
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 22, color: p.accent),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(label, style: context.text.label),
            ],
          ),
        ),
      ),
    );
  }
}
