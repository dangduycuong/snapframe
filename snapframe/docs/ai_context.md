# SnapFrame — Tài liệu Kiến trúc Hệ thống (AI Context)

## 1. Tổng quan & Công nghệ cốt lõi
- **Mục tiêu**: Ứng dụng trích xuất khung hình (frame) chất lượng cao từ video cục bộ, liên kết TikTok/mạng xã hội và trình duyệt web tích hợp trên **iOS/iPadOS & Android**.
- **Framework & Quản lý trạng thái**: Flutter + `flutter_bloc` (`FrameExtractorCubit`), `material_ui`.
- **Native Bridge**: `MethodChannel('com.snapframe/screen_recorder')` kết nối với `SnapFrameRecorder` (`ios/Runner/AppDelegate.swift`) trên iOS và `MainActivity` + `ScreenRecordService` (`android/app/src/main/kotlin/com/example/snapframe/`) trên Android.

## 2. Cấu trúc thư mục chính
- `lib/main.dart`: Khởi tạo dọn dẹp file tạm (`TempCleanupService`), kiểm tra cờ hoàn tất xin quyền lần đầu (`PermissionOnboardingService`) để điều hướng giữa `PermissionOnboardingScreen` và `HomeScreen`.
- `lib/screens/permission_onboarding_screen.dart` & `lib/services/permission_onboarding_service.dart`: Màn hình xin cấp quyền Thư viện ảnh + Ghi màn hình (`RPScreenRecorder` trên iOS; `SYSTEM_ALERT_WINDOW` / `MediaProjection` trên Android).
- `lib/screens/home_screen.dart`: Màn hình chính quản lý chọn video, cắt khoảng thời gian (`trim`), trích xuất và xem trước/lưu hàng loạt khung hình.
- `lib/screens/web_video_sniffer_screen.dart`: Trình duyệt `InAppWebView` bắt link video trực tiếp, tối ưu không gian hiển thị (gỡ hàng chip thừa) và tích hợp quay màn hình.
- `lib/screens/widgets/in_app_floating_pill.dart`: Viên thuốc điều khiển nổi phía trên màn hình Android chứa nút `[⏸/▶ 00:00]` và `[■ Xong]` cân đối cùng kích thước (`height: 32`, `minWidth: 82`) kèm nút `[Bắt video / Bắt (N)]` cùng hàng.
- `lib/screens/widgets/video_record_bar.dart`: Nút `VideoRecordButton` ở thanh dưới cùng — chỉ đảm nhiệm **Bắt đầu quay** và tự động vô hiệu hóa (`disabled`) khi đang khởi tạo hoặc đang ghi để chống gọi chồng chéo.
- `lib/screens/widgets/fullscreen_video_trim_dialog.dart`: Hộp thoại `Dialog.fullscreen` nền đen tuyền (`Colors.black`) giúp soi từng khung hình chi tiết và chọn mốc `Đầu` / `Cuối`.
- `lib/services/screen_recorder_service.dart`: Lớp giao tiếp Dart <-> iOS/Android Native cho luồng bắt đầu, tạm dừng/tiếp tục (`togglePause`), dừng và xuất file video (`stopRecordingAndCrop`).
- `ios/Runner/AppDelegate.swift`:
  - `SnapFrameRecorder`: Dùng `RPScreenRecorder.startCapture` + `AVAssetWriter` ghi trực tiếp video/âm thanh, hỗ trợ **Tạm dừng / Tiếp tục (`togglePause`)** bằng cơ chế dịch mốc thời gian `CMSampleBuffer` (`pausedOffset`), sau đó dùng `AVMutableVideoComposition` + `AVAssetExportSession` cắt chuẩn tọa độ vùng `<video>`.
  - `FloatingRecordWindow`: Cửa sổ nổi `UIWindow` gắn trực tiếp vào `UIWindowScene` (`windowLevel = 10_000_000`) hiển thị cân đối 2 nút rộng bằng nhau (`104pt`).
- `android/app/src/main/kotlin/com/example/snapframe/MainActivity.kt` & `ScreenRecordService.kt`:
  - Khai báo `FOREGROUND_SERVICE_MEDIA_PROJECTION` và `foregroundServiceType="mediaProjection"` trong `AndroidManifest.xml`.
  - Truyền `Activity.RESULT_OK` (`-1`) và `Intent` token của `MediaProjection` qua `companion object` (`pendingCode`, `pendingData`) và trả đường dẫn `.mp4` qua `onDoneCallback` trực tiếp trong bộ nhớ (tránh bị Android 14+ tước `Intent` extra hoặc chặn `BroadcastReceiver`).
  - Chuẩn hóa kích thước quay H.264 tối đa cạnh dài `1280px` theo bội số của `16` và tự động `resume()` trước `stop()` khi đang tạm dừng.

## 3. Các giải pháp kỹ thuật đặc thù
- **Chống bôi đen video khi phóng to Fullscreen trên web**: `WebVideoSnifferScreen` tiêm `UserScript` tại thời điểm `AT_DOCUMENT_START` để chặn `webkitEnterFullscreen` / `requestFullscreen`, thay bằng chế độ phóng to CSS `position: fixed; inset: 0; width: 100vw; height: 100vh` kèm nút `✕ Thu nhỏ` và tự động gọi `video.play()`.
- **Tự động thoát về `HomeScreen`**: Khi bấm `■ Xong` trên thanh nổi, Native tự động đóng file `.mp4` hoàn chỉnh và đưa thẳng video về `HomeScreen` để trích xuất khung hình.
