import 'package:material_ui/material_ui.dart';

import '../../models/sniffed_video_item.dart';

class SniffedVideosSheet extends StatelessWidget {
  final List<SniffedVideoItem> videos;
  final ValueChanged<SniffedVideoItem> onSelectVideo;
  final VoidCallback onClearAll;

  const SniffedVideosSheet({
    super.key,
    required this.videos,
    required this.onSelectVideo,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.video_library, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Video bắt được trên trang (${videos.length})',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (videos.isNotEmpty)
                  TextButton(
                    onPressed: onClearAll,
                    child: const Text('Xóa hết'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (videos.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Text(
                  'Chưa bắt được luồng video nào.\nHãy bấm Phát (Play) video trên trang web rồi thử lại.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: videos.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = videos[index];
                    return Card(
                      elevation: 0,
                      color: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.45),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: item.isHlsStream
                              ? Colors.orange.shade100
                              : theme.colorScheme.primaryContainer,
                          child: Text(
                            item.formatLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: item.isHlsStream
                                  ? Colors.orange.shade900
                                  : theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                        title: Text(
                          item.pageTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${item.shortHost} • ${item.videoUrl}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: FilledButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            onSelectVideo(item);
                          },
                          child: const Text('Chọn'),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
