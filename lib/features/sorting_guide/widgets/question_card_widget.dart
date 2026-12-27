import 'package:flutter/material.dart';

import '../../../shared/theme/app_radii.dart';
import '../../../shared/theme/app_shadows.dart';
import '../data/models/sorting_guide_models.dart';
import '../theme/sorting_guide_colors.dart';
import '../theme/sorting_guide_sizes.dart';
import '../theme/sorting_guide_text_styles.dart';
import 'answer_option_widget.dart';

class QuestionCardWidget extends StatelessWidget {
  const QuestionCardWidget({
    required this.question,
    this.selectedAnswerId,
    this.correctAnswerId,
    this.onAnswer,
    super.key,
  });

  final GuideQuestion question;
  final String? selectedAnswerId;

  /// Renseigne une fois la reponse corrigee : bascule les choix en vert/rouge.
  final String? correctAnswerId;
  final ValueChanged<GuideAnswer>? onAnswer;

  AnswerOptionState _stateOf(GuideAnswer answer) {
    if (correctAnswerId != null) {
      return answer.id == correctAnswerId
          ? AnswerOptionState.correct
          : AnswerOptionState.wrong;
    }
    return answer.id == selectedAnswerId
        ? AnswerOptionState.selected
        : AnswerOptionState.idle;
  }

  @override
  Widget build(BuildContext context) {
    final bool isLocked = correctAnswerId != null || selectedAnswerId != null;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: SortingGuideColors.card,
        border: Border.all(color: SortingGuideColors.border),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        boxShadow: AppShadows.field,
      ),
      padding: EdgeInsets.fromLTRB(
        SortingGuideSizes.questionCardStartInset,
        SortingGuideSizes.cardTopInset,
        SortingGuideSizes.questionCardEndInset,
        SortingGuideSizes.cardBottomInset,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: EdgeInsets.only(
              left: SortingGuideSizes.questionTitleStartInset,
            ),
            child: Text(
              'Conseil n°${question.number}',
              style: SortingGuideTextStyles.cardTitle,
            ),
          ),
          SizedBox(height: SortingGuideSizes.titleToQuestionGap),
          Padding(
            padding: EdgeInsets.only(
              left: SortingGuideSizes.questionTextStartInset,
            ),
            child: Text(
              question.question,
              style: SortingGuideTextStyles.question,
            ),
          ),
          SizedBox(height: SortingGuideSizes.questionToOptionsGap),
          for (
            int index = 0;
            index < question.answers.length;
            index++
          ) ...<Widget>[
            if (index > 0) SizedBox(height: SortingGuideSizes.optionGap),
            AnswerOptionWidget(
              key: ValueKey<String>('answer-${question.answers[index].id}'),
              body: question.answers[index].body,
              state: _stateOf(question.answers[index]),
              onTap: isLocked || onAnswer == null
                  ? null
                  : () => onAnswer!(question.answers[index]),
            ),
          ],
        ],
      ),
    );
  }
}
