import 'package:linkschool/modules/model/explore/study/study_topic_content_models.dart';
import 'package:linkschool/modules/model/explore/study/topic_content_response.dart'
    as study_response;

class StudyTopicContentParser {
  const StudyTopicContentParser();

  StudyTopicContentBundle? parse(Map<String, dynamic>? response) {
    final data = study_response.extractStudyResponseData(response);
    final topicContent = study_response.extractStudyTopicContent(response);

    if (data == null || topicContent == null) {
      return null;
    }

    return StudyTopicContentBundle(
      topicId: _intValue(data['topic_id']),
      topicName: _stringValue(data['topic_name']),
      courseId: _intValue(data['course_id']),
      courseName: _stringValue(data['course_name']),
      categoryId: _intValue(data['category_id']),
      categoryName: _stringValue(data['category_name']),
      lessonVideo: study_response.extractFirstStudyVideo(response),
      sections: _parseSections(topicContent['contents']),
      finalQuiz: _parseQuestions(topicContent['final_quiz']),
    );
  }

  List<StudyTopicSection> _parseSections(dynamic rawSections) {
    if (rawSections is! List) {
      return const [];
    }

    return rawSections
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .map((json) {
          final title = _stringValue(json['title']);
          final subsections = _parseSubsections(json['subsections']);

          return StudyTopicSection(
            id: _intValue(json['id']),
            title: title,
            subsections: subsections.isNotEmpty
                ? subsections
                : _parseLegacySectionAsSubsection(json, title),
            quiz: _parseQuestions(json['quiz']),
          );
        })
        .where((section) =>
            section.title.isNotEmpty ||
            section.subsections.isNotEmpty ||
            section.quiz.isNotEmpty)
        .toList(growable: false);
  }

  List<StudyTopicSubsection> _parseSubsections(dynamic rawSubsections) {
    if (rawSubsections is! List) {
      return const [];
    }

    return rawSubsections
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .map((json) => StudyTopicSubsection(
              id: _intValue(json['id']),
              title: _stringValue(json['title']),
              cards: _parseCards(json['cards']),
              media: _parseMedia(json['media']),
            ))
        .where((sub) =>
            sub.title.isNotEmpty ||
            sub.cards.isNotEmpty ||
            sub.media.isNotEmpty)
        .toList(growable: false);
  }

  List<StudyTopicSubsection> _parseLegacySectionAsSubsection(
    Map<String, dynamic> json,
    String sectionTitle,
  ) {
    final cards = _parseCards(json['cards']);
    final media = _parseMedia(json['media']);
    if (cards.isEmpty && media.isEmpty) return const [];

    return [
      StudyTopicSubsection(
        id: _intValue(json['id']),
        title: sectionTitle,
        cards: cards,
        media: media,
      ),
    ];
  }

  List<StudyTopicCardBlock> _parseCards(dynamic rawCards) {
    if (rawCards is! List) {
      return const [];
    }

    return rawCards
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .map((json) {
      final type = _stringValue(json['type']).toLowerCase();
      final items = _parseStringItems(json['items']);
      final pairs = _parsePairs(json['items']);
      final body = _stringValue(json['body']);

      return StudyTopicCardBlock(
        type: type.isNotEmpty ? type : 'text',
        title: _stringValue(json['title']),
        body: body,
        items: type == 'list' ? items : const [],
        pairs: type == 'pairs' ? pairs : const [],
      );
    }).toList(growable: false);
  }

  List<StudyTopicMediaAsset> _parseMedia(dynamic rawMedia) {
    if (rawMedia is! List) {
      return const [];
    }

    return rawMedia
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .map((json) {
          final kind = _mediaKind(_stringValue(json['type']));
          final url = _stringValue(json['url']);
          if (url.isEmpty) {
            return null;
          }

          return StudyTopicMediaAsset(
            kind: kind,
            url: url,
            title: _stringValue(json['title']),
            thumbnailUrl: _nullableString(json['thumbnail_url']),
            provider: _nullableString(json['provider']),
            duration: _nullableString(json['duration']),
          );
        })
        .whereType<StudyTopicMediaAsset>()
        .toList(growable: false);
  }

  List<StudyTopicQuizQuestion> _parseQuestions(dynamic rawQuestions) {
    if (rawQuestions is! List) {
      return const [];
    }

    return rawQuestions
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .map((json) {
          final questionText = _stringValue(json['question_text']);
          final options = _parseOptions(json['options']);
          final correctAnswer = _intValue(json['correct_answer']);

          if (questionText.isEmpty ||
              options.isEmpty ||
              correctAnswer == null ||
              correctAnswer < 0 ||
              correctAnswer >= options.length) {
            return null;
          }

          return StudyTopicQuizQuestion(
            id: _intValue(json['id']),
            questionText: questionText,
            options: options,
            correctAnswerIndex: correctAnswer,
            explanation: _stringValue(json['explanation']),
            bloomLevel: _stringValue(json['bloom_level']),
          );
        })
        .whereType<StudyTopicQuizQuestion>()
        .toList(growable: false);
  }

  List<StudyTopicQuizOption> _parseOptions(dynamic rawOptions) {
    if (rawOptions is! List) {
      return const [];
    }

    return rawOptions
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .map((json) => StudyTopicQuizOption(
              text: _stringValue(json['text']),
            ))
        .where((option) => option.text.isNotEmpty)
        .toList(growable: false);
  }

  List<String> _parseStringItems(dynamic rawItems) {
    if (rawItems is! List) {
      return const [];
    }

    return rawItems
        .map((item) => _stringValue(item))
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  List<StudyTopicPairItem> _parsePairs(dynamic rawItems) {
    if (rawItems is! List) {
      return const [];
    }

    return rawItems
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .map((json) => StudyTopicPairItem(
              term: _stringValue(json['term']),
              description: _stringValue(json['description']),
            ))
        .where((pair) => pair.term.isNotEmpty || pair.description.isNotEmpty)
        .toList(growable: false);
  }

  StudyMediaKind _mediaKind(String type) {
    switch (type.toLowerCase()) {
      case 'image':
        return StudyMediaKind.image;
      case 'video':
        return StudyMediaKind.video;
      default:
        return StudyMediaKind.unknown;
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

  String? _nullableString(dynamic value) {
    final valueString = _stringValue(value);
    return valueString.isEmpty ? null : valueString;
  }

  int? _intValue(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}
