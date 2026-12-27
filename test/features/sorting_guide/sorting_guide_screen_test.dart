import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_frontend/app/router.dart';
import 'package:flutter_frontend/features/auth/data/auth_session.dart';
import 'package:flutter_frontend/features/sorting_guide/data/models/sorting_guide_models.dart';
import 'package:flutter_frontend/features/sorting_guide/data/sorting_guide_api_service.dart';
import 'package:flutter_frontend/features/sorting_guide/screens/sorting_guide_screen.dart';
import 'package:flutter_frontend/features/sorting_guide/theme/sorting_guide_colors.dart';
import 'package:flutter_frontend/features/sorting_guide/widgets/advice_card_widget.dart';
import 'package:flutter_frontend/features/sorting_guide/widgets/answer_option_widget.dart';
import 'package:flutter_frontend/shared/services/app_notification_service.dart';
import 'package:flutter_frontend/shared/theme/app_theme.dart';
import 'package:flutter_frontend/shared/widgets/app_notification_host_widget.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_sorting_guide.dart';

void main() {
  const Duration reveal = Duration(seconds: 1);
  const String seringueTitle =
      'Conseil n°1 - Seringues et DASRI → pharmacie ou déchetterie';

  late FakeSortingGuideApiService guideApi;
  late AppNotificationService notifications;

  setUp(() {
    guideApi = FakeSortingGuideApiService();
    notifications = AppNotificationService();
  });

  tearDown(() => notifications.dispose());

  Future<AuthSession> signedInSession() async {
    final AuthSession session = AuthSession(
      authApiService: FakeAuthApiService(),
      tokenStorage: InMemoryTokenStorage(),
    );
    await session.login(email: 'ada@example.com', password: 'MotDePasse1!');
    return session;
  }

  Future<GoRouter> pumpGuide(
    WidgetTester tester, {
    String initialLocation = AppRoutes.sortingGuide,
  }) async {
    final AuthSession session = await signedInSession();
    final GoRouter router = GoRouter(
      initialLocation: initialLocation,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutes.home,
          builder: (context, state) => const Text('Accueil'),
        ),
        GoRoute(
          path: AppRoutes.sortingGuide,
          builder: (context, state) => SortingGuideScreen(
            authSession: session,
            apiService: guideApi,
            revealDuration: reveal,
          ),
        ),
        GoRoute(
          path: AppRoutes.profile,
          builder: (context, state) => const Text('Profil'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: router,
        builder: (context, child) =>
            AppNotificationHost(controller: notifications, child: child!),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  Finder option(String answerId) =>
      find.byKey(ValueKey<String>('answer-$answerId'));

  AnswerOptionState stateOf(WidgetTester tester, String answerId) =>
      tester.widget<AnswerOptionWidget>(option(answerId)).state;

  List<String> notificationMessages() => notifications.visibleNotifications
      .map((AppNotification n) => n.message)
      .toList();

  AnswerResult resultFor(String answerId, {required bool correct}) {
    return AnswerResult(
      isCorrect: correct,
      correctAnswerId: '$q1-a2',
      pointsAwarded: correct ? 10 : 0,
      state: guideState(
        answered: <AnsweredQuestion>[answeredQuestion(isCorrect: correct)],
        nextAvailableOn: DateTime(2026, 11, 2),
        remaining: 19,
      ),
    );
  }

  testWidgets('advice list does not stretch or glow on overscroll', (
    WidgetTester tester,
  ) async {
    await pumpGuide(tester);

    expect(find.byType(StretchingOverscrollIndicator), findsNothing);
    expect(find.byType(GlowingOverscrollIndicator), findsNothing);
  });

  testWidgets('first visit only shows the first advice question', (
    WidgetTester tester,
  ) async {
    await pumpGuide(tester);

    expect(find.text('Guide de tri'), findsOneWidget);
    expect(find.text('Apprendre à mieux trier!'), findsOneWidget);
    expect(find.text('Conseil n°1'), findsOneWidget);
    expect(
      find.text('Une seringue usagée (traitement à domicile) se jette...'),
      findsOneWidget,
    );
    expect(find.byType(AnswerOptionWidget), findsNWidgets(3));
    expect(find.byType(AdviceCardWidget), findsNothing);
    for (final String id in <String>['$q1-a1', '$q1-a2', '$q1-a3']) {
      expect(stateOf(tester, id), AnswerOptionState.idle);
    }

    final RichText richText = tester.widget<RichText>(
      find.descendant(of: option('$q1-a1'), matching: find.byType(RichText)),
    );
    final TextSpan root = richText.text as TextSpan;
    final List<InlineSpan> spans = root.children!.single is TextSpan
        ? (root.children!.single as TextSpan).children!
        : root.children!;
    expect(
      spans
          .whereType<TextSpan>()
          .map((TextSpan s) => (s.text, s.style!.fontWeight))
          .toList(),
      <(String?, FontWeight?)>[
        ('Dans la ', FontWeight.w600),
        ('poubelle noire', FontWeight.w700),
        (', bien refermée', FontWeight.w600),
      ],
    );
    expect(guideApi.accessTokensUsed, <String>['access-1']);
  });

  testWidgets(
    'a correct answer reveals the correction, congratulates, then shows the advice',
    (WidgetTester tester) async {
      guideApi.onSubmitAnswer = (questionId, answerId) async =>
          resultFor(answerId, correct: true);
      await pumpGuide(tester);

      await tester.tap(option('$q1-a2'));
      await tester.pump();

      expect(guideApi.submittedAnswers, <(String, String)>[(q1, '$q1-a2')]);
      expect(stateOf(tester, '$q1-a1'), AnswerOptionState.wrong);
      expect(stateOf(tester, '$q1-a2'), AnswerOptionState.correct);
      expect(stateOf(tester, '$q1-a3'), AnswerOptionState.wrong);
      expect(find.text('En pharmacie ou en déchetterie'), findsOneWidget);
      expect(notificationMessages(), <String>['Bravo, bonne réponse ! +10 XP']);
      expect(
        notifications.visibleNotifications.single.type,
        AppNotificationType.success,
      );

      final BoxDecoration correct =
          tester
                  .widget<Container>(
                    find
                        .descendant(
                          of: option('$q1-a2'),
                          matching: find.byType(Container),
                        )
                        .first,
                  )
                  .decoration!
              as BoxDecoration;
      expect((correct.border! as Border).top.color, SortingGuideColors.correct);
      expect(
        find.descendant(
          of: option('$q1-a1'),
          matching: find.byWidgetPredicate(
            (Widget w) =>
                w is SvgPicture &&
                (w.bytesLoader as SvgAssetLoader).assetName ==
                    'assets/icons/sorting_guide_cross_line.svg',
          ),
        ),
        findsNWidgets(2),
      );

      await tester.pump(reveal);
      await tester.pumpAndSettle();

      expect(find.byType(AnswerOptionWidget), findsNothing);
      expect(find.text(seringueTitle), findsOneWidget);
      expect(
        find.text('Spécifique IdF. Jamais dans une poubelle standard.'),
        findsOneWidget,
      );
      expect(find.text('À demain !'), findsOneWidget);
      expect(find.textContaining('conseil n°2'), findsOneWidget);
      notifications.reset();
    },
  );

  testWidgets('a wrong answer still shows the advice with a failure message', (
    WidgetTester tester,
  ) async {
    guideApi.onSubmitAnswer = (questionId, answerId) async =>
        resultFor(answerId, correct: false);
    await pumpGuide(tester);

    await tester.tap(option('$q1-a1'));
    await tester.pump();

    expect(stateOf(tester, '$q1-a2'), AnswerOptionState.correct);
    expect(notificationMessages(), <String>[
      "Raté ! Ce n'était pas la bonne réponse.",
    ]);
    expect(
      notifications.visibleNotifications.single.type,
      AppNotificationType.error,
    );

    await tester.pump(reveal);
    await tester.pumpAndSettle();

    expect(find.text(seringueTitle), findsOneWidget);
    notifications.reset();
  });

  testWidgets('ignores taps while an answer is being submitted', (
    WidgetTester tester,
  ) async {
    final Completer<AnswerResult> pending = Completer<AnswerResult>();
    guideApi.onSubmitAnswer = (questionId, answerId) => pending.future;
    await pumpGuide(tester);

    await tester.tap(option('$q1-a2'));
    await tester.pump();
    expect(stateOf(tester, '$q1-a2'), AnswerOptionState.selected);
    await tester.tap(option('$q1-a3'));
    await tester.pump();

    expect(guideApi.submittedAnswers, hasLength(1));
    pending.complete(resultFor('$q1-a2', correct: true));
    await tester.pump();
    await tester.tap(option('$q1-a3'));
    await tester.pump();
    expect(guideApi.submittedAnswers, hasLength(1));
    await tester.pump(reveal);
    await tester.pumpAndSettle();
    notifications.reset();
  });

  testWidgets(
    'after a restart, answered advice is listed before the next one',
    (WidgetTester tester) async {
      guideApi.onFetchState = (_) async => guideState(
        answered: <AnsweredQuestion>[
          answeredQuestion(),
          answeredQuestion(id: q2, number: 2, isCorrect: false),
        ],
        current: guideQuestion(id: 'q3', number: 3),
        remaining: 18,
      );
      await pumpGuide(tester);

      expect(find.byType(AdviceCardWidget), findsNWidgets(2));
      expect(find.text(seringueTitle), findsOneWidget);
      expect(
        find.text(
          'Conseil n°2 - Seringues et DASRI → pharmacie ou déchetterie',
        ),
        findsOneWidget,
      );
      expect(find.text('Conseil n°3'), findsOneWidget);
      expect(find.byType(AnswerOptionWidget), findsNWidgets(3));
    },
  );

  testWidgets('waits for tomorrow when today\'s advice was answered', (
    WidgetTester tester,
  ) async {
    guideApi.onFetchState = (_) async => guideState(
      answered: <AnsweredQuestion>[answeredQuestion()],
      nextAvailableOn: DateTime(2026, 11, 2),
      remaining: 19,
    );
    await pumpGuide(tester);

    expect(find.text(seringueTitle), findsOneWidget);
    expect(find.text('À demain !'), findsOneWidget);
    expect(find.byType(AnswerOptionWidget), findsNothing);
  });

  testWidgets('congratulates once every advice was discovered', (
    WidgetTester tester,
  ) async {
    guideApi.onFetchState = (_) async => guideState(
      answered: <AnsweredQuestion>[answeredQuestion()],
      remaining: 0,
    );
    await pumpGuide(tester);

    expect(find.text('Bravo !'), findsOneWidget);
  });

  testWidgets('tells when no advice exists for the department', (
    WidgetTester tester,
  ) async {
    guideApi.onFetchState = (_) async =>
        guideState(department: 69, remaining: 0);
    await pumpGuide(tester);

    expect(find.text('Bientôt disponible'), findsOneWidget);
  });

  testWidgets('asks for a postal code and reloads after the profile', (
    WidgetTester tester,
  ) async {
    guideApi.onFetchState = (_) async =>
        guideState(department: null, remaining: 0);
    final GoRouter router = await pumpGuide(tester);
    router.go(AppRoutes.home);
    await tester.pumpAndSettle();
    router.push(AppRoutes.sortingGuide);
    await tester.pumpAndSettle();
    final int fetchesBefore = guideApi.fetchCount;

    expect(find.text('Code postal manquant'), findsOneWidget);
    await tester.tap(find.text('Compléter mon profil'));
    await tester.pumpAndSettle();
    expect(find.text('Profil'), findsOneWidget);

    guideApi.onFetchState = (_) async => guideState(current: guideQuestion());
    router.pop();
    await tester.pumpAndSettle();

    expect(guideApi.fetchCount, fetchesBefore + 1);
    expect(find.text('Conseil n°1'), findsOneWidget);
  });

  testWidgets('shows a retry button when loading fails', (
    WidgetTester tester,
  ) async {
    guideApi.onFetchState = (_) async =>
        throw const SortingGuideApiException('Serveur indisponible.');
    await pumpGuide(tester);

    expect(find.text('Serveur indisponible.'), findsOneWidget);
    guideApi.onFetchState = null;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    expect(find.text('Conseil n°1'), findsOneWidget);
  });

  testWidgets('reloads the guide when the server refuses the answer', (
    WidgetTester tester,
  ) async {
    guideApi.onSubmitAnswer = (questionId, answerId) async =>
        throw const SortingGuideApiException(
          'Vous avez déjà répondu au conseil du jour. Revenez demain !',
          statusCode: 429,
        );
    await pumpGuide(tester);
    guideApi.onFetchState = (_) async => guideState(
      answered: <AnsweredQuestion>[answeredQuestion()],
      nextAvailableOn: DateTime(2026, 11, 2),
    );

    await tester.tap(option('$q1-a2'));
    await tester.pumpAndSettle();

    expect(notificationMessages(), <String>[
      'Vous avez déjà répondu au conseil du jour. Revenez demain !',
    ]);
    expect(find.text('À demain !'), findsOneWidget);
    notifications.reset();
  });

  testWidgets('keeps the question available after a network error', (
    WidgetTester tester,
  ) async {
    guideApi.onSubmitAnswer = (questionId, answerId) async =>
        throw const SortingGuideApiException('Hors ligne.');
    await pumpGuide(tester);

    await tester.tap(option('$q1-a2'));
    await tester.pumpAndSettle();

    expect(notificationMessages(), <String>['Hors ligne.']);
    expect(guideApi.fetchCount, 1);
    expect(stateOf(tester, '$q1-a2'), AnswerOptionState.idle);
    notifications.reset();
  });

  testWidgets('back button returns to the previous page or home', (
    WidgetTester tester,
  ) async {
    final GoRouter router = await pumpGuide(tester);

    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(find.text('Accueil'), findsOneWidget);

    router.push(AppRoutes.sortingGuide);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(find.text('Accueil'), findsOneWidget);
  });

  for (final Size viewport in <Size>[
    const Size(393, 852),
    const Size(320, 568),
  ]) {
    testWidgets(
      'renders a long history at ${viewport.width.toInt()}x${viewport.height.toInt()} without overflow',
      (WidgetTester tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = viewport;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        guideApi.onFetchState = (_) async => guideState(
          answered: <AnsweredQuestion>[
            for (int i = 1; i <= 8; i++) answeredQuestion(id: 'q$i', number: i),
          ],
          current: guideQuestion(id: 'q9', number: 9),
          remaining: 12,
        );
        await pumpGuide(tester);

        expect(tester.takeException(), isNull);
        // L'ecran defile jusqu'a la question du jour.
        expect(find.text('Conseil n°9'), findsOneWidget);
        expect(
          tester.getRect(option('q9-a3')).bottom,
          lessThanOrEqualTo(viewport.height),
        );
      },
    );
  }
}
