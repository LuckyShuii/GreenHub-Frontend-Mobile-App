import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../shared/theme/app_radii.dart';
import '../../../shared/theme/app_shadows.dart';
import '../theme/sorting_guide_colors.dart';
import '../theme/sorting_guide_sizes.dart';
import '../theme/sorting_guide_text_styles.dart';
import '../utils/advice_text.dart';

enum AnswerOptionState { idle, selected, correct, wrong }

class AnswerOptionWidget extends StatelessWidget {
  const AnswerOptionWidget({
    required this.body,
    required this.state,
    this.onTap,
    super.key,
  });

  final String body;
  final AnswerOptionState state;
  final VoidCallback? onTap;

  Color get _accent => switch (state) {
    AnswerOptionState.correct => SortingGuideColors.correct,
    AnswerOptionState.wrong => SortingGuideColors.wrong,
    _ => SortingGuideColors.border,
  };

  bool get _isRevealed =>
      state == AnswerOptionState.correct || state == AnswerOptionState.wrong;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(AppRadii.field);
    return Semantics(
      button: onTap != null,
      selected: state == AnswerOptionState.selected,
      label: switch (state) {
        AnswerOptionState.correct => 'Bonne réponse',
        AnswerOptionState.wrong => 'Mauvaise réponse',
        _ => null,
      },
      child: Container(
        constraints: BoxConstraints(
          minHeight: SortingGuideSizes.optionMinHeight,
        ),
        decoration: BoxDecoration(
          color: SortingGuideColors.option,
          border: Border.all(
            color: _accent,
            width: SortingGuideSizes.borderWidth,
          ),
          borderRadius: radius,
          boxShadow: _accent == SortingGuideColors.border
              ? AppShadows.field
              : <BoxShadow>[
                  BoxShadow(
                    color: _accent,
                    offset: AppShadows.field.first.offset,
                  ),
                ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                SortingGuideSizes.optionStartInset,
                SortingGuideSizes.optionVerticalInset,
                SortingGuideSizes.optionEndInset,
                SortingGuideSizes.optionVerticalInset,
              ),
              child: Row(
                children: <Widget>[
                  _AnswerCheckbox(state: state),
                  SizedBox(width: SortingGuideSizes.optionIconGap),
                  Expanded(child: _label()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label() {
    // Une fois corrigee, la maquette affiche les choix sans mise en gras.
    if (_isRevealed) {
      return Text(stripEmphasis(body), style: SortingGuideTextStyles.answer);
    }
    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          for (final EmphasisSegment segment in parseEmphasis(body))
            TextSpan(
              text: segment.text,
              style: segment.isBold
                  ? SortingGuideTextStyles.answerEmphasis
                  : SortingGuideTextStyles.answer,
            ),
        ],
      ),
    );
  }
}

class _AnswerCheckbox extends StatelessWidget {
  const _AnswerCheckbox({required this.state});

  final AnswerOptionState state;

  @override
  Widget build(BuildContext context) {
    final String asset = switch (state) {
      AnswerOptionState.idle => 'assets/icons/sorting_guide_checkbox.svg',
      AnswerOptionState.wrong =>
        'assets/icons/sorting_guide_checkbox_answered.svg',
      _ => 'assets/icons/sorting_guide_checkbox_checked.svg',
    };
    final double size = SortingGuideSizes.crossLineSize;
    return SizedBox.square(
      dimension: SortingGuideSizes.checkboxBoxSize,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          SvgPicture.asset(
            asset,
            width: SortingGuideSizes.checkboxSize,
            height: SortingGuideSizes.checkboxSize,
            excludeFromSemantics: true,
          ),
          if (state == AnswerOptionState.wrong) ...<Widget>[
            SvgPicture.asset(
              'assets/icons/sorting_guide_cross_line.svg',
              width: size,
              height: size,
              excludeFromSemantics: true,
            ),
            Transform.flip(
              flipX: true,
              child: SvgPicture.asset(
                'assets/icons/sorting_guide_cross_line.svg',
                width: size,
                height: size,
                excludeFromSemantics: true,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
