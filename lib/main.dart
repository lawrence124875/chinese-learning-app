import 'dart:ui' show PlatformDispatcher;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'audio_handler.dart';
import 'content.dart';
import 'player.dart';
import 'settings.dart';
import 'ui/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final handler = await AudioService.init(
    builder: CruiseAudioHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.lclab.chineseaudio.playback',
      androidNotificationChannelName: 'Playback',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );
  final settings = Settings();
  await settings.load(PlatformDispatcher.instance.locale.toLanguageTag());
  final player = Player(settings, handler);
  await player.init();
  final manifest = await ContentRepository().loadManifest();
  runApp(CruiseApp(settings: settings, player: player, manifest: manifest));
}

class CruiseApp extends StatelessWidget {
  const CruiseApp({
    super.key,
    required this.settings,
    required this.player,
    required this.manifest,
  });

  final Settings settings;
  final Player player;
  final ContentManifest manifest;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chinese Audio Cruise',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFFB23A3A), useMaterial3: true),
      darkTheme: ThemeData(
        colorSchemeSeed: const Color(0xFFB23A3A),
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'),
        Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
        Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
        Locale('zh'),
        Locale('ja'), Locale('ko'), Locale('vi'), Locale('id'), Locale('es'),
        Locale('pt'), Locale('th'), Locale('ar'), Locale('fr'), Locale('it'),
        Locale('de'), Locale('tr'), Locale('pl'),
      ],
      home: HomeScreen(settings: settings, player: player, manifest: manifest),
    );
  }
}
