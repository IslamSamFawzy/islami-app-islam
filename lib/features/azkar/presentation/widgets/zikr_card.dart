import 'package:flutter/material.dart';

import '../../../../core/gen/fonts.gen.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/azkar.dart';

/// One dhikr: its text on the app's gold card, the count, and under it, on
/// the dark panel, its virtue and where it is narrated.
class ZikrCard extends StatelessWidget {
  final Zikr zikr;

  /// The evening list also shows the book's evening wording.
  final bool showEveningNotes;

  const ZikrCard({super.key, required this.zikr, this.showEveningNotes = false});

  static const _radius = Radius.circular(20);

  @override
  Widget build(BuildContext context) {
    final hasFooter = zikr.virtue.isNotEmpty || zikr.references.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primaryColor.withValues(alpha: 0.9),
            borderRadius: hasFooter
                ? const BorderRadius.vertical(top: _radius)
                : const BorderRadius.all(_radius),
          ),
          child: _body(context),
        ),
        if (hasFooter) _ZikrFooter(zikr: zikr),
      ],
    );
  }

  Widget _body(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.bodyMedium!.copyWith(
      color: AppColors.titleTextColor,
      fontWeight: FontWeight.w400,
      height: 1.7,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ZikrText(zikr: zikr, style: theme.textTheme.bodyLarge!),
        if (zikr.instruction.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            zikr.instruction,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: small.copyWith(fontStyle: FontStyle.italic),
          ),
        ],
        for (final gloss in zikr.glosses)
          Text(
            '${gloss.word}: ${gloss.meaning}',
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: small,
          ),
        if (showEveningNotes)
          for (final note in zikr.eveningNotes)
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.backgroundColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                note,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: small.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
        const SizedBox(height: 10),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.backgroundColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'التكرار: ${toArabicDigits(zikr.count)}',
              style: const TextStyle(
                color: AppColors.primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A dhikr's text: the book's words in the app's font, and its Quran
/// passages in the Mushaf's (their text is the Mushaf's, and so are the ayah
/// markers it draws).
class ZikrText extends StatelessWidget {
  final Zikr zikr;
  final TextStyle style;

  const ZikrText({super.key, required this.zikr, required this.style});

  @override
  Widget build(BuildContext context) {
    final words = style.copyWith(color: AppColors.titleTextColor, height: 1.9);
    final quran = words.copyWith(
      fontFamily: FontFamily.uthmanicHafs,
      fontWeight: FontWeight.w400,
      fontSize: (style.fontSize ?? 16) * 1.3,
      height: 1.8,
    );
    return Text.rich(
      TextSpan(
        children: [
          for (final (i, part) in zikr.parts.indexed)
            TextSpan(
              // Each part on its line, as the book sets the suras apart.
              text: i == 0 ? part.text : '\n${part.text}',
              style: part.isQuran ? quran : words,
              semanticsLabel: part.text,
            ),
        ],
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.rtl,
    );
  }
}

/// The dark panel under a dhikr's card: its virtue, then its references.
class _ZikrFooter extends StatelessWidget {
  final Zikr zikr;

  const _ZikrFooter({required this.zikr});

  @override
  Widget build(BuildContext context) {
    final body = Theme.of(context).textTheme.bodyMedium!;
    final label = body.copyWith(color: AppColors.primaryColor);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.backgroundColor.withValues(alpha: 0.85),
        border: Border.all(
          color: AppColors.primaryColor.withValues(alpha: 0.9),
        ),
        borderRadius: const BorderRadius.vertical(bottom: ZikrCard._radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (zikr.virtue.isNotEmpty) ...[
            Text('فضله', textDirection: TextDirection.rtl, style: label),
            const SizedBox(height: 2),
            Text(
              zikr.virtue,
              textDirection: TextDirection.rtl,
              style: body.copyWith(
                color: AppColors.textColor,
                fontWeight: FontWeight.w400,
                height: 1.7,
              ),
            ),
            if (zikr.references.isNotEmpty) const SizedBox(height: 10),
          ],
          if (zikr.references.isNotEmpty) ...[
            Text('التخريج', textDirection: TextDirection.rtl, style: label),
            const SizedBox(height: 2),
            for (final ref in zikr.references)
              Text(
                ref,
                textDirection: TextDirection.rtl,
                style: body.copyWith(
                  color: AppColors.primaryColor.withValues(alpha: 0.75),
                  fontWeight: FontWeight.w400,
                  fontSize: 12.5,
                  height: 1.6,
                ),
              ),
          ],
        ],
      ),
    );
  }
}
