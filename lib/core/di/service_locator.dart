import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Azkar feature
import '../../features/azkar/data/datasources/azkar_local_data_source.dart';
import '../../features/azkar/data/repositories/azkar_repository_impl.dart';
import '../../features/azkar/domain/repositories/azkar_repository.dart';
import '../../features/azkar/domain/usecases/get_azkar.dart';
import '../../features/azkar/presentation/bloc/azkar_bloc.dart';
// Downloads feature
import '../../features/downloads/data/datasources/downloads_local_data_source.dart';
import '../../features/downloads/data/repositories/downloads_repository_impl.dart';
import '../../features/downloads/domain/repositories/downloads_repository.dart';
import '../../features/downloads/domain/usecases/delete_download.dart';
import '../../features/downloads/domain/usecases/delete_reciter_downloads.dart';
import '../../features/downloads/domain/usecases/find_downloaded_file.dart';
import '../../features/downloads/domain/usecases/get_downloads.dart';
import '../../features/downloads/domain/usecases/reconcile_downloads.dart';
import '../../features/downloads/domain/usecases/save_download.dart';
import '../../features/downloads/presentation/bloc/downloads_bloc.dart';
// Hadith feature
import '../../features/hadith/data/datasources/hadith_local_data_source.dart';
import '../../features/hadith/data/repositories/hadith_repository_impl.dart';
import '../../features/hadith/domain/repositories/hadith_repository.dart';
import '../../features/hadith/domain/usecases/get_all_hadiths.dart';
import '../../features/hadith/presentation/bloc/hadith_bloc.dart';
// Onboarding (shared by Intro and Splash)
import '../../features/onboarding/data/repositories/onboarding_repository_impl.dart';
import '../../features/onboarding/domain/repositories/onboarding_repository.dart';
// Prayer guide feature
import '../../features/prayer_guide/data/datasources/prayer_guide_local_data_source.dart';
import '../../features/prayer_guide/data/repositories/prayer_guide_repository_impl.dart';
import '../../features/prayer_guide/domain/repositories/prayer_guide_repository.dart';
import '../../features/prayer_guide/domain/usecases/get_prayer_guide.dart';
import '../../features/prayer_guide/presentation/cubit/prayer_guide_cubit.dart';
// Qibla feature
import '../../features/qibla/data/repositories/last_location_repository_impl.dart';
import '../../features/qibla/domain/repositories/last_location_repository.dart';
import '../../features/qibla/presentation/cubit/qibla_cubit.dart';
// Quran feature
import '../../features/quran/data/datasources/mushaf_local_data_source.dart';
import '../../features/quran/data/datasources/quran_local_data_source.dart';
import '../../features/quran/data/repositories/mushaf_repository_impl.dart';
import '../../features/quran/data/repositories/quran_repository_impl.dart';
import '../../features/quran/domain/repositories/mushaf_repository.dart';
import '../../features/quran/domain/repositories/quran_repository.dart';
import '../../features/quran/domain/services/sura_search_filter.dart';
import '../../features/quran/domain/usecases/add_recent_sura.dart';
import '../../features/quran/domain/usecases/get_all_suras.dart';
import '../../features/quran/domain/usecases/get_ayah.dart';
import '../../features/quran/domain/usecases/get_ayah_text.dart';
import '../../features/quran/domain/usecases/get_juz_start.dart';
import '../../features/quran/domain/usecases/get_mushaf_page.dart';
import '../../features/quran/domain/usecases/get_page_for_ayah.dart';
import '../../features/quran/domain/usecases/get_recent_suras.dart';
import '../../features/quran/domain/usecases/get_reading_progress.dart';
import '../../features/quran/domain/usecases/get_sura_info.dart';
import '../../features/quran/domain/usecases/save_reading_progress.dart';
import '../../features/quran/presentation/bloc/mushaf/mushaf_reader_bloc.dart';
import '../../features/quran/presentation/bloc/quran_bloc.dart';
// Radio feature
import '../../features/radio/data/datasources/radio_local_data_source.dart';
import '../../features/radio/data/datasources/radio_remote_data_source.dart';
import '../../features/radio/data/repositories/radio_repository_impl.dart';
import '../../features/radio/domain/repositories/radio_repository.dart';
import '../../features/radio/domain/usecases/get_radios.dart';
import '../../features/radio/domain/usecases/get_reciters.dart';
import '../../features/radio/presentation/bloc/radio_bloc.dart';
// Time feature
import '../../features/time/data/datasources/prayer_local_data_source.dart';
import '../../features/time/data/repositories/adhan_settings_repository_impl.dart';
import '../../features/time/data/services/adhan_playback_gate.dart';
import '../../features/time/data/services/method_channel_adhan_scheduler.dart';
import '../../features/time/data/services/plugin_notification_permission.dart';
import '../../features/time/domain/repositories/adhan_settings_repository.dart';
import '../../features/time/data/datasources/prayer_remote_data_source.dart';
import '../../features/time/data/repositories/prayer_repository_impl.dart';
import '../../features/time/domain/repositories/prayer_repository.dart';
import '../../features/time/domain/services/adhan_prayer_policy.dart';
import '../../features/time/domain/services/adhan_scheduler.dart';
import '../../features/time/domain/services/notification_permission.dart';
import '../../features/time/domain/services/next_prayer_calculator.dart';
import '../../features/time/domain/usecases/ensure_adhan_permitted.dart';
import '../../features/time/domain/usecases/get_adhan_settings.dart';
import '../../features/time/domain/usecases/get_prayer_times.dart';
import '../../features/time/domain/usecases/get_upcoming_prayer_days.dart';
import '../../features/time/domain/usecases/prefetch_next_month.dart';
import '../../features/time/domain/usecases/save_adhan_settings.dart';
import '../../features/time/domain/usecases/watch_adhan_settings.dart';
import '../../features/time/presentation/bloc/time_bloc.dart';
import '../../features/time/presentation/cubit/adhan_settings_cubit.dart';
import '../cache/cache_manager.dart';
import '../cache/json_store.dart';
import '../presentation/connectivity_cubit.dart';
import '../network/api_client.dart';
import '../services/audio_player_service.dart';
import '../services/background_audio.dart';
import '../services/compass_service.dart';
import '../services/connectivity_service.dart';
import '../services/declination_service.dart';
import '../services/last_played_store.dart';
import '../services/download_service.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';

/// Global service locator instance.
final GetIt sl = GetIt.instance;

/// Registers all dependencies. Call once in `main()` before `runApp`.
Future<void> init() async {
  // ---------------------------------------------------------------------------
  // External / core
  // ---------------------------------------------------------------------------
  final sharedPreferences = await SharedPreferences.getInstance();
  sl.registerLazySingleton<SharedPreferences>(() => sharedPreferences);

  // The one JSON client every remote data source talks through.
  sl.registerLazySingleton<ApiClient>(() => DioApiClient());

  // Offline cache (thin wrapper over SharedPreferences).
  sl.registerLazySingleton<CacheManager>(
    () => CacheManager(sharedPreferences: sl()),
  );

  // Plain JSON storage for state the app owns (e.g. the downloads index).
  sl.registerLazySingleton<JsonStore>(
    () => JsonStore(sharedPreferences: sl()),
  );

  sl.registerLazySingleton<OnboardingRepository>(
    () => OnboardingRepositoryImpl(sharedPreferences: sl()),
  );

  // Core services
  // One background player (media notification, lock screen, headset). It
  // yields to the adhan: nothing starts while the adhan sounds.
  sl.registerLazySingleton<PlaybackGate>(() => AdhanPlaybackGate());
  final audioPlayerService = await startBackgroundAudio(
    gate: sl(),
    lastPlayed: JsonLastPlayedStore(sl()),
  );
  sl.registerLazySingleton<AudioPlayerService>(() => audioPlayerService);
  sl.registerLazySingleton<LocationService>(() => GeolocatorLocationService());
  sl.registerLazySingleton<CompassService>(() => FlutterCompassService());
  sl.registerLazySingleton<DeclinationService>(
    () => MethodChannelDeclinationService(),
  );
  sl.registerLazySingleton<AdhanScheduler>(
    () => MethodChannelAdhanScheduler(),
  );
  sl.registerLazySingleton<ConnectivityService>(
    () => ConnectivityPlusService(),
  );

  // App-wide "are we online?", provided above the MaterialApp.
  sl.registerLazySingleton<ConnectivityCubit>(
    () => ConnectivityCubit(connectivityService: sl()),
  );
  sl.registerLazySingleton<DownloadService>(() => DownloadServiceImpl());

  // Set the plugin up now; the permission is asked for when the user turns
  // the adhan on, not on launch.
  final notificationService = LocalNotificationService();
  await notificationService.init();
  sl.registerLazySingleton<NotificationService>(() => notificationService);

  // ---------------------------------------------------------------------------
  // Quran feature
  // ---------------------------------------------------------------------------
  sl.registerLazySingleton<SuraSearchFilter>(() => DefaultSuraSearchFilter());

  // Bloc (factory: new instance each time it is requested)
  sl.registerFactory(
    () => QuranBloc(
      getAllSuras: sl(),
      getRecentSuras: sl(),
      addRecentSura: sl(),
      getReadingProgress: sl(),
      suraSearchFilter: sl(),
    ),
  );
  sl.registerFactory(
    () => MushafReaderBloc(
      getPage: sl(),
      getPageForAyah: sl(),
      getSuraInfo: sl(),
      getJuzStart: sl(),
      getReadingProgress: sl(),
      saveReadingProgress: sl(),
      addRecentSura: sl(),
    ),
  );

  // Use cases (singleton: created once, reused)
  sl.registerLazySingleton(() => GetAllSuras(sl()));
  sl.registerLazySingleton(() => GetRecentSuras(sl()));
  sl.registerLazySingleton(() => AddRecentSura(sl()));
  sl.registerLazySingleton(() => GetReadingProgress(sl()));
  sl.registerLazySingleton(() => SaveReadingProgress(sl()));
  sl.registerLazySingleton(() => GetPage(sl()));
  sl.registerLazySingleton(() => GetPageForAyah(sl()));
  sl.registerLazySingleton(() => GetAyah(sl()));
  sl.registerLazySingleton(() => GetSuraInfo(sl()));
  sl.registerLazySingleton(() => GetJuzStart(sl()));
  sl.registerLazySingleton(() => GetAyahText(sl()));

  // Repository
  sl.registerLazySingleton<QuranRepository>(
    () => QuranRepositoryImpl(localDataSource: sl()),
  );
  sl.registerLazySingleton<MushafRepository>(
    () => MushafRepositoryImpl(localDataSource: sl()),
  );

  // Data source
  sl.registerLazySingleton<QuranLocalDataSource>(
    () => QuranLocalDataSourceImpl(sharedPreferences: sl(), jsonStore: sl()),
  );
  sl.registerLazySingleton<MushafLocalDataSource>(
    () => MushafLocalDataSourceImpl(),
  );

  // ---------------------------------------------------------------------------
  // Hadith feature
  // ---------------------------------------------------------------------------
  sl.registerFactory(() => HadithBloc(getAllHadiths: sl()));

  sl.registerLazySingleton(() => GetAllHadiths(sl()));

  sl.registerLazySingleton<HadithRepository>(
    () => HadithRepositoryImpl(localDataSource: sl()),
  );

  sl.registerLazySingleton<HadithLocalDataSource>(
    () => HadithLocalDataSourceImpl(),
  );

  // ---------------------------------------------------------------------------
  // Time feature (prayer times + adhan)
  // ---------------------------------------------------------------------------
  sl.registerLazySingleton<AdhanPrayerPolicy>(() => DefaultAdhanPrayerPolicy());
  sl.registerLazySingleton<NextPrayerCalculator>(
    () => AdhanNextPrayerCalculator(),
  );

  sl.registerFactory(
    () => TimeBloc(
      getPrayerTimes: sl(),
      getUpcomingPrayerDays: sl(),
      prefetchNextMonth: sl(),
      adhanScheduler: sl(),
      adhanPrayerPolicy: sl(),
      nextPrayerCalculator: sl(),
      connectivityService: sl(),
      ensureAdhanPermitted: sl(),
      saveAdhanSettings: sl(),
      watchAdhanSettings: sl(),
    ),
  );

  sl.registerFactory(
    () => AdhanSettingsCubit(
      getAdhanSettings: sl(),
      saveAdhanSettings: sl(),
      ensureAdhanPermitted: sl(),
      adhanScheduler: sl(),
    ),
  );

  sl.registerLazySingleton(() => GetPrayerTimes(sl()));
  sl.registerLazySingleton(() => GetUpcomingPrayerDays(sl()));
  sl.registerLazySingleton(() => PrefetchNextMonth(sl()));
  sl.registerLazySingleton(() => GetAdhanSettings(sl()));
  sl.registerLazySingleton(() => SaveAdhanSettings(sl()));
  sl.registerLazySingleton(() => WatchAdhanSettings(sl()));
  sl.registerLazySingleton(
    () => EnsureAdhanPermitted(
      repository: sl(),
      notificationPermission: sl(),
    ),
  );

  sl.registerLazySingleton<NotificationPermission>(
    () => PluginNotificationPermission(),
  );

  // One instance: its watch() stream is how the prayer card and the settings
  // screen stay in step.
  sl.registerLazySingleton<AdhanSettingsRepository>(
    () => AdhanSettingsRepositoryImpl(jsonStore: sl()),
  );

  sl.registerLazySingleton<PrayerRepository>(
    () => PrayerRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
      locationService: sl(),
    ),
  );

  sl.registerLazySingleton<PrayerRemoteDataSource>(
    () => PrayerRemoteDataSourceImpl(apiClient: sl()),
  );

  sl.registerLazySingleton<PrayerLocalDataSource>(
    () => PrayerLocalDataSourceImpl(cacheManager: sl()),
  );

  // ---------------------------------------------------------------------------
  // Radio feature
  // ---------------------------------------------------------------------------
  sl.registerFactory(
    () => RadioBloc(
      getRadios: sl(),
      getReciters: sl(),
      audioPlayerService: sl(),
      connectivityService: sl(),
    ),
  );

  sl.registerLazySingleton(() => GetRadios(sl()));
  sl.registerLazySingleton(() => GetReciters(sl()));

  sl.registerLazySingleton<RadioRepository>(
    () => RadioRepositoryImpl(remoteDataSource: sl(), localDataSource: sl()),
  );

  sl.registerLazySingleton<RadioRemoteDataSource>(
    () => RadioRemoteDataSourceImpl(apiClient: sl()),
  );

  sl.registerLazySingleton<RadioLocalDataSource>(
    () => RadioLocalDataSourceImpl(cacheManager: sl()),
  );

  // ---------------------------------------------------------------------------
  // Azkar feature
  // ---------------------------------------------------------------------------
  sl.registerFactory(() => AzkarBloc(getAzkar: sl()));

  sl.registerLazySingleton(() => GetAzkar(sl()));

  sl.registerLazySingleton<AzkarRepository>(
    () => AzkarRepositoryImpl(localDataSource: sl()),
  );

  sl.registerLazySingleton<AzkarLocalDataSource>(
    () => AzkarLocalDataSourceImpl(),
  );

  // ---------------------------------------------------------------------------
  // Downloads feature (shared app-wide: one queue, one index)
  // ---------------------------------------------------------------------------
  sl.registerLazySingleton<DownloadsBloc>(
    () => DownloadsBloc(
      downloadService: sl(),
      getDownloads: sl(),
      reconcileDownloads: sl(),
      saveDownload: sl(),
      deleteDownload: sl(),
      deleteReciterDownloads: sl(),
    ),
  );

  sl.registerLazySingleton(() => GetDownloads(sl()));
  sl.registerLazySingleton(() => ReconcileDownloads(sl()));
  sl.registerLazySingleton(() => SaveDownload(sl()));
  sl.registerLazySingleton(() => DeleteDownload(sl()));
  sl.registerLazySingleton(() => DeleteReciterDownloads(sl()));
  sl.registerLazySingleton(() => FindDownloadedFile(sl()));

  sl.registerLazySingleton<DownloadsRepository>(
    () => DownloadsRepositoryImpl(
      localDataSource: sl(),
      downloadService: sl(),
    ),
  );

  sl.registerLazySingleton<DownloadsLocalDataSource>(
    () => DownloadsLocalDataSourceImpl(jsonStore: sl()),
  );

  // ---------------------------------------------------------------------------
  // Prayer guide feature
  // ---------------------------------------------------------------------------
  sl.registerFactory(() => PrayerGuideCubit(getPrayerGuide: sl()));

  sl.registerLazySingleton(() => GetPrayerGuide(sl()));

  sl.registerLazySingleton<PrayerGuideRepository>(
    () => PrayerGuideRepositoryImpl(localDataSource: sl()),
  );

  sl.registerLazySingleton<PrayerGuideLocalDataSource>(
    () => PrayerGuideLocalDataSourceImpl(),
  );

  // ---------------------------------------------------------------------------
  // Qibla feature (sensor + pure maths — no data source)
  // ---------------------------------------------------------------------------
  sl.registerFactory(
    () => QiblaCubit(
      locationService: sl(),
      compassService: sl(),
      declinationService: sl(),
      lastLocationRepository: sl(),
    ),
  );

  sl.registerLazySingleton<LastLocationRepository>(
    () => LastLocationRepositoryImpl(cacheManager: sl()),
  );
}
