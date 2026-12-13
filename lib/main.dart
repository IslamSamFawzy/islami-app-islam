import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/service_locator.dart' as di;
import 'core/presentation/connectivity_cubit.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_system_ui.dart';
import 'core/theme/theme_manager.dart';
import 'features/downloads/presentation/bloc/downloads_bloc.dart';
import 'features/splash/presentation/pages/splash_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Portrait, and behind the status and navigation bars on every version, not
  // only on the Android 15+ that forces it. Not awaited, and made again when
  // the app comes to the front: the media session may have started it with
  // no activity (see AppSystemUi.apply).
  AppSystemUi.apply();
  AppLifecycleListener(onResume: AppSystemUi.apply);

  // Initialize dependency injection (GetIt).
  await di.init();

  // Reconcile the downloads index against the filesystem once at startup.
  di.sl<DownloadsBloc>().add(const LoadDownloadsEvent());

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Above the app: one downloads bloc, so every screen (the reciter sura
    // list, the Downloads screen) sees one queue and one index, and one
    // connectivity cubit, so every screen reads the same "are we online?".
    return MultiBlocProvider(
      providers: [
        BlocProvider<DownloadsBloc>.value(value: di.sl<DownloadsBloc>()),
        BlocProvider<ConnectivityCubit>.value(
          value: di.sl<ConnectivityCubit>(),
        ),
      ],
      child: MaterialApp(
        theme: ThemeManager.darkTheme(),
        debugShowCheckedModeBanner: false,
        initialRoute: SplashView.routeName,
        routes: AppRoutes.routes,
        // One style for the whole app, so a screen without an AppBar (the
        // Quran tab) still gets light status-bar icons.
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: AppSystemUi.style,
          child: child!,
        ),
      ),
    );
  }
}
