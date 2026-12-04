import 'package:flutter_frontend/features/sorting_guide/data/models/sorting_guide_models.dart';
import 'package:flutter_frontend/features/sorting_guide/data/sorting_guide_api_service.dart';

const String q1 = 'q1';
const String q2 = 'q2';

GuideQuestion guideQuestion({String id = q1, int number = 1}) {
  return GuideQuestion(
    id: id,
    number: number,
    question: 'Une seringue usagée (traitement à domicile) se jette...',
    answers: <GuideAnswer>[
      GuideAnswer(
        id: '$id-a1',
        body: 'Dans la **poubelle noire**, bien refermée',
      ),
      GuideAnswer(id: '$id-a2', body: 'En **pharmacie** ou en déchetterie'),
      GuideAnswer(
        id: '$id-a3',
        body: 'Dans le **bac jaune** avec les autres déchets médicaux',
      ),
    ],
  );
}

AnsweredQuestion answeredQuestion({
  String id = q1,
  int number = 1,
  bool isCorrect = true,
}) {
  return AnsweredQuestion(
    id: id,
    number: number,
    question: 'Question $number',
    comment:
        'Seringues et DASRI → pharmacie ou déchetterie — Spécifique IdF. '
        'Jamais dans une poubelle standard.',
    isCorrect: isCorrect,
  );
}

SortingGuideState guideState({
  int? department = 75,
  List<AnsweredQuestion> answered = const <AnsweredQuestion>[],
  GuideQuestion? current,
  DateTime? nextAvailableOn,
  int remaining = 20,
}) {
  return SortingGuideState(
    department: department,
    answered: answered,
    current: current,
    nextAvailableOn: nextAvailableOn,
    remaining: remaining,
  );
}

class FakeSortingGuideApiService extends SortingGuideApiService {
  FakeSortingGuideApiService({this.onFetchState, this.onSubmitAnswer})
    : super(baseUrl: 'http://localhost:8000');

  Future<SortingGuideState> Function(String accessToken)? onFetchState;
  Future<AnswerResult> Function(String questionId, String answerId)?
  onSubmitAnswer;

  final List<String> accessTokensUsed = <String>[];
  final List<(String, String)> submittedAnswers = <(String, String)>[];
  int fetchCount = 0;

  @override
  Future<SortingGuideState> fetchState(String accessToken) async {
    fetchCount++;
    accessTokensUsed.add(accessToken);
    return onFetchState == null
        ? guideState(current: guideQuestion())
        : onFetchState!(accessToken);
  }

  @override
  Future<AnswerResult> submitAnswer(
    String accessToken, {
    required String questionId,
    required String answerId,
  }) async {
    accessTokensUsed.add(accessToken);
    submittedAnswers.add((questionId, answerId));
    return onSubmitAnswer!(questionId, answerId);
  }
}
