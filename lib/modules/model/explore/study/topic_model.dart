class TopicCategory {
  final int? categoryId;
  final String? categoryName;
  final List<Topic> topics;

  TopicCategory({
    this.categoryId,
    this.categoryName,
    required this.topics,
  });

  factory TopicCategory.fromJson(Map<String, dynamic> json) {
    return TopicCategory(
      categoryId: json['category_id'] as int?,
      categoryName: json['category_name'] as String?,
      topics: (json['topics'] as List)
          .map((e) => Topic.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class Topic {
  final int topicId;
  final String topicName;

  Topic({required this.topicId, required this.topicName});

  factory Topic.fromJson(Map<String, dynamic> json) {
    return Topic(
      topicId: json['topic_id'] as int,
      topicName: json['topic_name'] as String,
    );
  }
}
