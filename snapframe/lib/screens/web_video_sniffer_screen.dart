import 'dart:collection';
import 'dart:async';
import 'dart:convert';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:material_ui/material_ui.dart';
import '../models/sniffed_video_item.dart';
import '../services/screen_recorder_service.dart';
import '../services/video_sniffer_helper.dart';
import '../services/web_video_region_helper.dart';
import 'widgets/sniffed_videos_sheet.dart';
import 'widgets/video_record_bar.dart';

class WebVideoSnifferScreen extends StatefulWidget {
  final String? initialUrl;
  const WebVideoSnifferScreen({super.key, this.initialUrl});
  @override
  State<WebVideoSnifferScreen> createState() => _WebVideoSnifferScreenState();
}

class _WebVideoSnifferScreenState extends State<WebVideoSnifferScreen> {
  InAppWebViewController? _webController;
  final GlobalKey _webViewKey = GlobalKey();
  final TextEditingController _urlController = TextEditingController();
  final List<SniffedVideoItem> _sniffedVideos = [];
  double _loadProgress = 0;
  String _currentPageUrl = '';
  String _currentPageTitle = '';
  bool _canGoBack = false;
  bool _canGoForward = false;

  bool _isRecording = false;
  bool _isProcessingRecord = false;
  int _recordSec = 0;
  Timer? _recordTimer;
  Rect? _lockedVideoRect;
  Size? _lockedScreenSize;

  @override
  void initState() {
    super.initState();
    final startUrl = VideoSnifferHelper.normalizeBrowserAddress(widget.initialUrl ?? '');
    _urlController.text = startUrl;
    _currentPageUrl = startUrl;
    ScreenRecorderService.setFloatingHandlers(
      onStateChanged: (rec, paused, sec) {
        if (!mounted) return;
        setState(() {
          _isRecording = rec;
          _recordSec = sec;
        });
      },
      onStopRequested: () {
        if (mounted && _isRecording) _toggleRecording();
      },
    );
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    ScreenRecorderService.setFloatingHandlers();
    if (_isRecording) ScreenRecorderService.cancelRecording();
    _urlController.dispose();
    super.dispose();
  }

  Rect? _getWebViewGlobalRect() {
    final box = _webViewKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    final offset = box.localToGlobal(Offset.zero);
    return offset & box.size;
  }

  Future<void> _toggleRecording() async {
    if (_isProcessingRecord) return;
    if (!_isRecording) {
      try {
        final screenSize = MediaQuery.of(context).size;
        final webRect = _getWebViewGlobalRect();
        Rect? detectedRect;
        if (webRect != null) {
          detectedRect = await WebVideoRegionHelper.detectVideoScreenRect(
            controller: _webController,
            webViewGlobalRect: webRect,
            fullScreenSize: screenSize,
          );
        }
        await ScreenRecorderService.startRecording();
        if (!mounted) return;
        setState(() {
          _isRecording = true;
          _recordSec = 0;
          _lockedVideoRect = detectedRect ?? webRect;
          _lockedScreenSize = screenSize;
        });
        _recordTimer?.cancel();
        _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted && _isRecording) {
            setState(() => _recordSec++);
          }
        });
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể quay video: $e')),
        );
      }
      return;
    }

    _recordTimer?.cancel();
    setState(() {
      _isRecording = false;
      _isProcessingRecord = true;
    });
    try {
      final croppedFile = await ScreenRecorderService.stopRecordingAndCrop(
        videoScreenRect: _lockedVideoRect,
        fullScreenSize: _lockedScreenSize,
      );
      if (!mounted) return;
      setState(() => _isProcessingRecord = false);
      if (croppedFile != null) {
        Navigator.of(context).pop(croppedFile);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không xuất được file video đã quay.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessingRecord = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi xử lý video quay: $e')),
      );
    }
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
        key: _webViewKey,
        initialUrlRequest: URLRequest(url: WebUri(_currentPageUrl)),
        initialSettings: InAppWebViewSettings(
          javaScriptEnabled: true,
          mediaPlaybackRequiresUserGesture: false,
          allowsInlineMediaPlayback: true,
          useShouldInterceptRequest: true,
          userAgent: 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_4 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.4 Mobile/15E148 Safari/604.1',
        ),
        initialUserScripts: UnmodifiableListView<UserScript>([
          UserScript(
            injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
            source: """
              (function() {
                if (window.__sfEarlyFsHook) return;
                window.__sfEarlyFsHook = true;
                function toggleFs(el, v) {
                  var target = el || v;
                  var vid = v || (target && target.tagName === 'VIDEO' ? target : (target ? target.querySelector('video') : null));
                  if (!target) return;
                  if (target.dataset.sfFs === '1') {
                    target.dataset.sfFs = '0';
                    target.style.cssText = target.dataset.sfOldCss || '';
                    var b = document.getElementById('sf-exit-fs');
                    if (b) b.remove();
                  } else {
                    target.dataset.sfFs = '1';
                    target.dataset.sfOldCss = target.style.cssText || '';
                    target.style.cssText = 'position:fixed!important;inset:0!important;width:100vw!important;height:100vh!important;max-width:none!important;max-height:none!important;z-index:2147483646!important;background:#000!important;object-fit:contain!important;';
                    var btn = document.createElement('button');
                    btn.id = 'sf-exit-fs';
                    btn.textContent = '✕ Thu nhỏ';
                    btn.style.cssText = 'position:fixed;top:14px;left:14px;z-index:2147483647;background:rgba(0,0,0,0.75);color:#fff;border:1px solid rgba(255,255,255,0.35);border-radius:18px;padding:7px 14px;font-size:13px;font-weight:600;';
                    btn.onclick = function(e) { e.stopPropagation(); toggleFs(target, vid); };
                    (document.body || document.documentElement).appendChild(btn);
                    if (vid) {
                      setTimeout(function() { if (vid.paused) vid.play().catch(function(){}); }, 50);
                      setTimeout(function() { if (vid.paused) vid.play().catch(function(){}); }, 250);
                    }
                  }
                }
                HTMLVideoElement.prototype.webkitEnterFullscreen = function() { toggleFs(this, this); };
                HTMLVideoElement.prototype.webkitEnterFullScreen = function() { toggleFs(this, this); };
                Element.prototype.requestFullscreen = function() {
                  var v = this.tagName === 'VIDEO' ? this : this.querySelector('video');
                  toggleFs(this, v);
                  return Promise.resolve();
                };
                Element.prototype.webkitRequestFullscreen = Element.prototype.requestFullscreen;
                Element.prototype.webkitRequestFullScreen = Element.prototype.requestFullscreen;
              })();
            """,
          ),
        ]),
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
            if (ScreenRecorderService.isSupported) ...[
              const SizedBox(width: 4),
              VideoRecordButton(
                isRecording: _isRecording,
                isProcessing: _isProcessingRecord,
                elapsedSec: _recordSec,
                onToggleRecord: _toggleRecording,
              ),
            ],
            const Spacer(),
            FilledButton.icon(
              onPressed: _openSniffedVideosSheet,
              style: FilledButton.styleFrom(
                backgroundColor: _sniffedVideos.isNotEmpty ? theme.colorScheme.primary : theme.colorScheme.surfaceContainerHighest,
                foregroundColor: _sniffedVideos.isNotEmpty ? theme.colorScheme.onPrimary : theme.colorScheme.onSurfaceVariant,
              ),
              icon: const Icon(Icons.download_for_offline, size: 18),
              label: Text(_sniffedVideos.isNotEmpty ? 'Bắt (${_sniffedVideos.length})' : 'Bắt video'),
            ),
          ],
        ),
      ),
    );
  }
}
