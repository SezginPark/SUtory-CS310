import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_user.dart';
import '../services/image_service.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/responsive_center.dart';
import '../widgets/user_avatar.dart';

/// Profile tab -> Edit profile. The user picks a profile photo from the
/// phone (or removes it) and writes a short bio. Nothing is saved until
/// Save is tapped.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  /// Profile photos are small, so every post and comment can show them.
  static const double photoSize = 400;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _bio;
  late String _photo;
  bool _picking = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final AppUser user = AppStateScope.read(context).currentUser;
    _bio = TextEditingController(text: user.bio);
    _photo = user.photo;
  }

  @override
  void dispose() {
    _bio.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_picking) return;
    final ImageService images = context.read<ImageService>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _picking = true);
    try {
      final String? photo = await images.pickImage(
        maxSide: EditProfileScreen.photoSize,
      );
      if (photo != null && mounted) setState(() => _photo = photo);
    } on ImagePickException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  String? _validateBio(String? value) {
    final String text = value?.trim() ?? '';
    if (text.length > AppUser.maxBioLength) {
      return 'Bio can be at most ${AppUser.maxBioLength} characters';
    }
    return Validators.cleanText(text);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final AppState state = AppStateScope.read(context);
    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await state.saveProfileDetails(bio: _bio.text.trim(), photo: _photo);
      messenger.showSnackBar(const SnackBar(content: Text('Profile saved')));
      navigator.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Your profile could not be saved. Try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppUser user = AppStateScope.of(context).currentUser;
    final AppPalette p = context.palette;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit profile'),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: TextButton(
              onPressed: _saving ? null : _save,
              child: const Text('Save'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: <Widget>[
                Center(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      GestureDetector(
                        onTap: _pickPhoto,
                        child: UserAvatar(
                          name: user.username,
                          radius: 56,
                          photo: _photo,
                        ),
                      ),
                      Positioned(
                        right: -4,
                        bottom: -4,
                        child: IconButton.filled(
                          tooltip: 'Change photo',
                          onPressed: _picking ? null : _pickPhoto,
                          icon: const Icon(Icons.photo_camera_outlined),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Center(
                  child: _photo.isEmpty
                      ? Text(
                          'Tap to add a profile photo',
                          style: context.text.meta,
                        )
                      : TextButton(
                          onPressed: () => setState(() => _photo = ''),
                          style: TextButton.styleFrom(
                            foregroundColor: p.error,
                          ),
                          child: const Text('Remove photo'),
                        ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(user.handle, style: context.text.sectionTitle),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const ValueKey<String>('bio-field'),
                  controller: _bio,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: AppUser.maxBioLength,
                  textCapitalization: TextCapitalization.sentences,
                  validator: _validateBio,
                  decoration: const InputDecoration(
                    labelText: 'Bio',
                    hintText: 'CS student, coffee lover, always at the IC...',
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
