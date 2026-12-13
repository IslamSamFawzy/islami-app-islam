import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/gen/assets.gen.dart';
import '../../../../core/widgets/app_background.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../domain/entities/azkar.dart';
import '../bloc/azkar_bloc.dart';
import '../widgets/azkar_preface.dart';
import '../widgets/zikr_card.dart';

class AzkarView extends StatelessWidget {
  static const String routeName = '/azkar';

  const AzkarView({super.key});

  @override
  Widget build(BuildContext context) {
    final type = ModalRoute.of(context)!.settings.arguments as AzkarType;
    return BlocProvider(
      create: (_) => sl<AzkarBloc>()..add(LoadAzkarEvent(type)),
      child: _AzkarViewBody(type: type),
    );
  }
}

class _AzkarViewBody extends StatelessWidget {
  final AzkarType type;

  const _AzkarViewBody({required this.type});

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      image: Assets.images.timeBackground,
      // The list draws its own padding; a bottom inset would change it.
      safeArea: false,
      titleWidget: BlocBuilder<AzkarBloc, AzkarState>(
        builder: (context, state) => Text(state.collection?.title ?? 'Azkar'),
      ),
      child: BlocBuilder<AzkarBloc, AzkarState>(
        builder: (context, state) {
          if (state.status.isBusy) return const LoadingView();
          if (state.status.isFailure || state.collection == null) {
            return ErrorView(message: state.errorMessage);
          }

          final collection = state.collection!;
          final azkar = collection.azkar;
          final preface = collection.preface;
          final source = collection.source;
          // The preface, then the azkar, then where they come from.
          final before = preface == null ? 0 : 1;
          return ListView.separated(
            // The list scrolls under the navigation bar but ends above it.
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              16 + MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: before + azkar.length + (source == null ? 0 : 1),
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              if (index < before) return AzkarPrefaceCard(preface: preface!);
              final i = index - before;
              if (i == azkar.length) return AzkarSourceNote(source: source!);
              return ZikrCard(
                zikr: azkar[i],
                showEveningNotes: type == AzkarType.evening,
              );
            },
          );
        },
      ),
    );
  }
}
