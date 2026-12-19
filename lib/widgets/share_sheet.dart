import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

/// Opens the phone's own share menu right away, like Instagram or X do:
/// the sheet slides up from the bottom with the apps installed on the
/// phone (WhatsApp, Instagram, X, Telegram, Mail...) and a Copy action.
/// Used for posts and for community invites.
///
/// [message] is the text handed to the chosen app and ends with [link].
/// If the phone cannot share (no share menu), the link is copied instead
/// so the user still has something to paste.
Future<void> showShareSheet(
  BuildContext context, {
  required String title,
  required String link,
  required String message,
}) async {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  // iPads show the menu as a popover next to the widget that opened it.
  final RenderObject? object = context.findRenderObject();
  final Rect? origin = object is RenderBox && object.hasSize
      ? object.localToGlobal(Offset.zero) & object.size
      : null;
  try {
    await SharePlus.instance.share(
      ShareParams(text: message, subject: title, sharePositionOrigin: origin),
    );
  } on Exception {
    await Clipboard.setData(ClipboardData(text: link));
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Sharing is not available here, so the link was copied'),
      ),
    );
  }
}

/// Copies [link] and confirms it with a short SnackBar.
Future<void> copyLink(BuildContext context, String link) async {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  await Clipboard.setData(ClipboardData(text: link));
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    const SnackBar(
      content: Text('Link copied'),
      duration: Duration(seconds: 2),
    ),
  );
}
