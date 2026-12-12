class Post {
  final int userId;
  final int? id; // null for a post we have not sent yet
  final String title;
  final String body;

  const Post({
    required this.userId,
    this.id,
    required this.title,
    required this.body,
  });

  // JSON map -> Post (used when we receive data)
  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      userId: json['userId'] as int,
      id: json['id'] as int?,
      title: json['title'] as String,
      body: json['body'] as String,
    );
  }

  // Post -> JSON map (used when we send data)
  Map<String, dynamic> toJson() => {
        'userId': userId,
        'title': title,
        'body': body,
      };
}
