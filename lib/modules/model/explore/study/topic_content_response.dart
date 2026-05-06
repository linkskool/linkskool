import 'study_topic_video_model.dart';

Map<String, dynamic>? extractStudyResponseData(Map<String, dynamic>? response) {
  final data = _asMap(response?['data']);
  if (data == null || data.isEmpty) {
    return null;
  }
  return data;
}

Map<String, dynamic>? extractStudyTopicContent(Map<String, dynamic>? response) {
  final data = extractStudyResponseData(response);
  final topicContent = _asMap(data?['topic_content']);
  if (topicContent == null || topicContent.isEmpty) {
    return null;
  }
  return topicContent;
}

bool hasStudyTextSections(Map<String, dynamic>? response) {
  final topicContent = extractStudyTopicContent(response);
  if (topicContent == null) {
    return false;
  }

  final contents = topicContent['contents'];
  return contents is List && contents.isNotEmpty;
}

bool hasStudyContent(Map<String, dynamic>? response) {
  final topicContent = extractStudyTopicContent(response);
  return topicContent != null && topicContent.isNotEmpty;
}

StudyTopicVideo? extractFirstStudyVideo(Map<String, dynamic>? response) {
  final topicContent = extractStudyTopicContent(response);
  if (topicContent == null) {
    return null;
  }

  final responseData = extractStudyResponseData(response);
  final video = _extractFirstVideoEntry(topicContent['media']);
  if (video == null) {
    return null;
  }

  final videoUrl = _firstNonEmptyString(
    video,
    const ['url', 'video_url', 'videoUrl', 'link'],
  );
  if (videoUrl.isEmpty) {
    return null;
  }

  return StudyTopicVideo.fromMap(
    video,
    responseData: responseData,
  );
}

String? extractFirstStudyVideoUrl(Map<String, dynamic>? response) {
  final video = extractFirstStudyVideo(response);
  if (video == null) {
    return null;
  }

  return video.url.isEmpty ? null : video.url;
}

Map<String, dynamic>? _extractFirstVideoEntry(dynamic media) {
  final direct = _extractVideoCandidate(media);
  if (direct != null) {
    return direct;
  }

  if (media is Map) {
    final mediaMap = Map<String, dynamic>.from(media);

    final candidates = <dynamic>[
      mediaMap['video'],
      mediaMap['videos'],
      mediaMap['items'],
      mediaMap['data'],
      mediaMap['content'],
    ];

    for (final candidate in candidates) {
      final extracted = _extractVideoCandidate(candidate);
      if (extracted != null) {
        return extracted;
      }
    }
  }

  if (media is List) {
    for (final item in media) {
      final extracted = _extractVideoCandidate(item);
      if (extracted != null) {
        return extracted;
      }
    }
  }

  return null;
}

Map<String, dynamic>? _extractVideoCandidate(dynamic candidate) {
  if (candidate is Map) {
    final map = Map<String, dynamic>.from(candidate);
    if (_hasVideoUrl(map)) {
      return map;
    }

    final nested = _extractFirstVideoEntry(map['video']);
    if (nested != null) {
      return nested;
    }

    final nestedVideos = map['videos'];
    if (nestedVideos is List) {
      for (final item in nestedVideos) {
        final extracted = _extractVideoCandidate(item);
        if (extracted != null) {
          return extracted;
        }
      }
    }
  } else if (candidate is List) {
    for (final item in candidate) {
      final extracted = _extractVideoCandidate(item);
      if (extracted != null) {
        return extracted;
      }
    }
  }

  return null;
}

bool _hasVideoUrl(Map<String, dynamic> video) {
  final url = _firstNonEmptyString(
    video,
    const ['url', 'video_url', 'videoUrl', 'link'],
  );
  return url.isNotEmpty;
}

Map<String, dynamic>? _asMap(dynamic value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  return null;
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

String _firstNonEmptyString(
  Map<String, dynamic> map,
  List<String> keys,
) {
  for (final key in keys) {
    final value = _stringValue(map[key]);
    if (value.isNotEmpty) {
      return value;
    }
  }
  return '';
}
