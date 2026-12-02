import 'package:equatable/equatable.dart';

class ExtractedFrame extends Equatable {
  final String filePath;
  final double timestampSec;
  final bool isSelected;

  const ExtractedFrame({
    required this.filePath,
    required this.timestampSec,
    this.isSelected = true,
  });

  ExtractedFrame copyWith({
    String? filePath,
    double? timestampSec,
    bool? isSelected,
  }) {
    return ExtractedFrame(
      filePath: filePath ?? this.filePath,
      timestampSec: timestampSec ?? this.timestampSec,
      isSelected: isSelected ?? this.isSelected,
    );
  }

  @override
  List<Object?> get props => [filePath, timestampSec, isSelected];
}
