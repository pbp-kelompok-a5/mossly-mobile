Map<String, dynamic> authorJson({int id = 1}) => {
  'id': id,
  'username': 'eleazar$id',
  'display_name': 'Eleazar $id',
  'avatar': 'leaf',
};
Map<String, dynamic> threadJson({
  int id = 1,
  int authorId = 1,
  String title = 'Bawa tumbler',
  bool liked = false,
  int likes = 0,
  int replies = 0,
  bool auto = false,
}) => {
  'id': id,
  'title': title,
  'body': 'Mulai dari kebiasaan kecil.',
  'category': auto ? 'achievement' : 'tips',
  'author': authorJson(id: authorId),
  'is_auto_post': auto,
  'created_at': '2026-12-07T01:00:00Z',
  'updated_at': '2026-12-07T01:00:00Z',
  'like_count': likes,
  'reply_count': replies,
  'is_liked': liked,
};
Map<String, dynamic> paginationJson({int page = 1, int total = 1}) => {
  'page': page,
  'total_pages': total,
  'has_next': page < total,
  'has_previous': page > 1,
};
Map<String, dynamic> feedJson({
  List<Map<String, dynamic>>? threads,
  String category = '',
}) => {
  'category': category,
  'results': threads ?? [threadJson()],
  'pagination': paginationJson(),
};
Map<String, dynamic> replyJson({int id = 1, String body = 'Setuju!'}) => {
  'id': id,
  'body': body,
  'author': authorJson(id: 2),
  'created_at': '2026-12-07T02:00:00Z',
};
Map<String, dynamic> repliesJson({List<Map<String, dynamic>>? replies}) => {
  'results': replies ?? [replyJson()],
  'pagination': paginationJson(),
};
