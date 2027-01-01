import 'dart:collection';
import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:material_ui/material_ui.dart';
import '../models/sniffed_video_item.dart';
import '../services/screen_recorder_service.dart';
import '../services/video_sniffer_helper.dart';
import '../services/web_video_region_helper.dart';
import 'widgets/sniffed_videos_sheet.dart';
import 'widgets/in_app_floating_pill.dart';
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
  bool _isPaused = false;
  bool _isProcessingRecord = false;
  int _recordSec = 0;
  Timer? _recordTimer;
  Rect? _lockedVideoRect;
  Size? _lockedScreenSize;
  OverlayEntry? _inAppFloatingEntry;
  Offset _inAppFloatingOffset = const Offset(16, 96);

  @override
  void initState() {
    super.initState();
    final startUrl = VideoSnifferHelper.normalizeBrowserAddress(widget.initialUrl ?? '');
    _urlController.text = startUrl;
    _currentPageUrl = startUrl;
    WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted && Platform.isAndroid) _showInAppFloating(); });
    ScreenRecorderService.setFloatingHandlers(
      onStateChanged: (rec, paused, sec) {
        if (!mounted) return;
        setState(() {
          _isRecording = rec;
          _isPaused = paused;
          _recordSec = sec;
        });
        _inAppFloatingEntry?.markNeedsBuild();
      },
      onStopRequested: () {
        if (mounted && _isRecording) _toggleRecording();
      },
    );
  }

  @override
  void dispose() {
    _removeInAppFloating();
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

  void _removeInAppFloating() {
    _inAppFloatingEntry?.remove();
    _inAppFloatingEntry = null;
  }

  void _showInAppFloating() {
    _removeInAppFloating();
    if (!mounted) return;
    _inAppFloatingEntry = OverlayEntry(
      builder: (ctx) => Positioned(
        right: _inAppFloatingOffset.dx,
        top: _inAppFloatingOffset.dy,
        child: GestureDetector(
          onPanUpdate: (d) {
            _inAppFloatingOffset = Offset(
              (_inAppFloatingOffset.dx - d.delta.dx).clamp(8.0, 260.0),
              (_inAppFloatingOffset.dy + d.delta.dy).clamp(32.0, 620.0),
            );
            _inAppFloatingEntry?.markNeedsBuild();
          },
          child: InAppFloatingPill(
            isRecording: _isRecording,
            isPaused: _isPaused,
            elapsedSec: _recordSec,
            sniffedCount: _sniffedVideos.length,
            onTogglePause: _togglePauseRecording,
            onStopRecord: () { if (_isRecording) _toggleRecording(); },
            onOpenSniffed: _openSniffedVideosSheet,
          ),
        ),
      ),
    );
    Overlay.of(context).insert(_inAppFloatingEntry!);
  }

  Future<void> _togglePauseRecording() async {
    if (!_isRecording) return;
    final paused = await ScreenRecorderService.togglePause();
    if (!mounted) return;
    setState(() => _isPaused = paused);
    _inAppFloatingEntry?.markNeedsBuild();
  }

  Future<void> _startRecordingWithOverlayCheck() async {
    await _toggleRecording();
    if (mounted && _isRecording && Platform.isAndroid) {
      _showInAppFloating();
    }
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
        _isPaused = false;
        _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted && _isRecording && !_isPaused) {
            setState(() => _recordSec++);
            _inAppFloatingEntry?.markNeedsBuild();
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
      _isPaused = false;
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
    _inAppFloatingEntry?.markNeedsBuild();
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
          _inAppFloatingEntry?.markNeedsBuild();
          Navigator.of(context).pop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        actions: Platform.isAndroid ? null : [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton.icon(
              onPressed: _openSniffedVideosSheet,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                visualDensity: VisualDensity.compact,
                backgroundColor: _sniffedVideos.isNotEmpty ? theme.colorScheme.primary : theme.colorScheme.surfaceContainerHighest,
                foregroundColor: _sniffedVideos.isNotEmpty ? theme.colorScheme.onPrimary : theme.colorScheme.onSurfaceVariant,
              ),
              icon: const Icon(Icons.download_for_offline, size: 17),
              label: Text(
                _sniffedVideos.isNotEmpty ? 'Bắt (${_sniffedVideos.length})' : 'Bắt video',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
        title: Padding(
          padding: const EdgeInsets.only(right: 6),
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
        bottom: _loadProgress < 1.0
            ? PreferredSize(
                preferredSize: const Size.fromHeight(2),
                child: LinearProgressIndicator(value: _loadProgress, minHeight: 2),
              )
            : null,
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
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(visualDensity: VisualDensity.compact, padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 34, minHeight: 36), tooltip: 'Quay lại', onPressed: _canGoBack ? () => _webController?.goBack() : null, icon: const Icon(Icons.arrow_back_ios_new, size: 17)),
                      IconButton(visualDensity: VisualDensity.compact, padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 34, minHeight: 36), tooltip: 'Tiến tới', onPressed: _canGoForward ? () => _webController?.goForward() : null, icon: const Icon(Icons.arrow_forward_ios, size: 17)),
                      IconButton(visualDensity: VisualDensity.compact, padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 34, minHeight: 36), tooltip: 'Tải lại', onPressed: () => _webController?.reload(), icon: const Icon(Icons.refresh, size: 19)),
                      IconButton(visualDensity: VisualDensity.compact, padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 34, minHeight: 36), tooltip: 'Quét video', onPressed: _scanDomForVideos, icon: const Icon(Icons.radar, size: 19)),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (ScreenRecorderService.isSupported)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: VideoRecordButton(
                            isRecording: _isRecording,
                            isProcessing: _isProcessingRecord,
                            elapsedSec: _recordSec,
                            onToggleRecord: _startRecordingWithOverlayCheck,
                          ),
                        ),
                    ],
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
