import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The credit Hisn al-Muslim asks for, shown wherever the app shows its azkar.
///
/// The book's rights page (printed page 2) allows printing and distributing it
/// free of charge, with nothing removed, added or changed, "بشرط أن يكتب على
/// الغلاف الخارجي «وقف لله تعالى»" (tool/azkar_source/SOURCE.md). This is
/// that label, with the book, its author and the edition the text is from.
///
/// It lives in core so the azkar screens and the About screen can both show
/// it without one feature reaching into the other.
class WaqfCredit extends StatelessWidget {
  /// The label the book asks for, word for word.
  static const String waqf = 'وقف لله تعالى';

  static const String credit =
      'الأذكار من كتاب حصن المسلم من أذكار الكتاب والسنة — '
      'سعيد بن علي بن وهف القحطاني';

  /// The edition, as SOURCE.md records it.
  static const String edition =
      'الناشر: مطبعة سفير، الرياض. توزيع: مؤسسة الجريسي للتوزيع والإعلان، '
      'الرياض.';

  /// Anything to add under the edition: the azkar screens name the chapter.
  final String? detail;

  /// Lines aligned to the middle (the end of a list) or to the start (a
  /// credits page).
  final bool centered;

  const WaqfCredit({super.key, this.detail, this.centered = true});

  @override
  Widget build(BuildContext context) {
    final body = Theme.of(context).textTheme.bodyMedium!;
    final align = centered ? TextAlign.center : TextAlign.start;
    final small = body.copyWith(
      color: AppColors.primaryColor.withValues(alpha: 0.75),
      fontWeight: FontWeight.w400,
      fontSize: 12,
      height: 1.6,
    );
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: centered
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          // A gold label, as the book prints it on a dark one.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primaryColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              waqf,
              style: body.copyWith(
                color: AppColors.titleTextColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            credit,
            textAlign: align,
            style: body.copyWith(
              color: AppColors.primaryColor,
              fontWeight: FontWeight.w500,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 4),
          Text(edition, textAlign: align, style: small),
          if (detail != null) Text(detail!, textAlign: align, style: small),
        ],
      ),
    );
  }
}
