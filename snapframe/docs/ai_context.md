# SnapFrame — Tài liệu Kiến trúc Hệ thống (AI Context)

## 1. Tổng quan & Công nghệ cốt lõi
- **Mục tiêu**: Ứng dụng trích xuất khung hình (frame) chất lượng cao từ video cục bộ, liên kết TikTok/mạng xã hội và trình duyệt web tích hợp trên iOS/iPadOS.
- **Framework & Quản lý trạng thái**: Flutter + `flutter_bloc` (`FrameExtractorCubit`), `material_ui`.
- **Native Bridge (iOS/iPadOS)**: `MethodChannel('com.snapframe/screen_recorder')` kết nối trực tiếp với `SnapFrameRecorder` trong `ios/Runner/AppDelegate.swift`.

## 2. Cấu trúc thư mục chính
- `lib/main.dart`: Khởi tạo dọn dẹp file tạm (`TempCleanupService`), kiểm tra cờ hoàn tất xin quyền lần đầu (`PermissionOnboardingService`) để điều hướng giữa `PermissionOnboardingScreen` và `HomeScreen`.
- `lib/screens/permission_onboarding_screen.dart`: Màn hình giải thích và xin cấp quyền Thư viện ảnh (`PHPhotoLibrary`) + Ghi màn hình (`RPScreenRecorder`) ngay lần đầu mở app.
- `lib/screens/home_screen.dart`: Màn hình chính quản lý chọn video, cắt khoảng thời gian (`trim`), trích xuất và xem trước/lưu hàng loạt khung hình.
- `lib/screens/web_video_sniffer_screen.dart`: Trình duyệt `InAppWebView` bắt link video trực tiếp và tích hợp quay vùng phát video trên màn hình.
- `lib/screens/widgets/video_record_bar.dart`: Nút `VideoRecordButton` ở thanh dưới cùng — chỉ đảm nhiệm **Bắt đầu quay** và tự động vô hiệu hóa (`disabled`) khi đang khởi tạo hoặc đang ghi để chống gọi chồng chéo.
- `lib/screens/widgets/fullscreen_video_trim_dialog.dart`: Hộp thoại `Dialog.fullscreen` nền đen tuyền (`Colors.black`) giúp soi từng khung hình chi tiết và chọn mốc `Đầu` / `Cuối` không bị lộ giao diện bên dưới trên iPad.
- `lib/services/screen_recorder_service.dart`: Lớp giao tiếp Dart <-> iOS Native cho luồng bắt đầu, tạm dừng/tiếp tục, dừng và tự động cắt vùng video (`stopRecordingAndCrop`).
- `ios/Runner/AppDelegate.swift`:
  - `SnapFrameRecorder`: Dùng `RPScreenRecorder.startCapture` + `AVAssetWriter` ghi trực tiếp video/âm thanh, hỗ trợ **Tạm dừng / Tiếp tục (`togglePause`)** bằng cơ chế dịch mốc thời gian `CMSampleBuffer` (`pausedOffset`) giúp nối các đoạn quay liền mạch không lệch tiếng hay giật hình, sau đó dùng `AVMutableVideoComposition` + `AVAssetExportSession` cắt chuẩn tọa độ vùng `<video>`.
  - `FloatingRecordWindow`: Cửa sổ nổi `UIWindow` gắn trực tiếp vào `UIWindowScene` (`windowLevel = 10_000_000`), chỉ xuất hiện khi bắt đầu quay, hiển thị cân đối 2 nút rộng bằng nhau (`104pt`): `[⏸/▶ 00:00]` (font số đơn cách `monospacedDigitSystemFont` đứng yên) và `[■ Xong]`.

## 3. Các giải pháp kỹ thuật đặc thù trên iOS/iPadOS
- **Chống bôi đen video khi phóng to Fullscreen trên web**: `WebVideoSnifferScreen` tiêm `UserScript` tại thời điểm `AT_DOCUMENT_START` để chặn `webkitEnterFullscreen` / `requestFullscreen` (tránh kích hoạt `AVPlayerViewController` phần cứng bị ReplayKit che đen), thay bằng chế độ phóng to CSS `position: fixed; inset: 0; width: 100vw; height: 100vh` kèm nút `✕ Thu nhỏ` và tự động gọi `video.play()`.
- **Tự động thoát về `HomeScreen`**: Khi bấm `■ Xong` trên thanh nổi, iOS Native tự động tắt `FloatingRecordWindow`, xuất file `.mp4` đã cắt viền đen và kích hoạt `onFloatingStopRequest` để đưa thẳng video về `HomeScreen`.
