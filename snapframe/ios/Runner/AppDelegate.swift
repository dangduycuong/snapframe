import AVFoundation
import Flutter
import Photos
import ReplayKit
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var recorder: SnapFrameRecorder?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let reg = engineBridge.pluginRegistry.registrar(forPlugin: "SnapFrameRecorder") {
      let rec = SnapFrameRecorder()
      self.recorder = rec
      rec.bind(registrar: reg)
    }
  }
}

final class SnapFrameRecorder: NSObject, FlutterPlugin {
  private let writeQueue = DispatchQueue(label: "com.snapframe.recorder.writer")
  private var writer: AVAssetWriter?
  private var vInput: AVAssetWriterInput?
  private var aInput: AVAssetWriterInput?
  private var rawURL: URL?
  private var isRecording = false
  private var isStarting = false
  private var isPaused = false
  private var started = false
  private var pausedOffset = CMTime.zero
  private var pauseBeganTS: CMTime?
  private var lastVideoTS: CMTime?

  private var floatingWin: FloatingRecordWindow?
  private var channel: FlutterMethodChannel?
  private var nativeTimer: Timer?
  private var elapsedSec = 0

  static func register(with registrar: FlutterPluginRegistrar) {}

  func bind(registrar: FlutterPluginRegistrar) {
    let ch = FlutterMethodChannel(name: "com.snapframe/screen_recorder", binaryMessenger: registrar.messenger())
    self.channel = ch
    registrar.addMethodCallDelegate(self, channel: ch)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "requestPermission": requestPerm(result: result)
    case "requestPhotoPerm":
      PHPhotoLibrary.requestAuthorization(for: .addOnly) { st in
        DispatchQueue.main.async { result(st == .authorized || st == .limited) }
      }
    case "hasPhotoPerm":
      let st = PHPhotoLibrary.authorizationStatus(for: .addOnly)
      result(st == .authorized || st == .limited)
    case "startRecording": startRec(result: result)
    case "togglePause": togglePause(result: result)
    case "stopRecordingAndCrop":
      let crop = (call.arguments as? [String: Any])?["cropNorm"] as? [String: Double]
      stopRec(cropNorm: crop, result: result)
    case "cancelRecording": cancelRec(result: result)
    default: result(FlutterMethodNotImplemented)
    }
  }

  private func requestPerm(result: @escaping FlutterResult) {
    let rec = RPScreenRecorder.shared()
    guard rec.isAvailable else { result(false); return }
    rec.isMicrophoneEnabled = false
    rec.startCapture(handler: { _, _, _ in }) { err in
      if err != nil {
        DispatchQueue.main.async { result(false) }
      } else {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
          rec.stopCapture { _ in DispatchQueue.main.async { result(true) } }
        }
      }
    }
  }

  private func showFloatingControls(_ show: Bool) {
    DispatchQueue.main.async {
      if show {
        if self.floatingWin == nil {
          let w = FloatingRecordWindow()
          w.onPauseTap = { [weak self] in self?.togglePause(result: nil) }
          w.onStopTap = { [weak self] in
            self?.channel?.invokeMethod("onFloatingStopRequest", arguments: nil)
          }
          self.floatingWin = w
        }
        self.floatingWin?.makeKeyAndVisible()
      } else {
        self.nativeTimer?.invalidate(); self.nativeTimer = nil
        self.floatingWin?.isHidden = true; self.floatingWin = nil
      }
    }
  }

  private func togglePause(result: FlutterResult?) {
    writeQueue.async { [weak self] in
      guard let self = self, self.isRecording else {
        DispatchQueue.main.async { result?(false) }
        return
      }
      self.isPaused.toggle()
      let paused = self.isPaused
      if paused {
        self.pauseBeganTS = self.lastVideoTS
      }
      DispatchQueue.main.async {
        self.floatingWin?.updateState(isPaused: paused, seconds: self.elapsedSec)
        self.channel?.invokeMethod("onFloatingStateChanged", arguments: [
          "isRecording": true, "isPaused": paused, "seconds": self.elapsedSec
        ])
        result?(paused)
      }
    }
  }

  private func adjustSampleTime(_ sb: CMSampleBuffer, offset: CMTime) -> CMSampleBuffer? {
    if offset == .zero { return sb }
    var count: CMItemCount = 0
    CMSampleBufferGetSampleTimingInfoArray(sb, entryCount: 0, arrayToFill: nil, entriesNeededOut: &count)
    guard count > 0 else { return sb }
    var info = [CMSampleTimingInfo](repeating: CMSampleTimingInfo(), count: count)
    CMSampleBufferGetSampleTimingInfoArray(sb, entryCount: count, arrayToFill: &info, entriesNeededOut: &count)
    for i in 0..<count {
      info[i].presentationTimeStamp = CMTimeSubtract(info[i].presentationTimeStamp, offset)
      if info[i].decodeTimeStamp.isValid {
        info[i].decodeTimeStamp = CMTimeSubtract(info[i].decodeTimeStamp, offset)
      }
    }
    var out: CMSampleBuffer?
    CMSampleBufferCreateCopyWithNewTiming(allocator: kCFAllocatorDefault, sampleBuffer: sb, sampleTimingEntryCount: count, sampleTimingArray: &info, sampleBufferOut: &out)
    return out
  }

  private func startRec(result: @escaping FlutterResult) {
    let rec = RPScreenRecorder.shared()
    guard rec.isAvailable else {
      DispatchQueue.main.async { result(FlutterError(code: "UNAVAILABLE", message: "Không thể bắt đầu ghi hình.", details: nil)) }
      return
    }
    writeQueue.async { [weak self] in
      guard let self = self, !self.isRecording, !self.isStarting else {
        DispatchQueue.main.async { result(FlutterError(code: "BUSY", message: "Đang ghi hình.", details: nil)) }
        return
      }
      let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("rec_raw_\(Int(Date().timeIntervalSince1970 * 1000)).mp4")
      try? FileManager.default.removeItem(at: url)

      guard let w = try? AVAssetWriter(outputURL: url, fileType: .mp4) else {
        DispatchQueue.main.async { result(FlutterError(code: "WRITER_ERR", message: "Lỗi khởi tạo bộ ghi.", details: nil)) }
        return
      }
      let b = UIScreen.main.bounds
      let s = UIScreen.main.scale
      let width = max((Int(b.width * s) / 2) * 2, 2)
      let height = max((Int(b.height * s) / 2) * 2, 2)

      let vi = AVAssetWriterInput(mediaType: .video, outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: width,
        AVVideoHeightKey: height,
        AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 8_000_000],
      ])
      vi.expectsMediaDataInRealTime = true
      if w.canAdd(vi) { w.add(vi) }

      let ai = AVAssetWriterInput(mediaType: .audio, outputSettings: [
        AVFormatIDKey: kAudioFormatMPEG4AAC,
        AVNumberOfChannelsKey: 2,
        AVSampleRateKey: 44100.0,
        AVEncoderBitRateKey: 128000,
      ])
      ai.expectsMediaDataInRealTime = true
      if w.canAdd(ai) { w.add(ai) }

      self.isStarting = true
      self.writer = w; self.vInput = vi; self.aInput = ai; self.rawURL = url
      self.started = false; self.isPaused = false; self.pausedOffset = .zero; self.pauseBeganTS = nil; self.lastVideoTS = nil

      rec.isMicrophoneEnabled = false
      rec.startCapture(handler: { [weak self] sb, type, err in
        guard let self = self, err == nil, CMSampleBufferDataIsReady(sb) else { return }
        self.writeQueue.async {
          guard self.isRecording, let writer = self.writer else { return }
          let rawTS = CMSampleBufferGetPresentationTimeStamp(sb)
          if type == .video {
            self.lastVideoTS = rawTS
            if self.isPaused { return }
            if let began = self.pauseBeganTS {
              let delta = CMTimeSubtract(rawTS, began)
              if delta.seconds > 0 { self.pausedOffset = CMTimeAdd(self.pausedOffset, delta) }
              self.pauseBeganTS = nil
            }
            guard let adj = self.adjustSampleTime(sb, offset: self.pausedOffset) else { return }
            let ts = CMSampleBufferGetPresentationTimeStamp(adj)
            if !self.started && writer.status == .unknown {
              writer.startWriting(); writer.startSession(atSourceTime: ts); self.started = true
            }
            if self.started, let vi = self.vInput, vi.isReadyForMoreMediaData, writer.status == .writing {
              vi.append(adj)
            }
          } else if type == .audioApp, !self.isPaused, self.pauseBeganTS == nil, self.started {
            guard let adj = self.adjustSampleTime(sb, offset: self.pausedOffset) else { return }
            if let ai = self.aInput, ai.isReadyForMoreMediaData, writer.status == .writing {
              ai.append(adj)
            }
          }
        }
      }, completionHandler: { [weak self] err in
        self?.writeQueue.async {
          if let err = err {
            self?.isStarting = false
            self?.cleanupLocked()
            DispatchQueue.main.async { result(FlutterError(code: "START_ERR", message: err.localizedDescription, details: nil)) }
          } else {
            self?.isStarting = false
            self?.isRecording = true
            DispatchQueue.main.async {
              self?.elapsedSec = 0
              self?.showFloatingControls(true)
              self?.floatingWin?.updateState(isPaused: false, seconds: 0)
              self?.nativeTimer?.invalidate()
              self?.nativeTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                self.writeQueue.async {
                  guard self.isRecording, !self.isPaused else { return }
                  DispatchQueue.main.async {
                    self.elapsedSec += 1
                    self.floatingWin?.updateState(isPaused: false, seconds: self.elapsedSec)
                    self.channel?.invokeMethod("onFloatingStateChanged", arguments: [
                      "isRecording": true, "isPaused": false, "seconds": self.elapsedSec
                    ])
                  }
                }
              }
              result(true)
            }
          }
        }
      })
    }
  }

  private func stopRec(cropNorm: [String: Double]?, result: @escaping FlutterResult) {
    showFloatingControls(false)
    writeQueue.async { [weak self] in
      guard let self = self, self.isRecording else {
        DispatchQueue.main.async { result(FlutterError(code: "NOT_REC", message: "Chưa bật ghi hình.", details: nil)) }
        return
      }
      self.isRecording = false
      self.isStarting = false
      self.isPaused = false
      RPScreenRecorder.shared().stopCapture { [weak self] err in
        guard let self = self else { return }
        self.writeQueue.async {
          if let err = err {
            self.cleanupLocked()
            DispatchQueue.main.async { result(FlutterError(code: "STOP_ERR", message: err.localizedDescription, details: nil)) }
            return
          }
          guard let w = self.writer, let url = self.rawURL, self.started, w.status == .writing else {
            self.cleanupLocked()
            DispatchQueue.main.async { result(FlutterError(code: "EMPTY", message: "Video quá ngắn, hãy quay ít nhất 1 giây.", details: nil)) }
            return
          }
          self.vInput?.markAsFinished(); self.aInput?.markAsFinished()
          self.writer = nil; self.vInput = nil; self.aInput = nil; self.rawURL = nil; self.started = false
          w.finishWriting { [weak self] in
            guard let self = self else { return }
            guard let crop = cropNorm else {
              DispatchQueue.main.async { result(url.path) }
              return
            }
            self.cropVideo(inputURL: url, cropNorm: crop) { cropped in
              if let cropped = cropped {
                try? FileManager.default.removeItem(at: url)
                DispatchQueue.main.async { result(cropped.path) }
              } else {
                DispatchQueue.main.async { result(url.path) }
              }
            }
          }
        }
      }
    }
  }

  private func cropVideo(inputURL: URL, cropNorm: [String: Double], done: @escaping (URL?) -> Void) {
    let asset = AVURLAsset(url: inputURL)
    guard let track = asset.tracks(withMediaType: .video).first else { done(nil); return }
    let tr = track.preferredTransform
    let rect = CGRect(origin: .zero, size: track.naturalSize).applying(tr)
    let sz = CGSize(width: abs(rect.width), height: abs(rect.height))

    let nx = max(0.0, min(0.95, cropNorm["x"] ?? 0.0))
    let ny = max(0.0, min(0.95, cropNorm["y"] ?? 0.0))
    let cw = floor((max(0.05, min(1.0 - nx, cropNorm["w"] ?? 1.0)) * sz.width) / 2) * 2
    let ch = floor((max(0.05, min(1.0 - ny, cropNorm["h"] ?? 1.0)) * sz.height) / 2) * 2
    guard cw >= 16, ch >= 16 else { done(nil); return }

    let comp = AVMutableVideoComposition()
    comp.renderSize = CGSize(width: cw, height: ch)
    comp.frameDuration = CMTime(value: 1, timescale: 30)
    let inst = AVMutableVideoCompositionInstruction()
    inst.timeRange = CMTimeRange(start: .zero, duration: asset.duration)
    let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: track)
    let shift = CGAffineTransform(translationX: -rect.origin.x - floor(nx * sz.width), y: -rect.origin.y - floor(ny * sz.height))
    layer.setTransform(tr.concatenating(shift), at: .zero)
    inst.layerInstructions = [layer]; comp.instructions = [inst]

    let out = FileManager.default.temporaryDirectory.appendingPathComponent("rec_crop_\(Int(Date().timeIntervalSince1970 * 1000)).mp4")
    try? FileManager.default.removeItem(at: out)
    guard let exp = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHighestQuality) else { done(nil); return }
    exp.outputURL = out; exp.outputFileType = .mp4; exp.videoComposition = comp; exp.shouldOptimizeForNetworkUse = true
    exp.exportAsynchronously { done(exp.status == .completed ? out : nil) }
  }

  private func cancelRec(result: @escaping FlutterResult) {
    showFloatingControls(false)
    writeQueue.async { [weak self] in
      guard let self = self else { return }
      if self.isRecording {
        self.isRecording = false; self.isPaused = false
        RPScreenRecorder.shared().stopCapture { [weak self] _ in
          self?.writeQueue.async {
            self?.cleanupLocked()
            DispatchQueue.main.async { result(true) }
          }
        }
      } else {
        self.cleanupLocked()
        DispatchQueue.main.async { result(true) }
      }
    }
  }

  private func cleanupLocked() {
    writer = nil; vInput = nil; aInput = nil; started = false; isPaused = false
    if let u = rawURL { try? FileManager.default.removeItem(at: u); rawURL = nil }
  }
}

final class FloatingRecordWindow: UIWindow {
  private let pauseBtn = UIButton(type: .custom)
  private let pauseIcon = UILabel()
  private let pauseTime = UILabel()
  private let stopBtn = UIButton(type: .custom)
  var onPauseTap: (() -> Void)?
  var onStopTap: (() -> Void)?

  init() {
    let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    let b = scene?.screen.bounds ?? UIScreen.main.bounds
    let rect = CGRect(x: b.width - 236, y: 64, width: 220, height: 38)
    if let scene = scene {
      super.init(windowScene: scene)
      self.frame = rect
    } else {
      super.init(frame: rect)
    }
    windowLevel = UIWindow.Level(rawValue: 10_000_000)
    backgroundColor = .clear
    let vc = UIViewController()
    vc.view.backgroundColor = .clear
    rootViewController = vc

    let pill = UIView(frame: bounds)
    pill.layer.cornerRadius = 19
    pill.backgroundColor = UIColor.black.withAlphaComponent(0.78)
    pill.layer.borderWidth = 1
    pill.layer.borderColor = UIColor.white.withAlphaComponent(0.28).cgColor

    pauseBtn.frame = CGRect(x: 4, y: 3, width: 104, height: 32)
    pauseBtn.layer.cornerRadius = 16
    pauseBtn.backgroundColor = UIColor.darkGray.withAlphaComponent(0.72)
    pauseBtn.addTarget(self, action: #selector(handlePause), for: .touchUpInside)

    pauseIcon.frame = CGRect(x: 14, y: 0, width: 22, height: 32)
    pauseIcon.textAlignment = .center
    pauseIcon.textColor = .white
    pauseIcon.font = .systemFont(ofSize: 13, weight: .bold)
    pauseIcon.text = "⏸"
    pauseIcon.isUserInteractionEnabled = false

    pauseTime.frame = CGRect(x: 36, y: 0, width: 58, height: 32)
    pauseTime.textAlignment = .left
    pauseTime.textColor = .white
    pauseTime.font = .monospacedDigitSystemFont(ofSize: 13, weight: .semibold)
    pauseTime.text = "00:00"
    pauseTime.isUserInteractionEnabled = false

    pauseBtn.addSubview(pauseIcon)
    pauseBtn.addSubview(pauseTime)

    stopBtn.frame = CGRect(x: 112, y: 3, width: 104, height: 32)
    stopBtn.layer.cornerRadius = 16
    stopBtn.backgroundColor = UIColor.systemRed.withAlphaComponent(0.92)
    stopBtn.setTitleColor(.white, for: .normal)
    stopBtn.titleLabel?.font = .systemFont(ofSize: 12.5, weight: .bold)
    stopBtn.setTitle("■ Xong", for: .normal)
    stopBtn.addTarget(self, action: #selector(handleStop), for: .touchUpInside)

    pill.addSubview(pauseBtn)
    pill.addSubview(stopBtn)
    let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
    pill.addGestureRecognizer(pan)
    vc.view.addSubview(pill)
  }

  required init?(coder: NSCoder) { nil }

  func updateState(isPaused: Bool, seconds: Int) {
    let m = String(format: "%02d", seconds / 60)
    let s = String(format: "%02d", seconds % 60)
    pauseTime.text = "\(m):\(s)"
    if isPaused {
      pauseBtn.backgroundColor = UIColor.systemOrange.withAlphaComponent(0.92)
      pauseIcon.text = "▶"
    } else {
      pauseBtn.backgroundColor = UIColor.darkGray.withAlphaComponent(0.72)
      pauseIcon.text = "⏸"
    }
  }

  @objc private func handlePause() { onPauseTap?() }
  @objc private func handleStop() { onStopTap?() }

  @objc private func handlePan(_ g: UIPanGestureRecognizer) {
    let superBounds = windowScene?.screen.bounds ?? UIScreen.main.bounds
    let t = g.translation(in: self)
    var f = frame.offsetBy(dx: t.x, dy: t.y)
    f.origin.x = max(8, min(superBounds.width - f.width - 8, f.origin.x))
    f.origin.y = max(24, min(superBounds.height - f.height - 24, f.origin.y))
    frame = f
    g.setTranslation(.zero, in: self)
  }
}
