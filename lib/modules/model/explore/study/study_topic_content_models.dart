import 'study_topic_key_utils.dart';
import 'study_topic_video_model.dart';

enum StudyMediaKind { image, video, unknown }

class StudyTopicContentBundle {
  final int? topicId;
  final String topicName;
  final int? courseId;
  final String courseName;
  final int? categoryId;
  final String categoryName;
  final StudyTopicVideo? lessonVideo;
  final List<StudyTopicSection> sections;
  final List<StudyTopicQuizQuestion> finalQuiz;

  const StudyTopicContentBundle({
    required this.topicId,
    required this.topicName,
    required this.courseId,
    required this.courseName,
    required this.categoryId,
    required this.categoryName,
    required this.lessonVideo,
    required this.sections,
    required this.finalQuiz,
  });

  bool get hasSections => sections.isNotEmpty;
}

class StudyTopicSection {
  final int? id;
  final String title;
  final List<StudyTopicCardBlock> cards;
  final List<StudyTopicMediaAsset> media;
  final List<StudyTopicQuizQuestion> quiz;

  const StudyTopicSection({
    required this.id,
    required this.title,
    required this.cards,
    required this.media,
    required this.quiz,
  });

  String get sectionKey {
    if (id != null) {
      return 'section_$id';
    }

    final signature = <Object?>[
      title.trim(),
      for (final card in cards)
        <Object?>[
          card.type,
          card.title.trim(),
          card.body.trim(),
          card.items,
          for (final pair in card.pairs)
            <Object?>[pair.term.trim(), pair.description.trim()],
        ],
      for (final asset in media)
        <Object?>[
          asset.kind.name,
          asset.url.trim(),
          asset.title.trim(),
          asset.thumbnailUrl?.trim(),
          asset.provider?.trim(),
          asset.duration?.trim(),
        ],
      for (final question in quiz)
        <Object?>[
          question.questionText.trim(),
          question.correctAnswerIndex,
          question.explanation.trim(),
          question.bloomLevel.trim(),
          for (final option in question.options) option.text.trim(),
        ],
    ];

    return buildStudyStableKey('section', signature);
  }
}

class StudyTopicCardBlock {
  final String type;
  final String title;
  final String body;
  final List<String> items;
  final List<StudyTopicPairItem> pairs;

  const StudyTopicCardBlock({
    required this.type,
    required this.title,
    required this.body,
    required this.items,
    required this.pairs,
  });

  bool get hasBody => body.trim().isNotEmpty;
  bool get hasItems => items.isNotEmpty;
  bool get hasPairs => pairs.isNotEmpty;
}

class StudyTopicPairItem {
  final String term;
  final String description;

  const StudyTopicPairItem({
    required this.term,
    required this.description,
  });
}

class StudyTopicMediaAsset {
  final StudyMediaKind kind;
  final String url;
  final String title;
  final String? thumbnailUrl;
  final String? provider;
  final String? duration;

  const StudyTopicMediaAsset({
    required this.kind,
    required this.url,
    required this.title,
    this.thumbnailUrl,
    this.provider,
    this.duration,
  });

  bool get isVideo => kind == StudyMediaKind.video;
}

class StudyTopicQuizQuestion {
  final int? id;
  final String questionText;
  final List<StudyTopicQuizOption> options;
  final int correctAnswerIndex;
  final String explanation;
  final String bloomLevel;

  const StudyTopicQuizQuestion({
    required this.id,
    required this.questionText,
    required this.options,
    required this.correctAnswerIndex,
    required this.explanation,
    required this.bloomLevel,
  });
}

class StudyTopicQuizOption {
  final String text;

  const StudyTopicQuizOption({required this.text});
}

class StudyTopicQuizResult {
  final String quizKey;
  final bool isFinalQuiz;
  final int correctCount;
  final int totalQuestions;
  final Map<int, int> answers;

  const StudyTopicQuizResult({
    required this.quizKey,
    required this.isFinalQuiz,
    required this.correctCount,
    required this.totalQuestions,
    required this.answers,
  });

  double get percentage =>
      totalQuestions == 0 ? 0 : (correctCount / totalQuestions) * 100;
}
