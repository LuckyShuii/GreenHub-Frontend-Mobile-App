class GuideAnswer {
  const GuideAnswer({required this.id, required this.body});

  factory GuideAnswer.fromJson(Map<String, dynamic> json) {
    return GuideAnswer(id: json['id'] as String, body: json['body'] as String);
  }

  final String id;
  final String body;
}

class GuideQuestion {
  const GuideQuestion({
    required this.id,
    required this.number,
    required this.question,
    required this.answers,
  });

  factory GuideQuestion.fromJson(Map<String, dynamic> json) {
    return GuideQuestion(
      id: json['id'] as String,
      number: json['number'] as int,
      question: json['question'] as String,
      answers: (json['answers'] as List<dynamic>)
          .map(
            (dynamic answer) =>
                GuideAnswer.fromJson(answer as Map<String, dynamic>),
          )
          .toList(growable: false),
    );
  }

  final String id;
  final int number;
  final String question;
  final List<GuideAnswer> answers;
}

class AnsweredQuestion {
  const AnsweredQuestion({
    required this.id,
    required this.number,
    required this.question,
    required this.comment,
    required this.isCorrect,
  });

  factory AnsweredQuestion.fromJson(Map<String, dynamic> json) {
    return AnsweredQuestion(
      id: json['id'] as String,
      number: json['number'] as int,
      question: json['question'] as String,
      comment: json['comment'] as String?,
      isCorrect: json['is_correct'] as bool,
    );
  }

  final String id;
  final int number;
  final String question;
  final String? comment;
  final bool isCorrect;
}

class SortingGuideState {
  const SortingGuideState({
    required this.department,
    required this.answered,
    required this.current,
    required this.nextAvailableOn,
    required this.remaining,
  });

  factory SortingGuideState.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic>? current =
        json['current'] as Map<String, dynamic>?;
    final String? nextAvailableOn = json['next_available_on'] as String?;
    return SortingGuideState(
      department: json['department'] as int?,
      answered: (json['answered'] as List<dynamic>)
          .map(
            (dynamic item) =>
                AnsweredQuestion.fromJson(item as Map<String, dynamic>),
          )
          .toList(growable: false),
      current: current == null ? null : GuideQuestion.fromJson(current),
      nextAvailableOn: nextAvailableOn == null
          ? null
          : DateTime.parse(nextAvailableOn),
      remaining: json['remaining'] as int,
    );
  }

  final int? department;
  final List<AnsweredQuestion> answered;
  final GuideQuestion? current;
  final DateTime? nextAvailableOn;
  final int remaining;
}

class AnswerResult {
  const AnswerResult({
    required this.isCorrect,
    required this.correctAnswerId,
    required this.pointsAwarded,
    required this.state,
  });

  factory AnswerResult.fromJson(Map<String, dynamic> json) {
    return AnswerResult(
      isCorrect: json['is_correct'] as bool,
      correctAnswerId: json['correct_answer_id'] as String,
      pointsAwarded: json['points_awarded'] as int,
      state: SortingGuideState.fromJson(json['state'] as Map<String, dynamic>),
    );
  }

  final bool isCorrect;
  final String correctAnswerId;
  final int pointsAwarded;
  final SortingGuideState state;
}
