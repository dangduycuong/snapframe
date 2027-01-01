# SnapFrame - AI Context (Theo dõi Tiến độ Dự án)

## 1. Đang làm đến đâu
- Nhánh hiện tại: `feat/web-video-sniffer`
- Đã hoàn thiện tính năng **Trình duyệt bắt video tích hợp** (`WebVideoSnifferScreen`, `VideoSnifferHelper`, `DirectMediaDownloadExtension`, `SniffedVideosSheet`).
- Đã tích hợp **Tự động dọn dẹp file video/ảnh tạm cũ** (`TempCleanupService`) khi mở ứng dụng và khi chuyển sang video mới trong `FrameExtractorCubit`.
- Đã lưu bộ quy tắc chuẩn tại `docs/working_rules.md`.
- Trạng thái kiểm tra tĩnh (`flutter analyze`): Sạch lỗi (`No issues found!`), đang chờ người dùng test thực tế trên thiết bị và xác nhận trước khi commit/push.

## 2. Định làm gì tiếp
- Người dùng tự kiểm thử tính năng bắt video và tự động dọn cache trên thiết bị thật/máy ảo.
- Khi người dùng xác nhận ổn định và yêu cầu commit/push: tiến hành commit toàn bộ thay đổi trên nhánh `feat/web-video-sniffer`.
- Sẵn sàng mở rộng các tính năng mới theo yêu cầu tiếp theo của người dùng.

## 3. Nhật ký các tính năng đã hoàn thành
- **Tách khung hình từ video thiết bị (`VideoFrameService` & `FrameExtractorCubit`):** Chọn khoảng thời gian bắt đầu/kết thúc, tùy chỉnh tần suất (giây/ảnh), xem trước danh sách khung hình và lưu vào Album SnapFrame.
- **Tải video từ URL đa nền tảng (`TikTokDownloadService`):** Hỗ trợ nhận diện nền tảng, tải video về bộ nhớ tạm để xem trước, tách ảnh hoặc lưu video về thư viện.
- **Trình duyệt bắt luồng video tích hợp (`WebVideoSnifferScreen`):** Bắt tự động các luồng media (`MP4`, `WEBM`, `MOV`, `HLS`) từ mạng và DOM, tải trực tiếp qua `DirectMediaDownloadExtension`.
- **Tự động quản lý & dọn dẹp bộ nhớ tạm (`TempCleanupService`):** Tự động xóa file tạm cũ khi khởi động app hoặc nạp video mới để tránh chiếm dung lượng thiết bị.
