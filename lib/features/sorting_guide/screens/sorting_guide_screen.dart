import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../shared/services/app_notification_service.dart';
import '../../../shared/utils/no_overscroll_scroll_behavior.dart';
import '../../../shared/widgets/app_notification_host_widget.dart';
import '../../auth/data/auth_api_service.dart';
import '../../auth/data/auth_session.dart';
import '../../auth/widgets/auth_primary_button_widget.dart';
import '../data/models/sorting_guide_models.dart';
import '../data/sorting_guide_api_service.dart';
import '../theme/sorting_guide_colors.dart';
import '../theme/sorting_guide_sizes.dart';
import '../theme/sorting_guide_text_styles.dart';
import '../utils/advice_text.dart';
import '../widgets/advice_card_widget.dart';
import '../widgets/question_card_widget.dart';
import '../widgets/sorting_guide_header_widget.dart';

class SortingGuideScreen extends StatefulWidget {
  const SortingGuideScreen({
    required this.authSession,
    this.apiService,
    this.revealDuration = const Duration(milliseconds: 2500),
    super.key,
  });

  final AuthSession authSession;
  final SortingGuideApiService? apiService;

  /// Temps pendant lequel la correction (vert/rouge) reste visible avant le conseil.
  final Duration revealDuration;

  @override
  State<SortingGuideScreen> createState() => _SortingGuideScreenState();
}

class _RevealedQuestion {
  const _RevealedQuestion(this.question, this.result);

  final GuideQuestion question;
  final AnswerResult result;
}

class _SortingGuideScreenState extends State<SortingGuideScreen> {
  late final SortingGuideApiService _api =
      widget.apiService ?? SortingGuideApiService();
  final ScrollController _scrollController = ScrollController();

  SortingGuideState? _state;
  String? _loadError;
  String? _pendingAnswerId;
  _RevealedQuestion? _revealed;
  Timer? _revealTimer;

  @override
  void initState() {
    super.initState();
    _load(scrollToEnd: true);
  }

  @override
  void dispose() {
    _revealTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _load({bool scrollToEnd = false}) async {
    setState(() => _loadError = null);
    try {
      final SortingGuideState state = await widget.authSession.authorizedCall(
        _api.fetchState,
      );
      if (!mounted) {
        return;
      }
      setState(() => _state = state);
      if (scrollToEnd) {
        _scrollToEnd();
      }
    } on AuthApiException catch (error) {
      if (mounted) {
        setState(() => _loadError = error.message);
      }
    }
  }

  Future<void> _answer(GuideQuestion question, GuideAnswer answer) async {
    if (_pendingAnswerId != null || _revealed != null) {
      return;
    }
    final AppNotificationService notifications = AppNotificationHost.of(
      context,
    );
    setState(() => _pendingAnswerId = answer.id);
    try {
      final AnswerResult result = await widget.authSession.authorizedCall(
        (String accessToken) => _api.submitAnswer(
          accessToken,
          questionId: question.id,
          answerId: answer.id,
        ),
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _pendingAnswerId = null;
        _revealed = _RevealedQuestion(question, result);
      });
      if (result.isCorrect) {
        notifications.showSuccess(
          result.pointsAwarded > 0
              ? 'Bravo, bonne réponse ! +${result.pointsAwarded} XP'
              : 'Bravo, bonne réponse !',
        );
      } else {
        notifications.showError("Raté ! Ce n'était pas la bonne réponse.");
      }
      _revealTimer = Timer(widget.revealDuration, () {
        if (!mounted) {
          return;
        }
        setState(() {
          _state = result.state;
          _revealed = null;
        });
        _scrollToEnd();
      });
    } on AuthApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _pendingAnswerId = null);
      notifications.showError(error.message);
      if (error.statusCode == 409 || error.statusCode == 429) {
        await _load(scrollToEnd: true);
      }
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  Future<void> _openProfile() async {
    await context.push<void>(AppRoutes.profile);
    if (mounted) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SortingGuideColors.background,
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.only(top: SortingGuideSizes.pageTopInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: SortingGuideSizes.pageInset,
                ),
                child: SortingGuideHeaderWidget(onBack: _goBack),
              ),
              SizedBox(height: SortingGuideSizes.headerBottomGap),
              Expanded(child: _content()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content() {
    final SortingGuideState? state = _state;
    if (state == null) {
      if (_loadError == null) {
        return const Center(child: CircularProgressIndicator());
      }
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: SortingGuideSizes.pageInset),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              _loadError!,
              textAlign: TextAlign.center,
              style: SortingGuideTextStyles.question,
            ),
            SizedBox(height: SortingGuideSizes.cardGap),
            AuthPrimaryButtonWidget(
              label: 'Réessayer',
              onPressed: () => _load(scrollToEnd: true),
            ),
          ],
        ),
      );
    }

    final List<Widget> cards = <Widget>[
      for (final AnsweredQuestion answered in state.answered)
        _adviceCard(answered),
      _bottomCard(state),
    ];
    return ScrollConfiguration(
      behavior: const NoOverscrollScrollBehavior(),
      child: ListView.separated(
        controller: _scrollController,
        padding: EdgeInsets.fromLTRB(
          SortingGuideSizes.pageInset,
          0,
          SortingGuideSizes.pageInset,
          SortingGuideSizes.pageBottomInset +
              MediaQuery.paddingOf(context).bottom,
        ),
        itemCount: cards.length,
        separatorBuilder: (context, index) =>
            SizedBox(height: SortingGuideSizes.cardGap),
        itemBuilder: (context, index) => cards[index],
      ),
    );
  }

  Widget _adviceCard(AnsweredQuestion answered) {
    final AdviceText advice = AdviceText.fromComment(
      answered.number,
      answered.comment,
    );
    return AdviceCardWidget(
      key: ValueKey<String>('advice-${answered.id}'),
      title: advice.title,
      body: advice.body,
    );
  }

  Widget _bottomCard(SortingGuideState state) {
    final _RevealedQuestion? revealed = _revealed;
    if (revealed != null) {
      return QuestionCardWidget(
        key: ValueKey<String>('question-${revealed.question.id}'),
        question: revealed.question,
        correctAnswerId: revealed.result.correctAnswerId,
      );
    }
    final GuideQuestion? current = state.current;
    if (current != null) {
      return QuestionCardWidget(
        key: ValueKey<String>('question-${current.id}'),
        question: current,
        selectedAnswerId: _pendingAnswerId,
        onAnswer: (GuideAnswer answer) => _answer(current, answer),
      );
    }
    if (state.nextAvailableOn != null) {
      return AdviceCardWidget(
        key: const ValueKey<String>('come-back-tomorrow'),
        title: 'À demain !',
        body:
            'Vous avez répondu au conseil du jour. Revenez demain pour '
            'découvrir le conseil n°${state.answered.length + 1}.',
      );
    }
    if (state.answered.isNotEmpty) {
      return const AdviceCardWidget(
        key: ValueKey<String>('all-done'),
        title: 'Bravo !',
        body: 'Vous avez découvert tous les conseils de tri disponibles.',
      );
    }
    if (state.department == null) {
      return AdviceCardWidget(
        key: const ValueKey<String>('missing-postal-code'),
        title: 'Code postal manquant',
        body:
            'Renseignez votre code postal dans votre profil pour accéder aux '
            'conseils de tri de votre ville.',
        action: AuthPrimaryButtonWidget(
          label: 'Compléter mon profil',
          onPressed: _openProfile,
        ),
      );
    }
    return const AdviceCardWidget(
      key: ValueKey<String>('no-advice'),
      title: 'Bientôt disponible',
      body: "Aucun conseil n'est encore disponible pour votre département.",
    );
  }
}
