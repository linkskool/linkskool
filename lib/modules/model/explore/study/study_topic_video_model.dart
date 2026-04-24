class StudyTopicVideo {
  final int? id;
  final String title;
  final String url;
  final String provider;
  final String duration;
  final String? thumbnailUrl;
  final String? type;
  final int? topicId;
  final String? topicName;
  final int? courseId;
  final String? courseName;
  final int? categoryId;
  final String? categoryName;

  const StudyTopicVideo({
    this.id,
    required this.title,
    required this.url,
    this.provider = '',
    this.duration = '',
    this.thumbnailUrl,
    this.type,
    this.topicId,
    this.topicName,
    this.courseId,
    this.courseName,
    this.categoryId,
    this.categoryName,
  });

  factory StudyTopicVideo.fromMap(
    Map<String, dynamic> video, {
    Map<String, dynamic>? responseData,
  }) {
    final title = _firstNonEmptyString(video, const ['title']) ??
        _nullableString(responseData?['topic_name']) ??
        '';
    final url = _firstNonEmptyString(
          video,
          const ['url', 'video_url', 'videoUrl', 'link'],
        ) ??
        '';

    return StudyTopicVideo(
      id: _intValue(video['id']),
      title: title,
      url: url,
      provider: _stringValue(video['provider']),
      duration: _stringValue(video['duration']),
      thumbnailUrl: _nullableString(video['thumbnail_url']),
      type: _nullableString(video['type']),
      topicId: _intValue(responseData?['topic_id']),
      topicName: _nullableString(responseData?['topic_name']),
      courseId: _intValue(responseData?['course_id']),
      courseName: _nullableString(responseData?['course_name']),
      categoryId: _intValue(responseData?['category_id']),
      categoryName: _nullableString(responseData?['category_name']),
    );
  }

  bool get isYouTubeUrl {
    final normalized = url.toLowerCase();
    return normalized.contains('youtube.com') ||
        normalized.contains('youtu.be');
  }
}

String _stringValue(dynamic value) {
  if (value is String) {
    return value.trim();
  }
  if (value != null) {
    final asString = value.toString().trim();
    if (asString.isNotEmpty) {
      return asString;
    }
  }
  return '';
}

String? _firstNonEmptyString(
  Map<String, dynamic> map,
  List<String> keys,
) {
  for (final key in keys) {
    final value = _stringValue(map[key]);
    if (value.isNotEmpty) {
      return value;
    }
  }
  return null;
}

String? _nullableString(dynamic value) {
  final stringValue = _stringValue(value);
  return stringValue.isEmpty ? null : stringValue;
}

int? _intValue(dynamic value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value);
  }
  return null;
}
