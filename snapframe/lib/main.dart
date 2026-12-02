import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:snapframe/services/tiktok_download_service.dart';

import 'cubit/frame_extractor_cubit.dart';
import 'screens/home_screen.dart';
import 'services/video_frame_service.dart';

void main() {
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
