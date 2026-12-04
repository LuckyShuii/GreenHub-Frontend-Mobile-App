import 'package:flutter/material.dart';

import '../../../shared/theme/app_radii.dart';
import '../../../shared/theme/app_shadows.dart';
import '../theme/sorting_guide_colors.dart';
import '../theme/sorting_guide_sizes.dart';
import '../theme/sorting_guide_text_styles.dart';

/// Carte blanche « Conseil » : historique des reponses et messages d'etat.
class AdviceCardWidget extends StatelessWidget {
  const AdviceCardWidget({
    required this.title,
    required this.body,
    this.action,
    super.key,
  });

  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: SortingGuideColors.card,
        border: Border.all(color: SortingGuideColors.border),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        boxShadow: AppShadows.field,
      ),
      padding: EdgeInsets.only(
        top: SortingGuideSizes.cardTopInset,
        bottom: SortingGuideSizes.cardBottomInset,
        right: SortingGuideSizes.adviceEndInset,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: EdgeInsets.only(
              left: SortingGuideSizes.adviceTitleStartInset,
            ),
            child: Text(title, style: SortingGuideTextStyles.cardTitle),
          ),
          if (body.isNotEmpty) ...<Widget>[
            SizedBox(height: SortingGuideSizes.adviceTitleToBodyGap),
            Padding(
              padding: EdgeInsets.only(
                left: SortingGuideSizes.adviceBodyStartInset,
              ),
              child: Text(body, style: SortingGuideTextStyles.adviceBody),
            ),
          ],
          if (action != null) ...<Widget>[
            SizedBox(height: SortingGuideSizes.adviceTitleToBodyGap),
            Padding(
              padding: EdgeInsets.only(
                left: SortingGuideSizes.adviceBodyStartInset,
              ),
              child: action,
            ),
          ],
        ],
      ),
    );
  }
}
