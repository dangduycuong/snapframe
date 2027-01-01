import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'cubit/frame_extractor_cubit.dart';
import 'screens/home_screen.dart';
import 'screens/permission_onboarding_screen.dart';
import 'services/permission_onboarding_service.dart';
import 'services/temp_cleanup_service.dart';
import 'services/tiktok_download_service.dart';
import 'services/video_frame_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  TempCleanupService.cleanupAllAppTempFiles();
  final onboarded = await PermissionOnboardingService.isCompleted();
  runApp(SnapFrameApp(showPermissionOnboarding: !onboarded));
}

class SnapFrameApp extends StatefulWidget {
  final bool showPermissionOnboarding;
  const SnapFrameApp({super.key, this.showPermissionOnboarding = false});

  @override
  State<SnapFrameApp> createState() => _SnapFrameAppState();
}

class _SnapFrameAppState extends State<SnapFrameApp> {
  late bool _needOnboarding = widget.showPermissionOnboarding;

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
        home: _needOnboarding
            ? PermissionOnboardingScreen(
                onFinished: () => setState(() => _needOnboarding = false),
              )
            : const HomeScreen(),
      ),
    );
  }
}
