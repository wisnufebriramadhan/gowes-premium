import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/splash_screen.dart';
import 'services/ride_media_handler.dart';
import 'services/ride_repository.dart';
import 'services/settings_controller.dart';
import 'services/storage_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await StorageService.create();
  final settings = SettingsController(storage);
  final repository = RideRepository(storage);
  final mediaHandler = await AudioService.init(
    builder: RideMediaHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'id.gowes.gowes_premium.ride',
      androidNotificationChannelName: 'Rekaman gowes',
      androidNotificationChannelDescription:
          'Status rekaman perjalanan gowes',
      androidNotificationIcon: 'mipmap/ic_launcher',
      androidShowNotificationBadge: false,
      androidNotificationClickStartsActivity: true,
      androidStopForegroundOnPause: false,
      notificationColor: Color(0xFFCBF73F),
    ),
  );

  runApp(
    MultiProvider(
      providers: [
        Provider<StorageService>.value(value: storage),
        ChangeNotifierProvider<SettingsController>.value(value: settings),
        ChangeNotifierProvider<RideRepository>.value(value: repository),
        Provider<RideMediaHandler>.value(value: mediaHandler),
      ],
      child: const GowesApp(),
    ),
  );
}

class GowesApp extends StatelessWidget {
  const GowesApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    return MaterialApp(
      title: 'Gowes Premium',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.themeMode,
      home: const SplashGate(),
    );
  }
}
