import 'package:equatable/equatable.dart';

class SniffedVideoItem extends Equatable {
  final String videoUrl;
  final String pageUrl;
  final String pageTitle;
  final String formatLabel;
  final DateTime detectedAt;

  const SniffedVideoItem({
    required this.videoUrl,
    required this.pageUrl,
    required this.pageTitle,
    required this.formatLabel,
    required this.detectedAt,
  });

  bool get isHlsStream =>
      formatLabel.toUpperCase() == 'HLS' ||
      videoUrl.toLowerCase().contains('.m3u8');

  String get shortHost {
    final uri = Uri.tryParse(pageUrl);
    if (uri != null && uri.host.isNotEmpty) {
      return uri.host.replaceFirst('www.', '');
    }
    return 'Trình duyệt web';
  }

  @override
  List<Object?> get props => [videoUrl, pageUrl, pageTitle, formatLabel];
}
