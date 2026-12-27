import 'package:flutter/material.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_text_styles.dart';

class SortingGuideTextStyles {
  static final TextStyle _title = TextStyle(
    color: AppColors.o900,
    fontFamily: AppTextStyles.titleFontFamily,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );

  static const TextStyle _body = TextStyle(
    color: AppColors.o500,
    fontFamily: 'HomeNunito',
    fontWeight: FontWeight.w700,
    fontVariations: <FontVariation>[FontVariation('wght', 700)],
    height: 1.36,
  );

  static final TextStyle pageTitle = _title.copyWith(fontSize: 28);

  static final TextStyle pageSubtitle = _body.copyWith(fontSize: 16);

  static final TextStyle cardTitle = _title.copyWith(fontSize: 20);

  static final TextStyle question = _body.copyWith(fontSize: 16);

  static final TextStyle adviceBody = _body.copyWith(fontSize: 16);

  static final TextStyle answer = _body.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    fontVariations: const <FontVariation>[FontVariation('wght', 600)],
  );

  static final TextStyle answerEmphasis = answer.copyWith(
    fontWeight: FontWeight.w700,
    fontVariations: const <FontVariation>[FontVariation('wght', 700)],
  );

  const SortingGuideTextStyles._();
}
