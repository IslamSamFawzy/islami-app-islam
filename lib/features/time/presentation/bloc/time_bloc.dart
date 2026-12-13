import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/view_status.dart';
import '../../../../core/services/connectivity_service.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/adhan_settings.dart';
import '../../domain/entities/prayer_name.dart';
import '../../domain/entities/prayer_times.dart';
import '../../domain/services/adhan_prayer_policy.dart';
import '../../domain/services/adhan_scheduler.dart';
import '../../domain/services/next_prayer_calculator.dart';
import '../../domain/usecases/ensure_adhan_permitted.dart';
import '../../domain/usecases/get_prayer_times.dart';
import '../../domain/usecases/get_upcoming_prayer_days.dart';
import '../../domain/usecases/prefetch_next_month.dart';
import '../../domain/usecases/save_adhan_settings.dart';
import '../../domain/usecases/watch_adhan_settings.dart';

part 'time_event.dart';
part 'time_state.dart';

class TimeBloc extends Bloc<TimeEvent, TimeState> {
  final GetPrayerTimes getPrayerTimes;

  /// Every downloaded day, so the alarms carry each prayer's real instant
  /// rather than one clock time repeated daily.
  final GetUpcomingPrayerDays getUpcomingPrayerDays;
  final PrefetchNextMonth prefetchNextMonth;

  final AdhanScheduler adhanScheduler;
  final AdhanPrayerPolicy adhanPrayerPolicy;
  final NextPrayerCalculator nextPrayerCalculator;
  final ConnectivityService connectivityService;

  /// Settings the user can also change from the settings screen, so they are
  /// watched rather than read once.
  final EnsureAdhanPermitted ensureAdhanPermitted;
  final SaveAdhanSettings saveAdhanSettings;
  final WatchAdhanSettings watchAdhanSettings;

  /// Reads the current time; injectable so a test can sit at a month's end.
  final DateTime Function() clock;

  /// How close to the end of the month counts as "about to run out".
  static const int _prefetchWindowDays = 5;

  /// How often, at most, the downloaded days are read again while the next
  /// prayer is not known (offline after Isha on a month's last day).
  static const Duration _rereadDaysEvery = Duration(minutes: 15);

  /// Every downloaded day from now on: what the countdown and the alarms are
  /// worked out from. After Isha the next prayer is tomorrow's Fajr, which is
  /// only here, not in today's schedule.
  List<PrayerTimes> _days = const [];
  DateTime? _daysReadAt;

  Timer? _ticker;
  StreamSubscription<bool>? _connectivitySub;
  StreamSubscription<AdhanSettings>? _settingsSub;

  TimeBloc({
    required this.getPrayerTimes,
    required this.getUpcomingPrayerDays,
    required this.prefetchNextMonth,
    required this.adhanScheduler,
    required this.adhanPrayerPolicy,
    required this.nextPrayerCalculator,
    required this.connectivityService,
    required this.ensureAdhanPermitted,
    required this.saveAdhanSettings,
    required this.watchAdhanSettings,
    this.clock = DateTime.now,
  }) : super(TimeState(settings: AdhanSettings.defaults)) {
    on<LoadPrayerTimesEvent>(_onLoad);
    on<_TickEvent>(_onTick);
    on<ToggleAdhanEvent>(_onToggleAdhan);
    on<_SettingsChangedEvent>(_onSettingsChanged);
    on<_ConnectivityChangedEvent>(_onConnectivityChanged);

    _connectivitySub = connectivityService.onConnectivityChanged.listen((
      online,
    ) {
      if (!isClosed) add(_ConnectivityChangedEvent(online));
    });

    _settingsSub = watchAdhanSettings(const NoParams()).listen((settings) {
      if (!isClosed) add(_SettingsChangedEvent(settings));
    });
  }

  Future<void> _onLoad(
    LoadPrayerTimesEvent event,
    Emitter<TimeState> emit,
  ) async {
    emit(state.copyWith(status: ViewStatus.loading));

    // Opening the tab is where the adhan permission is asked for, if the user
    // has adhans on and has not been asked yet. A refusal turns them off.
    final settings = await ensureAdhanPermitted(const NoParams());
    emit(
      state.copyWith(
        settings: settings.getOrElse(() => state.settings),
      ),
    );

    final result = await getPrayerTimes(const NoParams());
    await result.fold(
      (failure) async => emit(
        state.copyWith(
          status: ViewStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (cached) async {
        final times = cached.data;
        await _readDays();
        await _syncAdhans(state.settings, reread: false);
        final next = _nextPrayer(times);
        emit(
          state
              .copyWith(
                status: ViewStatus.success,
                prayerTimes: times,
                isFromCache: cached.fromCache,
              )
              .withNextPrayer(next.name, next.countdown),
        );
        _startTicker();
      },
    );
  }

  Future<void> _onConnectivityChanged(
    _ConnectivityChangedEvent event,
    Emitter<TimeState> emit,
  ) async {
    // The offline strip is driven by ConnectivityCubit. Back online after
    // failing to load (e.g. the month wasn't cached yet): retry. If we already
    // have a schedule, keep it — the month is still valid.
    if (event.online && state.status == ViewStatus.failure) {
      add(const LoadPrayerTimesEvent());
    }
  }

  Future<void> _onTick(_TickEvent event, Emitter<TimeState> emit) async {
    final times = state.prayerTimes;
    if (times == null) return;

    var next = _nextPrayer(times);
    // Past the last known prayer: tomorrow may have arrived in the cache
    // since (the month was prefetched, or the app came back online).
    final readAt = _daysReadAt;
    if (next.countdown == null &&
        (readAt == null || clock().difference(readAt) >= _rereadDaysEvery)) {
      await _readDays();
      next = _nextPrayer(times);
    }
    emit(state.withNextPrayer(next.name, next.countdown));
  }

  /// The volume icon on the prayer card: the master switch, and nothing else.
  ///
  /// Saving is all this does — the settings stream brings the change back
  /// through [_onSettingsChanged], which is the one place alarms are armed.
  Future<void> _onToggleAdhan(
    ToggleAdhanEvent event,
    Emitter<TimeState> emit,
  ) async {
    final turningOn = !state.settings.enabled;
    await saveAdhanSettings(state.settings.copyWith(enabled: turningOn));
    if (turningOn) await ensureAdhanPermitted(const NoParams());
  }

  Future<void> _onSettingsChanged(
    _SettingsChangedEvent event,
    Emitter<TimeState> emit,
  ) async {
    final wasEnabled = state.settings.enabled;
    emit(state.copyWith(settings: event.settings));

    await _syncAdhans(event.settings);
    // Switching the adhan off must also silence one that is playing.
    if (wasEnabled && !event.settings.enabled) {
      await adhanScheduler.stopNow();
    }
  }

  /// What the 30-second ticker does, for a test that moves [clock] instead
  /// of waiting.
  @visibleForTesting
  void tick() => add(const _TickEvent());

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!isClosed) add(const _TickEvent());
    });
  }

  /// The next prayer's name and how long until it — the pair both the first
  /// load and every tick put on screen.
  ///
  /// It is looked for across every downloaded day, so after Isha it is
  /// tomorrow's Fajr, also on a month's last day once next month is cached.
  /// When tomorrow is not downloaded (offline, next month never fetched), the
  /// next prayer is still Fajr, but its time is unknown: no countdown rather
  /// than a made-up one.
  ({String name, Duration? countdown}) _nextPrayer(PrayerTimes today) {
    final now = clock();
    final next = nextPrayerCalculator.findNext([today, ..._days], now);
    if (next == null) return (name: PrayerName.fajr.label, countdown: null);
    return (name: next.name, countdown: next.time.difference(now));
  }

  /// Reads the downloaded days again, fetching next month first when this
  /// one is about to run out and there is a connection.
  Future<void> _readDays() async {
    await _prefetchIfMonthIsEnding();
    final result = await getUpcomingPrayerDays(const NoParams());
    _days = result.getOrElse(() => _days);
    _daysReadAt = clock();
  }

  /// Arms the native adhan alarms for the prayers [settings] asks for, or
  /// clears them when the master switch is off.
  ///
  /// Every downloaded day is sent, so the device keeps firing at the right
  /// minute for weeks without the app being opened. With nothing downloaded
  /// yet there is nothing to arm, and the alarms already set keep running.
  ///
  /// [reread] is false only when the days were just read.
  Future<void> _syncAdhans(AdhanSettings settings, {bool reread = true}) async {
    if (!settings.enabled) {
      await adhanScheduler.cancel();
      return;
    }

    if (reread) await _readDays();
    final days = _days;
    // Nothing downloaded yet (first run offline): the alarms already set are
    // the best guess there is, so leave them be.
    if (days.isEmpty) return;

    // An empty result here means something else: every prayer is switched off,
    // which has to clear the alarms rather than leave the old set armed.
    await adhanScheduler.schedule(
      adhanPrayerPolicy.schedulesFor(days, settings),
    );
  }

  /// Near the end of the month the cached days are about to run out, so fetch
  /// the next one while there is a connection.
  Future<void> _prefetchIfMonthIsEnding() async {
    final now = clock();
    final daysLeft = DateTime(now.year, now.month + 1, 0).day - now.day;
    if (daysLeft > _prefetchWindowDays) return;
    if (!await connectivityService.isConnected) return;

    await prefetchNextMonth(const NoParams());
  }

  @override
  Future<void> close() {
    _ticker?.cancel();
    _connectivitySub?.cancel();
    _settingsSub?.cancel();
    return super.close();
  }
}
