import 'package:flutter/material.dart';

import '../models/community.dart';
import '../services/community_service.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/app_buttons.dart';
import '../widgets/dialogs/confirmation_dialog.dart';
import '../widgets/labeled_text_field.dart';
import '../widgets/responsive_center.dart';
import '../utils/turkish_text.dart';
import 'community_screen.dart';

/// Form where any student starts a new community: name, description and
/// whether it is private. The creator becomes its first member and admin.
/// Opened from the Communities tab. After it is created its page opens.
class CommunityFormScreen extends StatefulWidget {
  const CommunityFormScreen({super.key});

  @override
  State<CommunityFormScreen> createState() => _CommunityFormScreenState();
}

class _CommunityFormScreenState extends State<CommunityFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  bool _isPrivate = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // The preview of the name ("su/...") follows the typing.
    _nameController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }
    final AppState state = AppStateScope.read(context);
    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    final Community community;
    try {
      community = await state.createCommunity(
        name: _nameController.text,
        description: _descriptionController.text,
        isPrivate: _isPrivate,
      );
    } on CommunityException catch (error) {
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
      return;
    }
    if (!mounted) return;
    await showConfirmationDialog(
      context,
      title: 'Community created',
      message:
          '${community.displayName} is ready and you are its admin. '
          'Invite your friends and write the first post.',
    );
    // Swap the form for the new community's page.
    await navigator.pushReplacement(
      MaterialPageRoute<void>(
        builder: (BuildContext context) =>
            CommunityScreen(communityId: community.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final String preview = _nameController.text.trim();

    return Scaffold(
      appBar: AppBar(title: const Text('New Community')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screen,
          child: ResponsiveCenter(
            child: Form(
              key: _formKey,
              autovalidateMode: _autovalidateMode,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _NamePreview(name: preview, isPrivate: _isPrivate),
                  const SizedBox(height: AppSpacing.lg),
                  LabeledTextField(
                    label: 'Name',
                    controller: _nameController,
                    hintText: 'e.g. Photography',
                    textInputAction: TextInputAction.next,
                    validator: (String? value) => Validators.communityName(
                      value,
                      isTaken: state.isCommunityNameTaken,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  LabeledTextField(
                    label: 'Description',
                    controller: _descriptionController,
                    hintText: 'What is this community about?',
                    keyboardType: TextInputType.multiline,
                    minLines: 3,
                    maxLines: 5,
                    validator: Validators.communityDescription,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Card(
                    child: SwitchListTile(
                      value: _isPrivate,
                      onChanged: (bool value) =>
                          setState(() => _isPrivate = value),
                      title: Text(
                        'Private community',
                        style: context.text.cardTitle,
                      ),
                      subtitle: Text(
                        'Only members can read the posts. Others send a '
                        'request that you accept.',
                        style: context.text.meta,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  PrimaryButton(
                    label: _saving ? 'Creating...' : 'Create community',
                    onPressed: _saving ? null : _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How the community will look in lists: its letter and its su/ name.
class _NamePreview extends StatelessWidget {
  const _NamePreview({required this.name, required this.isPrivate});

  final String name;
  final bool isPrivate;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: p.accentSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 22,
            backgroundColor: p.surface,
            child: Text(
              name.isEmpty ? '?' : TurkishText.upper(name.characters.first),
              style: context.text.heading.copyWith(color: p.accent),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'su/${name.isEmpty ? '...' : name}',
                  style: context.text.cardTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  isPrivate ? 'Private · 1 member' : 'Public · 1 member',
                  style: context.text.meta,
                ),
              ],
            ),
          ),
          Icon(
            isPrivate ? Icons.lock_outline_rounded : Icons.public_rounded,
            color: p.accent,
          ),
        ],
      ),
    );
  }
}
