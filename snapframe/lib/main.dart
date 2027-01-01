import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'cubit/frame_extractor_cubit.dart';
import 'screens/home_screen.dart';
import 'services/temp_cleanup_service.dart';
import 'services/tiktok_download_service.dart';
import 'services/video_frame_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  TempCleanupService.cleanupAllAppTempFiles();
  runApp(const SnapFrameApp());
}

class SnapFrameApp extends StatelessWidget {
  const SnapFrameApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          FrameExtractorCubit(VideoFrameService(), TikTokDownloadService()),
      child: MaterialApp(
        title: 'SnapFrame',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.system,
        theme: ThemeData(colorSchemeSeed: Colors.blueGrey, useMaterial3: true),
        darkTheme: ThemeData(
          colorSchemeSeed: Colors.blueGrey,
          brightness: Brightness.dark,
          useMaterial3: true,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
