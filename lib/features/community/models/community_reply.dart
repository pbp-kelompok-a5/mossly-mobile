import 'community_feed.dart';
import 'community_thread.dart';

class CommunityReply {
  const CommunityReply({
    required this.id,
    required this.author,
    required this.body,
    required this.createdAt,
  });
  final int id;
  final CommunityAuthor author;
  final String body;
  final DateTime createdAt;

  factory CommunityReply.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final body = json['body'];
    final author = json['author'];
    final date = json['created_at'];
    if (id is! int ||
        id < 1 ||
        body is! String ||
        author is! Map<String, dynamic> ||
        date is! String ||
        DateTime.tryParse(date) == null) {
      throw const FormatException('Data balasan tidak valid.');
    }
    return CommunityReply(
      id: id,
      author: CommunityAuthor.fromJson(author),
      body: body,
      createdAt: DateTime.parse(date),
    );
  }
}

class CommunityReplies {
  const CommunityReplies(this.replies, this.pagination);
  final List<CommunityReply> replies;
  final CommunityPagination pagination;
  factory CommunityReplies.fromJson(Map<String, dynamic> json) {
    final rows = json['results'];
    final page = json['pagination'];
    if (rows is! List || page is! Map<String, dynamic>) {
      throw const FormatException('Daftar balasan tidak valid.');
    }
    return CommunityReplies(
      List.unmodifiable(
        rows.map((row) {
          if (row is! Map<String, dynamic>) throw const FormatException();
          return CommunityReply.fromJson(row);
        }),
      ),
      CommunityPagination.fromJson(page),
    );
  }
}
