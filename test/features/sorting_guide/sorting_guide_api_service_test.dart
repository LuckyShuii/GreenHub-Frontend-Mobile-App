import 'dart:convert';

import 'package:flutter_frontend/features/sorting_guide/data/models/sorting_guide_models.dart';
import 'package:flutter_frontend/features/sorting_guide/data/sorting_guide_api_service.dart';
import 'package:flutter_frontend/features/sorting_guide/utils/advice_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const Map<String, dynamic> stateBody = <String, dynamic>{
    'department': 75,
    'answered': <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 'q1',
        'number': 1,
        'question': 'Question 1',
        'comment': 'Titre — Corps',
        'is_correct': false,
      },
    ],
    'current': <String, dynamic>{
      'id': 'q2',
      'number': 2,
      'question': 'Un carton de pizza taché de gras, je le mets dans...',
      'answers': <Map<String, dynamic>>[
        <String, dynamic>{'id': 'a1', 'body': '**Bac jaune**'},
        <String, dynamic>{'id': 'a2', 'body': '**Poubelle noire**'},
      ],
    },
    'next_available_on': null,
    'remaining': 19,
  };

  SortingGuideApiService serviceWith(MockClientHandler handler) {
    return SortingGuideApiService(
      baseUrl: 'http://localhost:8000/',
      client: MockClient(handler),
    );
  }

  http.Response jsonResponse(Object body, int statusCode) {
    // Encode en UTF-8 sans charset : le service ne doit pas retomber en latin-1.
    return http.Response.bytes(utf8.encode(jsonEncode(body)), statusCode);
  }

  Matcher apiError(int? statusCode, String message) {
    return isA<SortingGuideApiException>()
        .having(
          (SortingGuideApiException e) => e.statusCode,
          'statusCode',
          statusCode,
        )
        .having((SortingGuideApiException e) => e.message, 'message', message);
  }

  group('SortingGuideApiService', () {
    test('fetches the guide state with the bearer token', () async {
      late http.Request sent;
      final SortingGuideApiService service = serviceWith((request) async {
        sent = request;
        return jsonResponse(stateBody, 200);
      });

      final SortingGuideState state = await service.fetchState('token');

      expect(sent.method, 'GET');
      expect(sent.url.toString(), 'http://localhost:8000/api/sorting-guide');
      expect(sent.headers['Authorization'], 'Bearer token');
      expect(state.department, 75);
      expect(state.answered.single.isCorrect, isFalse);
      expect(state.answered.single.comment, 'Titre — Corps');
      expect(state.current!.number, 2);
      expect(state.current!.question, contains('taché'));
      expect(state.current!.answers.map((GuideAnswer a) => a.id), <String>[
        'a1',
        'a2',
      ]);
      expect(state.nextAvailableOn, isNull);
      expect(state.remaining, 19);
    });

    test('submits an answer and parses the result', () async {
      late http.Request sent;
      final SortingGuideApiService service = serviceWith((request) async {
        sent = request;
        return jsonResponse(<String, dynamic>{
          'is_correct': true,
          'correct_answer_id': 'a2',
          'points_awarded': 10,
          'state': <String, dynamic>{
            ...stateBody,
            'current': null,
            'next_available_on': '2026-11-02',
          },
        }, 200);
      });

      final AnswerResult result = await service.submitAnswer(
        'token',
        questionId: 'q2',
        answerId: 'a2',
      );

      expect(sent.method, 'POST');
      expect(sent.url.path, '/api/sorting-guide/questions/q2/answer');
      expect(jsonDecode(sent.body), <String, dynamic>{'answer_id': 'a2'});
      expect(result.isCorrect, isTrue);
      expect(result.correctAnswerId, 'a2');
      expect(result.pointsAwarded, 10);
      expect(result.state.current, isNull);
      expect(result.state.nextAvailableOn, DateTime(2026, 11, 2));
    });

    test('surfaces the server detail with its status code', () async {
      final SortingGuideApiService service = serviceWith(
        (_) async => jsonResponse(<String, dynamic>{
          'detail':
              'Vous avez déjà répondu au conseil du jour. Revenez demain !',
        }, 429),
      );

      await expectLater(
        service.submitAnswer('token', questionId: 'q', answerId: 'a'),
        throwsA(
          apiError(
            429,
            'Vous avez déjà répondu au conseil du jour. Revenez demain !',
          ),
        ),
      );
    });

    test('maps a 401 without detail so AuthSession can refresh', () async {
      final SortingGuideApiService service = serviceWith(
        (_) async => http.Response('', 401),
      );

      await expectLater(
        service.fetchState('token'),
        throwsA(apiError(401, 'Session expirée ou invalide.')),
      );
    });

    test('maps other errors to a generic message', () async {
      final SortingGuideApiService service = serviceWith(
        (_) async => http.Response('', 500),
      );

      await expectLater(
        service.fetchState('token'),
        throwsA(apiError(500, 'Le serveur a retourné une erreur inattendue.')),
      );
    });

    test('rejects malformed payloads', () async {
      for (final String body in <String>['not json', '{"department": 75}']) {
        final SortingGuideApiService service = serviceWith(
          (_) async => http.Response(body, 200),
        );

        await expectLater(
          service.fetchState('token'),
          throwsA(apiError(null, 'Réponse invalide du serveur.')),
        );
      }
    });

    test('maps network failures', () async {
      final SortingGuideApiService service = serviceWith(
        (_) async => throw http.ClientException('offline'),
      );

      await expectLater(
        service.fetchState('token'),
        throwsA(
          apiError(
            null,
            'Impossible de contacter le serveur. Vérifiez votre connexion.',
          ),
        ),
      );
    });
  });

  group('AdviceText', () {
    test('splits the comment title from its body', () {
      final AdviceText advice = AdviceText.fromComment(
        15,
        'Seringues et DASRI → pharmacie ou déchetterie — Spécifique IdF. '
        'Jamais dans une poubelle standard.',
      );

      expect(
        advice.title,
        'Conseil n°15 - Seringues et DASRI → pharmacie ou déchetterie',
      );
      expect(advice.body, 'Spécifique IdF. Jamais dans une poubelle standard.');
    });

    test('keeps the whole comment as body without separator', () {
      final AdviceText advice = AdviceText.fromComment(3, '  Corps seul ');

      expect(advice.title, 'Conseil n°3');
      expect(advice.body, 'Corps seul');
    });

    test('handles a missing comment', () {
      final AdviceText advice = AdviceText.fromComment(2, null);

      expect(advice.title, 'Conseil n°2');
      expect(advice.body, isEmpty);
    });
  });

  group('parseEmphasis', () {
    List<(String, bool)> parse(String source) => parseEmphasis(
      source,
    ).map((EmphasisSegment s) => (s.text, s.isBold)).toList();

    test('extracts bold segments', () {
      expect(
        parse('Dans la **poubelle noire**, bien refermée'),
        <(String, bool)>[
          ('Dans la ', false),
          ('poubelle noire', true),
          (', bien refermée', false),
        ],
      );
      expect(parse('**Bac jaune**'), <(String, bool)>[('Bac jaune', true)]);
    });

    test('keeps unbalanced markers as plain text', () {
      expect(parse('Un **seul'), <(String, bool)>[('Un **seul', false)]);
    });

    test('strips markers', () {
      expect(
        stripEmphasis('En **pharmacie** ou en déchetterie'),
        'En pharmacie ou en déchetterie',
      );
    });
  });
}
