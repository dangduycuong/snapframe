import 'dart:io';

import 'package:equatable/equatable.dart';
import '../models/extracted_frame.dart';

class FrameExtractorState extends Equatable {
  final File? videoFile;
  final double videoDurationSec;
  final String videoQualityInfo;
  final double startSec;
  final double endSec;
  final double intervalSec;
  final List<ExtractedFrame> frames;
  final bool isBusy;
  final String progressMessage;
  final String? feedbackMessage;
  final bool isError;
  final String? pendingBrowserFallbackUrl;
  final String? pendingPlatformLabel;

  const FrameExtractorState({
    this.videoFile,
    this.videoDurationSec = 0.0,
    this.videoQualityInfo = '',
    this.startSec = 0.0,
    this.endSec = 0.0,
    this.intervalSec = 0.5,
    this.frames = const [],
    this.isBusy = false,
    this.progressMessage = '',
    this.feedbackMessage,
    this.isError = false,
    this.pendingBrowserFallbackUrl,
    this.pendingPlatformLabel,
  });

  int get selectedCount => frames.where((f) => f.isSelected).length;

  FrameExtractorState copyWith({
    File? videoFile,
    bool clearVideoFile = false,
    double? videoDurationSec,
    String? videoQualityInfo,
    double? startSec,
    double? endSec,
    double? intervalSec,
    List<ExtractedFrame>? frames,
    bool? isBusy,
    String? progressMessage,
    String? feedbackMessage,
    bool clearFeedback = false,
    bool? isError,
    String? pendingBrowserFallbackUrl,
    String? pendingPlatformLabel,
    bool clearBrowserFallback = false,
  }) {
    return FrameExtractorState(
      videoFile: clearVideoFile ? null : (videoFile ?? this.videoFile),
      videoDurationSec: videoDurationSec ?? this.videoDurationSec,
      videoQualityInfo: videoQualityInfo ?? this.videoQualityInfo,
      startSec: startSec ?? this.startSec,
      endSec: endSec ?? this.endSec,
      intervalSec: intervalSec ?? this.intervalSec,
      frames: frames ?? this.frames,
      isBusy: isBusy ?? this.isBusy,
      progressMessage: progressMessage ?? this.progressMessage,
      feedbackMessage:
          clearFeedback ? null : (feedbackMessage ?? this.feedbackMessage),
      isError: isError ?? this.isError,
      pendingBrowserFallbackUrl: clearBrowserFallback
          ? null
          : (pendingBrowserFallbackUrl ?? this.pendingBrowserFallbackUrl),
      pendingPlatformLabel: clearBrowserFallback
          ? null
          : (pendingPlatformLabel ?? this.pendingPlatformLabel),
    );
  }

  @override
  List<Object?> get props => [
        videoFile?.path,
        videoDurationSec,
        videoQualityInfo,
        startSec,
        endSec,
        intervalSec,
        frames,
        isBusy,
        progressMessage,
        feedbackMessage,
        isError,
        pendingBrowserFallbackUrl,
        pendingPlatformLabel,
      ];
}
