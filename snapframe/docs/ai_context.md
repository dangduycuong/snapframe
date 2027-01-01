# SnapFrame - AI Context (Theo dõi Tiến độ Dự án)

## 1. Đang làm đến đâu
- Nhánh hiện tại: `feat/stream-fallback`
- Đã hoàn thiện tính năng **Tự động chuyển sang trình duyệt bắt video (`WebVideoSnifferScreen`) khi tải link trực tiếp thất bại**:
  - Cập nhật `TikTokDownloadService` trả về `fallbackBrowserUrl` kèm nhãn nền tảng (`VideoPlatform.label`) khi không lấy được link tải trực tiếp từ API hoặc gặp luồng chỉ phát qua web.
  - Cập nhật `FrameExtractorState` & `FrameExtractorCubit` với `pendingBrowserFallbackUrl` và `pendingPlatformLabel` để điều phối chuyển màn hình sạch sẽ.
  - Cập nhật `HomeScreen` tự động mở `WebVideoSnifferScreen(initialUrl: ...)` và nạp lại video sau khi người dùng bắt được luồng media từ trình duyệt.
- Đã kiểm thử thực tế trên iPad: link video không cho tải trực tiếp đã tự động mở sang trình duyệt bắt video đúng luồng.
- Trạng thái kiểm tra tĩnh (`flutter analyze`): Sạch lỗi (`No issues found!`).

## 2. Định làm gì tiếp
- Đẩy nhánh `feat/stream-fallback` lên remote (`git push`) và gộp vào `main` nếu cần phát hành bản dựng mới.
- Sẵn sàng mở rộng các tính năng mới theo yêu cầu tiếp theo của người dùng (ví dụ: hỗ trợ tải/ghép luồng HLS `.m3u8`, tối ưu bắt video trên các trang mạng xã hội phức tạp).

## 3. Nhật ký các tính năng đã hoàn thành
- **Tách khung hình từ video thiết bị (`VideoFrameService` & `FrameExtractorCubit`):** Chọn khoảng thời gian bắt đầu/kết thúc, tùy chỉnh tần suất (giây/ảnh), xem trước danh sách khung hình và lưu vào Album SnapFrame.
- **Tải video từ URL đa nền tảng (`TikTokDownloadService`):** Hỗ trợ nhận diện nền tảng, tải video về bộ nhớ tạm để xem trước, tách ảnh hoặc lưu video về thư viện.
- **Trình duyệt bắt luồng video tích hợp (`WebVideoSnifferScreen`):** Bắt tự động các luồng media (`MP4`, `WEBM`, `MOV`, `HLS`) từ mạng và DOM, tải trực tiếp qua `DirectMediaDownloadExtension`.
- **Tự động chuyển hướng bắt video khi lỗi tải trực tiếp (`feat/stream-fallback`):** Tự động mở trình duyệt tích hợp nạp sẵn URL gốc khi API không thể tải trực tiếp video.
- **Tự động quản lý & dọn dẹp bộ nhớ tạm (`TempCleanupService`):** Tự động xóa file tạm cũ khi khởi động app hoặc nạp video mới để tránh chiếm dung lượng thiết bị.
