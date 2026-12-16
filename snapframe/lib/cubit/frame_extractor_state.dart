import 'dart:io';

import 'package:equatable/equatable.dart';

import '../models/extracted_frame.dart';

enum ProcessStatus { idle, downloading, extracting, saving }

class FrameExtractorState extends Equatable {
  final File? videoFile;
  final double videoDurationSec;
  final String videoQualityInfo;
  final double startSec;
  final double endSec;
  final double intervalSec;
  final List<ExtractedFrame> frames;
  final ProcessStatus status;
  final String progressMessage;
  final String? feedbackMessage;
  final bool isError;

  const FrameExtractorState({
    this.videoFile,
    this.videoDurationSec = 0.0,
    this.videoQualityInfo = '',
    this.startSec = 0.0,
    this.endSec = 0.0,
    this.intervalSec = 1.0,
    this.frames = const [],
    this.status = ProcessStatus.idle,
    this.progressMessage = '',
    this.feedbackMessage,
    this.isError = false,
  });

  bool get isBusy => status != ProcessStatus.idle;
  int get selectedCount => frames.where((f) => f.isSelected).length;

  FrameExtractorState copyWith({
    File? videoFile,
    double? videoDurationSec,
    String? videoQualityInfo,
    double? startSec,
    double? endSec,
    double? intervalSec,
    List<ExtractedFrame>? frames,
    ProcessStatus? status,
    String? progressMessage,
    String? feedbackMessage,
    bool clearFeedback = false,
    bool? isError,
  }) {
    return FrameExtractorState(
      videoFile: videoFile ?? this.videoFile,
      videoDurationSec: videoDurationSec ?? this.videoDurationSec,
      videoQualityInfo: videoQualityInfo ?? this.videoQualityInfo,
      startSec: startSec ?? this.startSec,
      endSec: endSec ?? this.endSec,
      intervalSec: intervalSec ?? this.intervalSec,
      frames: frames ?? this.frames,
      status: status ?? this.status,
      progressMessage: progressMessage ?? this.progressMessage,
      feedbackMessage: clearFeedback
          ? null
          : (feedbackMessage ?? this.feedbackMessage),
      isError: isError ?? this.isError,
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
    status,
    progressMessage,
    feedbackMessage,
    isError,
  ];
}
