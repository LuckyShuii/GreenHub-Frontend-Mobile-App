import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../shared/theme/app_radii.dart';
import '../../../shared/theme/app_shadows.dart';
import '../theme/sorting_guide_colors.dart';
import '../theme/sorting_guide_sizes.dart';
import '../theme/sorting_guide_text_styles.dart';

class SortingGuideHeaderWidget extends StatelessWidget {
  const SortingGuideHeaderWidget({required this.onBack, super.key});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: SortingGuideSizes.headerButtonSize,
          height: SortingGuideSizes.headerButtonSize,
          decoration: BoxDecoration(
            color: SortingGuideColors.option,
            border: Border.all(color: SortingGuideColors.border),
            borderRadius: BorderRadius.circular(AppRadii.field),
            boxShadow: AppShadows.field,
          ),
          child: IconButton(
            tooltip: 'Retour',
            onPressed: onBack,
            icon: SvgPicture.asset(
              'assets/icons/back_chevron.svg',
              width: SortingGuideSizes.headerIconSize,
              height: SortingGuideSizes.headerIconSize,
              excludeFromSemantics: true,
            ),
          ),
        ),
        SizedBox(width: SortingGuideSizes.headerTitleGap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Semantics(
                header: true,
                child: Text(
                  'Guide de tri',
                  style: SortingGuideTextStyles.pageTitle,
                ),
              ),
              Text(
                'Apprendre à mieux trier!',
                style: SortingGuideTextStyles.pageSubtitle,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
