import 'dart:convert';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:material_ui/material_ui.dart';
import '../models/sniffed_video_item.dart';
import '../services/video_sniffer_helper.dart';
import 'widgets/sniffed_videos_sheet.dart';

class WebVideoSnifferScreen extends StatefulWidget {
  final String? initialUrl;
  const WebVideoSnifferScreen({super.key, this.initialUrl});
  @override
  State<WebVideoSnifferScreen> createState() => _WebVideoSnifferScreenState();
}

class _WebVideoSnifferScreenState extends State<WebVideoSnifferScreen> {
  InAppWebViewController? _webController;
  final TextEditingController _urlController = TextEditingController();
  final List<SniffedVideoItem> _sniffedVideos = [];
  double _loadProgress = 0;
  String _currentPageUrl = '';
  String _currentPageTitle = '';
  bool _canGoBack = false;
  bool _canGoForward = false;

  @override
  void initState() {
    super.initState();
    final startUrl = VideoSnifferHelper.normalizeBrowserAddress(widget.initialUrl ?? '');
    _urlController.text = startUrl;
    _currentPageUrl = startUrl;
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  void _registerCandidateUrl(String rawUrl, {String? mimeType}) {
    final cleanUrl = rawUrl.trim();
    if (cleanUrl.isEmpty || !VideoSnifferHelper.isMediaCandidateUrl(cleanUrl, mimeType: mimeType)) return;
    if (_sniffedVideos.any((item) => item.videoUrl == cleanUrl)) return;
    final item = VideoSnifferHelper.buildItem(
      videoUrl: cleanUrl, pageUrl: _currentPageUrl, pageTitle: _currentPageTitle, mimeType: mimeType,
    );
    if (!mounted) return;
    setState(() => _sniffedVideos.insert(0, item));
  }

  Future<void> _scanDomForVideos() async {
    final controller = _webController;
    if (controller == null) return;
    try {
      final raw = await controller.evaluateJavascript(source: VideoSnifferHelper.jsVideoDetectorScript);
      if (raw is String && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final entry in decoded) {
            if (entry is String) _registerCandidateUrl(entry);
          }
        }
      }
    } catch (_) {}
  }

  void _navigateTo(String input) {
    final target = VideoSnifferHelper.normalizeBrowserAddress(input);
    _urlController.text = target;
    _webController?.loadUrl(urlRequest: URLRequest(url: WebUri(target)));
    FocusScope.of(context).unfocus();
  }

  Future<void> _updateNavStates() async {
    final controller = _webController;
    if (controller == null) return;
    final back = await controller.canGoBack();
    final forward = await controller.canGoForward();
    if (!mounted) return;
    setState(() {
      _canGoBack = back;
      _canGoForward = forward;
    });
  }

  void _openSniffedVideosSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SniffedVideosSheet(
        videos: _sniffedVideos,
        onSelectVideo: (item) => Navigator.of(context).pop(item),
        onClearAll: () {
          setState(() => _sniffedVideos.clear());
          Navigator.of(context).pop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quickLinks = <Map<String, String>>[
      {'label': 'TikTok', 'host': 'tiktok.com'},
      {'label': 'Douyin', 'host': 'douyin.com'},
      {'label': 'Facebook', 'host': 'facebook.com'},
      {'label': 'Instagram', 'host': 'instagram.com'},
      {'label': 'YouTube', 'host': 'youtube.com'},
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: TextField(
            controller: _urlController,
            textInputAction: TextInputAction.go,
            onSubmitted: _navigateTo,
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Nhập link trang web chứa video...',
              isDense: true,
              filled: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
              suffixIcon: IconButton(
                icon: const Icon(Icons.arrow_forward, size: 18),
                onPressed: () => _navigateTo(_urlController.text),
              ),
            ),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(42),
          child: Column(
            children: [
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: quickLinks.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, idx) {
                    final site = quickLinks[idx];
                    return ActionChip(
                      label: Text(site['label']!, style: const TextStyle(fontSize: 12)),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _navigateTo(Uri.https(site['host']!, '/').toString()),
                    );
                  },
                ),
              ),
              if (_loadProgress < 1.0) LinearProgressIndicator(value: _loadProgress, minHeight: 2),
            ],
          ),
        ),
      ),
      body: InAppWebView(
        initialUrlRequest: URLRequest(url: WebUri(_currentPageUrl)),
        initialSettings: InAppWebViewSettings(
          javaScriptEnabled: true,
          mediaPlaybackRequiresUserGesture: false,
          allowsInlineMediaPlayback: true,
          useShouldInterceptRequest: true,
          userAgent: 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_4 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.4 Mobile/15E148 Safari/604.1',
        ),
        onWebViewCreated: (controller) => _webController = controller,
        onLoadStart: (controller, url) {
          if (url != null && mounted) {
            setState(() {
              _currentPageUrl = url.toString();
              _urlController.text = _currentPageUrl;
            });
          }
          _updateNavStates();
        },
        onLoadStop: (controller, url) async {
          final title = await controller.getTitle();
          if (mounted) {
            setState(() {
              if (url != null) _currentPageUrl = url.toString();
              _currentPageTitle = title ?? '';
            });
          }
          await _scanDomForVideos();
          _updateNavStates();
        },
        onProgressChanged: (controller, progress) {
          if (mounted) setState(() => _loadProgress = progress / 100);
        },
        shouldInterceptRequest: (controller, request) async {
          _registerCandidateUrl(request.url.toString(), mimeType: request.headers?['Accept']);
          return null;
        },
        onLoadResource: (controller, resource) {
          final resUrl = resource.url?.toString() ?? '';
          if (resUrl.isNotEmpty) _registerCandidateUrl(resUrl);
        },
      ),
      bottomNavigationBar: BottomAppBar(
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            IconButton(tooltip: 'Quay lại', onPressed: _canGoBack ? () => _webController?.goBack() : null, icon: const Icon(Icons.arrow_back_ios_new, size: 18)),
            IconButton(tooltip: 'Tiến tới', onPressed: _canGoForward ? () => _webController?.goForward() : null, icon: const Icon(Icons.arrow_forward_ios, size: 18)),
            IconButton(tooltip: 'Tải lại', onPressed: () => _webController?.reload(), icon: const Icon(Icons.refresh, size: 20)),
            IconButton(tooltip: 'Quét video', onPressed: _scanDomForVideos, icon: const Icon(Icons.radar, size: 20)),
            const Spacer(),
            FilledButton.icon(
              onPressed: _openSniffedVideosSheet,
              style: FilledButton.styleFrom(
                backgroundColor: _sniffedVideos.isNotEmpty ? theme.colorScheme.primary : theme.colorScheme.surfaceContainerHighest,
                foregroundColor: _sniffedVideos.isNotEmpty ? theme.colorScheme.onPrimary : theme.colorScheme.onSurfaceVariant,
              ),
              icon: const Icon(Icons.download_for_offline, size: 18),
              label: Text(_sniffedVideos.isNotEmpty ? 'Bắt được (${_sniffedVideos.length})' : 'Chưa thấy video'),
            ),
          ],
        ),
      ),
    );
  }
}
