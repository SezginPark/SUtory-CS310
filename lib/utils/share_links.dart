import '../models/community.dart';
import '../models/post.dart';

/// Links that point into SUtory: a post to share with friends, or an
/// invite that lets someone join a community.
///
/// Invite links look like `https://sutory.app/join/c_courses`. The last
/// part is the community id, so the app can open and join it directly.
class ShareLinks {
  ShareLinks._();

  static const String host = 'sutory.app';
  static const String _postPath = 'p';
  static const String _invitePath = 'join';

  static String post(String postId) => 'https://$host/$_postPath/$postId';

  static String invite(String communityId) {
    return 'https://$host/$_invitePath/$communityId';
  }

  /// What the share sheet sends for a post: its title and community, then
  /// the link.
  static String postMessage(Post post, Community? community) {
    final String where = community == null
        ? ''
        : ' in ${community.displayName}';
    return '"${post.title}"$where on SUtory\n${ShareLinks.post(post.id)}';
  }

  /// What the share sheet sends for an invite.
  static String inviteMessage(Community community) {
    return 'Join ${community.displayName} on SUtory\n'
        '${invite(community.id)}';
  }

  /// The community id inside a pasted invite link, or null when the text
  /// is not an invite link. Spaces around it, a missing `https://`, `www.`
  /// and a slash at the end are all accepted.
  static String? communityIdFromInvite(String text) {
    String link = text.trim();
    if (link.isEmpty || link.contains(' ')) return null;
    if (!link.contains('://')) link = 'https://$link';
    final Uri? uri = Uri.tryParse(link);
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return null;
    }
    final String hostName = uri.host.toLowerCase();
    if (hostName != host && hostName != 'www.$host') return null;
    final List<String> parts = <String>[
      for (final String part in uri.pathSegments)
        if (part.isNotEmpty) part,
    ];
    if (parts.length != 2 || parts.first != _invitePath) return null;
    return parts.last;
  }
}
