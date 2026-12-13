import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../data/sample_data.dart';
import '../models/community.dart';
import '../models/post.dart';
import '../models/post_tag.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_theme.dart';
import '../theme/app_spacing.dart';
import '../utils/validators.dart';
import '../widgets/app_buttons.dart';
import '../widgets/dialogs/confirmation_dialog.dart';
import '../widgets/labeled_text_field.dart';
import '../widgets/pill_tabs.dart';
import '../widgets/post_image.dart';
import '../widgets/responsive_center.dart';

/// Wireframe 7 - Create / Edit Post. A form with community, an optional
/// tag, title, content and an optional image. Invalid fields show inline errors; a valid
/// submission shows a confirmation dialog.
///
/// New post -> back to the Home Feed. Edited post -> back to Post Detail.
class PostFormScreen extends StatefulWidget {
  const PostFormScreen({super.key, this.initialCommunityId, this.editPostId});

  /// Community selected when the form opens (from a Community Page).
  final String? initialCommunityId;

  /// Id of the post to edit, or null to create a new post.
  final String? editPostId;

  bool get isEditing => editPostId != null;

  @override
  State<PostFormScreen> createState() => _PostFormScreenState();
}

class _PostFormScreenState extends State<PostFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  String? _communityId;
  PostTag? _tag;
  String? _imageUrl;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    // Pre-fill the form: with the post when editing, or with the community
    // the user came from when creating.
    final AppState state = AppStateScope.read(context);
    final Post? post = widget.isEditing
        ? state.postById(widget.editPostId!)
        : null;
    if (post != null) {
      _communityId = post.communityId;
      _tag = post.tag;
      _titleController.text = post.title;
      _contentController.text = post.content;
      _imageUrl = post.imageUrl;
    } else {
      _communityId = widget.initialCommunityId;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  /// Step 2.2 has no image picker yet, so this attaches a sample photo.
  void _attachSampleImage() {
    final int postCount = AppStateScope.read(context).posts().length;
    final List<String> images = SampleData.attachableImages;
    setState(() => _imageUrl = images[postCount % images.length]);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    final AppState state = AppStateScope.read(context);
    final NavigatorState navigator = Navigator.of(context);
    final String communityId = _communityId!;
    final String communityName =
        state.communityById(communityId)?.displayName ?? 'the community';
    FocusScope.of(context).unfocus();

    if (widget.isEditing) {
      state.updatePost(
        widget.editPostId!,
        communityId: communityId,
        title: _titleController.text,
        content: _contentController.text,
        imageUrl: _imageUrl,
        tag: _tag,
      );
      await showConfirmationDialog(
        context,
        title: 'Post updated',
        message: 'Your changes have been saved.',
      );
      // Back to Post Detail, which now shows the updated content.
      navigator.pop();
    } else {
      state.addPost(
        communityId: communityId,
        title: _titleController.text,
        content: _contentController.text,
        imageUrl: _imageUrl,
        tag: _tag,
      );
      await showConfirmationDialog(
        context,
        title: 'Post published',
        message: 'Your post is now live in $communityName.',
      );
      // Back to the Home Feed, where the new post is at the top.
      state.selectTab(0);
      navigator.popUntil(ModalRoute.withName(AppRoutes.main));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final List<Community> communities = state.communities;

    return Scaffold(
      appBar: AppBar(title: Text(widget.isEditing ? 'Edit Post' : 'New Post')),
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
                  Text('Community', style: context.text.label),
                  const SizedBox(height: AppSpacing.xs),
                  _CommunityField(
                    communities: communities,
                    initialValue: _communityId,
                    onChanged: (String? id) => _communityId = id,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Tag', style: context.text.label),
                  const SizedBox(height: AppSpacing.xs),
                  _TagPicker(
                    value: _tag,
                    onChanged: (PostTag? tag) => setState(() => _tag = tag),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  LabeledTextField(
                    label: 'Title',
                    controller: _titleController,
                    textInputAction: TextInputAction.next,
                    validator: Validators.postTitle,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  LabeledTextField(
                    label: 'Content',
                    controller: _contentController,
                    keyboardType: TextInputType.multiline,
                    minLines: 5,
                    maxLines: 10,
                    validator: Validators.postContent,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (_imageUrl == null)
                    _AddImageButton(onTap: _attachSampleImage)
                  else
                    _AttachedImage(
                      url: _imageUrl!,
                      onRemove: () => setState(() => _imageUrl = null),
                    ),
                  const SizedBox(height: AppSpacing.xl),
                  PrimaryButton(
                    label: widget.isEditing ? 'Save changes' : 'Post',
                    onPressed: _submit,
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

/// Dropdown for choosing the community, wrapped in a [FormField] so it is
/// validated together with the text fields and shows its error inline.
class _CommunityField extends StatelessWidget {
  const _CommunityField({
    required this.communities,
    required this.initialValue,
    required this.onChanged,
  });

  final List<Community> communities;
  final String? initialValue;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      initialValue: initialValue,
      validator: (String? value) {
        return value == null ? 'Please choose a community' : null;
      },
      builder: (FormFieldState<String> field) {
        return InputDecorator(
          decoration: InputDecoration(
            errorText: field.errorText,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: field.value,
              isExpanded: true,
              dropdownColor: context.palette.surface,
              style: context.text.body,
              icon: Icon(
                Icons.arrow_drop_down,
                color: context.palette.textPrimary,
              ),
              hint: Text('Choose a community', style: context.text.bodyMuted),
              items: <DropdownMenuItem<String>>[
                for (final Community community in communities)
                  DropdownMenuItem<String>(
                    value: community.id,
                    child: Text(
                      community.displayName,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (String? id) {
                field.didChange(id);
                onChanged(id);
              },
            ),
          ),
        );
      },
    );
  }
}

/// Optional tag of the post: "None" or one of the [PostTag]s.
class _TagPicker extends StatelessWidget {
  const _TagPicker({required this.value, required this.onChanged});

  final PostTag? value;
  final ValueChanged<PostTag?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: <Widget>[
        ChoicePill(
          label: 'None',
          isSelected: value == null,
          onTap: () => onChanged(null),
        ),
        for (final PostTag tag in PostTag.values)
          ChoicePill(
            label: tag.label,
            isSelected: value == tag,
            onTap: () => onChanged(tag),
          ),
      ],
    );
  }
}

/// The "+ Add image" box shown while the post has no image.
class _AddImageButton extends StatelessWidget {
  const _AddImageButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(AppRadius.md);
    return Material(
      color: context.palette.surfaceMuted,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(Icons.add_photo_alternate_outlined, size: 20),
                  SizedBox(width: AppSpacing.sm),
                  Flexible(child: Text('Add image', style: context.text.label)),
                ],
              ),
              SizedBox(height: AppSpacing.xs),
              Text(
                'Attaches a sample photo for now',
                style: context.text.meta,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Preview of the attached image with a button to remove it.
class _AttachedImage extends StatelessWidget {
  const _AttachedImage({required this.url, required this.onRemove});

  final String url;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PostImage(url: url),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: onRemove,
            icon: const Icon(Icons.close, size: 18),
            label: const Text('Remove image'),
          ),
        ),
      ],
    );
  }
}
