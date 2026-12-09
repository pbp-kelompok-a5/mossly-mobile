/// Moda aktif dari Carbon; ID dipakai untuk menyimpan preferensi onboarding.
class TransportMode {
  const TransportMode({
    required this.id,
    required this.code,
    required this.name,
  });

  final int id;
  final String code;
  final String name;

  factory TransportMode.fromJson(Map<String, dynamic> json) {
    if (json['id'] is! int ||
        json['code'] is! String ||
        json['name'] is! String) {
      throw const FormatException('Data moda transportasi tidak valid.');
    }
    return TransportMode(
      id: json['id'] as int,
      code: json['code'] as String,
      name: json['name'] as String,
    );
  }
}
