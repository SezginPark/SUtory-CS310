import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_routes.dart';
import '../models/community.dart';
import '../models/poll.dart';
import '../models/post.dart';
import '../models/post_tag.dart';
import '../services/image_service.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_theme.dart';
import '../theme/app_spacing.dart';
import '../utils/validators.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/app_buttons.dart';
import '../widgets/dialogs/confirmation_dialog.dart';
import '../widgets/empty_state.dart';
import '../widgets/labeled_text_field.dart';
import '../widgets/pill_tabs.dart';
import '../widgets/poll_view.dart';
import '../widgets/post_image.dart';
import '../widgets/responsive_center.dart';

/// Wireframe 7 - Create / Edit Post. A form with community, an optional
/// tag, title, content, an optional image and an optional poll. A poll
/// cannot be changed after posting, so the edit form only shows it. Invalid fields show inline errors; a valid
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

  /// Text fields of the new poll, or null when the post gets no poll.
  List<TextEditingController>? _pollOptions;

  /// Poll of the post being edited. Shown read only.
  Poll? _existingPoll;

  bool get _canAddPoll => _pollOptions == null && _existingPoll == null;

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
      _existingPoll = post.poll;
    } else {
      _communityId = widget.initialCommunityId;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    for (final TextEditingController option in _pollOptions ?? const []) {
      option.dispose();
    }
    super.dispose();
  }

  void _addPoll() {
    setState(() {
      _pollOptions = <TextEditingController>[
        for (int i = 0; i < Poll.minOptions; i++) TextEditingController(),
      ];
    });
  }

  void _addPollOption() {
    setState(() => _pollOptions!.add(TextEditingController()));
  }

  void _removePollOption(int index) {
    final TextEditingController removed = _pollOptions![index];
    setState(() => _pollOptions!.removeAt(index));
    _disposeAfterFrame(<TextEditingController>[removed]);
  }

  void _removePoll() {
    final List<TextEditingController> removed = _pollOptions!;
    setState(() => _pollOptions = null);
    _disposeAfterFrame(removed);
  }

  /// The text fields still use the controllers until the next frame, so
  /// they are disposed after it.
  void _disposeAfterFrame(List<TextEditingController> controllers) {
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      for (final TextEditingController controller in controllers) {
        controller.dispose();
      }
    });
  }

  bool _pickingImage = false;

  /// Opens the phone's photos, like attaching a photo in a chat. The photo
  /// is made smaller and saved inside the post.
  Future<void> _pickImage() async {
    if (_pickingImage) return;
    final ImageService images = context.read<ImageService>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _pickingImage = true);
    try {
      final String? image = await images.pickImage();
      if (image != null && mounted) setState(() => _imageUrl = image);
    } on ImagePickException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _pickingImage = false);
    }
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
        poll: _pollOptions == null
            ? null
            : Poll.create(<String>[
                for (final TextEditingController option in _pollOptions!)
                  option.text,
              ]),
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
    // Only joined communities can get a post. An edited post keeps its own
    // community in the list even if the user left it since.
    final Community? current = widget.isEditing && _communityId != null
        ? state.communityById(_communityId!)
        : null;
    final List<Community> communities = <Community>[
      ...state.postableCommunities,
      if (current != null && !current.isJoined) current,
    ];
    if (communities.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('New Post')),
        body: Center(
          child: EmptyState(
            icon: Icons.groups_outlined,
            message:
                'Join a community first. You can only post in communities '
                "you're a member of.",
            actionLabel: 'Browse communities',
            onAction: () {
              state.selectTab(AppBottomNav.communitiesTab);
              Navigator.of(
                context,
              ).popUntil(ModalRoute.withName(AppRoutes.main));
            },
          ),
        ),
      );
    }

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
                  if (_imageUrl != null) ...<Widget>[
                    _AttachedImage(
                      url: _imageUrl!,
                      onRemove: () => setState(() => _imageUrl = null),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (_existingPoll != null) ...<Widget>[
                    _PollPreview(poll: _existingPoll!),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (_pollOptions != null) ...<Widget>[
                    _PollEditor(
                      controllers: _pollOptions!,
                      onAddOption: _addPollOption,
                      onRemoveOption: _removePollOption,
                      onRemovePoll: _removePoll,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (_imageUrl == null || _canAddPoll)
                    Row(
                      children: <Widget>[
                        if (_imageUrl == null)
                          Expanded(
                            child: _AttachButton(
                              icon: Icons.add_photo_alternate_outlined,
                              label: _pickingImage
                                  ? 'Opening photos...'
                                  : 'Add image',
                              onTap: _pickImage,
                            ),
                          ),
                        if (_imageUrl == null && _canAddPoll)
                          const SizedBox(width: AppSpacing.sm),
                        if (_canAddPoll)
                          Expanded(
                            child: _AttachButton(
                              icon: Icons.bar_chart_rounded,
                              label: 'Add poll',
                              onTap: _addPoll,
                            ),
                          ),
                      ],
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
    bool offered(String? id) =>
        id != null && communities.any((Community c) => c.id == id);
    return FormField<String>(
      // A community the user cannot post in (e.g. one they did not join)
      // is not pre-selected.
      initialValue: offered(initialValue) ? initialValue : null,
      validator: (String? value) {
        return offered(value) ? null : 'Please choose a community';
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
              // The selected community may have left the list (the user
              // left it while the form was open).
              value: offered(field.value) ? field.value : null,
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

/// Compact grey button that adds an image or a poll to the post.
class _AttachButton extends StatelessWidget {
  const _AttachButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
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
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 14,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: 20, color: context.palette.textSecondary),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  label,
                  style: context.text.label.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Text fields for the options of a new poll, 2 to 5 options.
class _PollEditor extends StatelessWidget {
  const _PollEditor({
    required this.controllers,
    required this.onAddOption,
    required this.onRemoveOption,
    required this.onRemovePoll,
  });

  final List<TextEditingController> controllers;
  final VoidCallback onAddOption;
  final ValueChanged<int> onRemoveOption;
  final VoidCallback onRemovePoll;

  @override
  Widget build(BuildContext context) {
    final bool canRemove = controllers.length > Poll.minOptions;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        border: Border.all(color: context.palette.border),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: _PollTitle()),
              TextButton(
                onPressed: onRemovePoll,
                child: const Text('Remove poll'),
              ),
            ],
          ),
          for (int i = 0; i < controllers.length; i++)
            Padding(
              padding: EdgeInsets.only(
                bottom: AppSpacing.sm,
                right: canRemove ? 0 : AppSpacing.sm,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: TextFormField(
                      key: ObjectKey(controllers[i]),
                      controller: controllers[i],
                      style: context.text.body,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(hintText: 'Option ${i + 1}'),
                      validator: (String? value) {
                        return Validators.pollOption(value, <String>[
                          for (int j = 0; j < controllers.length; j++)
                            if (j != i) controllers[j].text,
                        ]);
                      },
                    ),
                  ),
                  if (canRemove)
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      tooltip: 'Remove option',
                      color: context.palette.textSecondary,
                      onPressed: () => onRemoveOption(i),
                    ),
                ],
              ),
            ),
          if (controllers.length < Poll.maxOptions)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onAddOption,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add option'),
              ),
            ),
        ],
      ),
    );
  }
}

/// The poll of a post being edited, shown read only.
class _PollPreview extends StatelessWidget {
  const _PollPreview({required this.poll});

  final Poll poll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _PollTitle(),
        const SizedBox(height: AppSpacing.sm),
        PollView(poll: poll),
        const SizedBox(height: AppSpacing.xs),
        Text("Polls can't be changed after posting.", style: context.text.meta),
      ],
    );
  }
}

/// Small "Poll" heading with a chart icon.
class _PollTitle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(Icons.bar_chart_rounded, size: 18, color: context.palette.accent),
        const SizedBox(width: 6),
        Text('Poll', style: context.text.sectionTitle),
      ],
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
