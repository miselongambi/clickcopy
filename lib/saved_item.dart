class SavedItem {
  final String id;
  final String name;
  final String content;
  final DateTime timestamp;

  SavedItem({
    required this.id,
    required this.name,
    required this.content,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'content': content,
    'timestamp': timestamp.toIso8601String(),
  };

  factory SavedItem.fromJson(Map<String, dynamic> json) => SavedItem(
    id: json['id'],
    name: json['name'],
    content: json['content'],
    timestamp: DateTime.parse(json['timestamp']),
  );
}