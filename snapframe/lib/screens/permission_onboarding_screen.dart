import 'dart:io';
import 'package:material_ui/material_ui.dart';
import '../services/permission_onboarding_service.dart';

class PermissionOnboardingScreen extends StatefulWidget {
  final VoidCallback onFinished;
  const PermissionOnboardingScreen({super.key, required this.onFinished});

  @override
  State<PermissionOnboardingScreen> createState() => _PermissionOnboardingScreenState();
}

class _PermissionOnboardingScreenState extends State<PermissionOnboardingScreen> with WidgetsBindingObserver {
  bool _photoGranted = false;
  bool _screenGranted = false;
  bool _busyPhoto = false;
  bool _busyScreen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkInitial();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkInitial();
    }
  }

  Future<void> _checkInitial() async {
    final p = await PermissionOnboardingService.hasPhotoPermission();
    final s = await PermissionOnboardingService.hasScreenRecordPermission();
    if (!mounted) return;
    setState(() {
      _photoGranted = p;
      _screenGranted = s;
    });
  }

  Future<void> _grantPhoto() async {
    if (_busyPhoto) return;
    setState(() => _busyPhoto = true);
    final ok = await PermissionOnboardingService.requestPhotoPermission();
    if (!mounted) return;
    setState(() {
      _photoGranted = ok;
      _busyPhoto = false;
    });
  }

  Future<void> _grantScreen() async {
    if (_busyScreen) return;
    setState(() => _busyScreen = true);
    final ok = await PermissionOnboardingService.requestScreenRecordPermission();
    if (!mounted) return;
    setState(() {
      _screenGranted = ok;
      _busyScreen = false;
    });
  }

  Future<void> _completeAndContinue() async {
    await PermissionOnboardingService.markCompleted();
    if (!mounted) return;
    widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showScreenTile = Platform.isIOS || Platform.isAndroid;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  Icon(Icons.verified_user_outlined, size: 52, color: theme.colorScheme.primary),
                  const SizedBox(height: 16),
                  Text(
                    'Cấp quyền cho SnapFrame',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Để trải nghiệm tách khung hình và quay video từ web mượt mà nhất (kể cả khi mở toàn màn hình), ứng dụng cần các quyền sau:',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 24),
                  _PermissionTile(
                    icon: Icons.photo_library_outlined,
                    title: 'Thư viện ảnh (Photos)',
                    reason: 'Lưu các khung hình chất lượng cao và đoạn video đã cắt vào Album SnapFrame trên thiết bị.',
                    granted: _photoGranted,
                    busy: _busyPhoto,
                    onGrant: _grantPhoto,
                  ),
                  if (showScreenTile) ...[
                    const SizedBox(height: 14),
                    _PermissionTile(
                      icon: Icons.videocam_outlined,
                      title: Platform.isAndroid ? 'Ghi màn hình & Nút điều khiển nổi' : 'Ghi màn hình (Screen Recording)',
                      reason: Platform.isAndroid
                          ? 'Cho phép hiện nút điều khiển nổi (Tạm dừng / Dừng quay) đè lên video khi quay toàn màn hình. Khi bấm Quay sẽ hiện hộp thoại xác nhận ghi hình của Android.'
                          : 'Quay lại vùng phát video trên trình duyệt khi trang web chặn tải trực tiếp. Cấp sẵn ngay từ đầu giúp bạn bấm Quay mượt mà kể cả khi đang bật toàn màn hình.',
                      granted: _screenGranted,
                      busy: _busyScreen,
                      onGrant: _grantScreen,
                    ),
                  ],
                  const Spacer(),
                  FilledButton(
                    onPressed: _completeAndContinue,
                    style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                    child: const Text('Bắt đầu sử dụng SnapFrame'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String reason;
  final bool granted;
  final bool busy;
  final VoidCallback onGrant;

  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.reason,
    required this.granted,
    required this.busy,
    required this.onGrant,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 28, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(reason, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 10),
                  if (granted)
                    Row(
                      children: [
                        Icon(Icons.check_circle, size: 18, color: Colors.green.shade600),
                        const SizedBox(width: 6),
                        Text('Đã cấp quyền', style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.w600, fontSize: 13)),
                      ],
                    )
                  else
                    FilledButton.tonal(
                      onPressed: busy ? null : onGrant,
                      child: busy
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Cấp quyền ngay'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
