import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/azkar.dart';

/// The words the book opens the chapter with, and its note on them.
class AzkarPrefaceCard extends StatelessWidget {
  final AzkarPreface preface;

  const AzkarPrefaceCard({super.key, required this.preface});

  @override
  Widget build(BuildContext context) {
    final body = Theme.of(context).textTheme.bodyMedium!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.backgroundColor.withValues(alpha: 0.85),
        border: Border.all(color: AppColors.primaryColor),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            preface.text,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: Theme.of(context).textTheme.bodyLarge!.copyWith(
              color: AppColors.primaryColor,
              height: 1.9,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            preface.note,
            textDirection: TextDirection.rtl,
            style: body.copyWith(
              color: AppColors.textColor.withValues(alpha: 0.85),
              fontWeight: FontWeight.w400,
              height: 1.7,
            ),
          ),
        ],
      ),
    );
  }
}

/// The line crediting the book the azkar are taken from.
class AzkarSourceNote extends StatelessWidget {
  final AzkarSource source;

  const AzkarSourceNote({super.key, required this.source});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        'المصدر: ${source.book}، ${source.author}، ${source.chapter}. '
        '${source.edition}.',
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: Theme.of(context).textTheme.bodyMedium!.copyWith(
          color: AppColors.primaryColor.withValues(alpha: 0.75),
          fontWeight: FontWeight.w400,
          fontSize: 12,
          height: 1.6,
        ),
      ),
    );
  }
}
