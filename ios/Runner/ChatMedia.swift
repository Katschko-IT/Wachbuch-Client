import AVFoundation
import Flutter

/// Verkleinert Videos für den Chat (ADR-0003): immer neu kodiert als H.264/AAC, ohne Metadaten
/// des Originals und damit ohne Aufnahmeort. Gegenstück: `lib/services/chat_media_device.dart`.
enum ChatMedia {
  private static var job: ChatMediaJob?

  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "de.katschko.staffeta/media", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "compressVideo":
        guard job == nil else {
          return result(FlutterError(code: "busy", message: nil, details: nil))
        }
        guard let args = call.arguments as? [String: Any],
          let input = args["input"] as? String, let output = args["output"] as? String,
          let shortSide = args["shortSide"] as? Int,
          let maxDurationMs = args["maxDurationMs"] as? Int,
          let videoBitrate = args["videoBitrate"] as? Int
        else {
          return result(FlutterError(code: "failed", message: "Angaben fehlen.", details: nil))
        }
        let current = ChatMediaJob(
          input: URL(fileURLWithPath: input), output: URL(fileURLWithPath: output),
          shortSide: CGFloat(shortSide), maxDurationMs: maxDurationMs, videoBitrate: videoBitrate)
        job = current
        current.start(
          progress: { value in
            DispatchQueue.main.async { channel.invokeMethod("progress", arguments: value) }
          },
          completion: { info, code in
            DispatchQueue.main.async {
              job = nil
              if let info = info { return result(info) }
              try? FileManager.default.removeItem(atPath: output)
              result(FlutterError(code: code, message: nil, details: nil))
            }
          })
      case "cancel":
        job?.cancel()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

private final class ChatMediaJob {
  private static let audioBitrate = 96_000
  /// Etwas unter 1/30 s, damit bei 30 Bildern je Sekunde keines wegfällt.
  private static let minFrameSeconds = 0.030

  private let input: URL
  private let output: URL
  private let shortSide: CGFloat
  private let maxDurationMs: Int
  private let videoBitrate: Int
  private let queue = DispatchQueue(label: "de.katschko.staffeta.media")
  private var reader: AVAssetReader?
  private var completion: (([String: Any]?, String) -> Void)?

  init(input: URL, output: URL, shortSide: CGFloat, maxDurationMs: Int, videoBitrate: Int) {
    self.input = input
    self.output = output
    self.shortSide = shortSide
    self.maxDurationMs = maxDurationMs
    self.videoBitrate = videoBitrate
  }

  func cancel() {
    queue.async {
      self.reader?.cancelReading()
      self.settle(nil, "cancelled")
    }
  }

  /// Antwortet genau einmal; nur auf `queue` aufrufen.
  private func settle(_ info: [String: Any]?, _ code: String) {
    completion?(info, code)
    completion = nil
  }

  /// `completion` bekommt entweder die Angaben zum Ergebnis oder einen Fehlercode.
  func start(
    progress: @escaping (Double) -> Void,
    completion: @escaping ([String: Any]?, String) -> Void
  ) {
    queue.async {
      self.completion = completion
      do {
        try self.run(progress: progress)
      } catch {
        self.settle(nil, "failed")
      }
    }
  }

  private func run(progress: @escaping (Double) -> Void) throws {
    let asset = AVURLAsset(url: input)
    guard let track = asset.tracks(withMediaType: .video).first,
      track.naturalSize.width >= 2, track.naturalSize.height >= 2, asset.duration.seconds > 0
    else { return settle(nil, "unsupported") }

    // Nie vergrößern; H.264 verlangt gerade Kantenlängen.
    let size = track.naturalSize
    let scale = min(1, shortSide / min(size.width, size.height))
    let width = max(2, Int((size.width * scale / 2).rounded()) * 2)
    let height = max(2, Int((size.height * scale / 2).rounded()) * 2)
    let duration = min(
      asset.duration, CMTime(value: CMTimeValue(maxDurationMs), timescale: 1000))

    let reader = try AVAssetReader(asset: asset)
    self.reader = reader
    reader.timeRange = CMTimeRange(start: .zero, duration: duration)
    let writer = try AVAssetWriter(outputURL: output, fileType: .mp4)
    writer.metadata = []
    writer.shouldOptimizeForNetworkUse = true

    let videoOutput = AVAssetReaderTrackOutput(
      track: track,
      outputSettings: [
        kCVPixelBufferPixelFormatTypeKey as String:
          kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
      ])
    let videoInput = AVAssetWriterInput(
      mediaType: .video,
      outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: width,
        AVVideoHeightKey: height,
        AVVideoColorPropertiesKey: [
          AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
          AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
          AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2,
        ],
        AVVideoCompressionPropertiesKey: [
          AVVideoAverageBitRateKey: videoBitrate,
          AVVideoProfileLevelKey: AVVideoProfileLevelH264MainAutoLevel,
        ],
      ])
    videoInput.transform = track.preferredTransform

    var pairs = [(videoInput, videoOutput)]
    if let audio = asset.tracks(withMediaType: .audio).first {
      let audioOutput = AVAssetReaderTrackOutput(
        track: audio,
        outputSettings: [
          AVFormatIDKey: kAudioFormatLinearPCM,
          AVSampleRateKey: 44_100,
          AVNumberOfChannelsKey: 2,
          AVLinearPCMBitDepthKey: 16,
          AVLinearPCMIsFloatKey: false,
          AVLinearPCMIsBigEndianKey: false,
          AVLinearPCMIsNonInterleaved: false,
        ])
      let audioInput = AVAssetWriterInput(
        mediaType: .audio,
        outputSettings: [
          AVFormatIDKey: kAudioFormatMPEG4AAC,
          AVSampleRateKey: 44_100,
          AVNumberOfChannelsKey: 2,
          AVEncoderBitRateKey: ChatMediaJob.audioBitrate,
        ])
      pairs.append((audioInput, audioOutput))
    }
    for (input, output) in pairs {
      guard reader.canAdd(output), writer.canAdd(input) else {
        return settle(nil, "unsupported")
      }
      output.alwaysCopiesSampleData = false
      input.expectsMediaDataInRealTime = false
      reader.add(output)
      writer.add(input)
    }
    guard reader.startReading(), writer.startWriting() else { return settle(nil, "failed") }
    writer.startSession(atSourceTime: .zero)

    // Je Spur eine eigene Warteschlange, sonst blockieren sich Bild und Ton.
    let group = DispatchGroup()
    for (index, pair) in pairs.enumerated() {
      let (input, output) = pair
      let isVideo = index == 0
      var lastFrame = -1.0
      var lastProgress = 0.0
      group.enter()
      input.requestMediaDataWhenReady(on: DispatchQueue(label: "de.katschko.staffeta.media.\(index)")) {
        while input.isReadyForMoreMediaData {
          guard let sample = output.copyNextSampleBuffer() else {
            input.markAsFinished()
            group.leave()
            return
          }
          if isVideo {
            let time = CMSampleBufferGetPresentationTimeStamp(sample).seconds
            if lastFrame >= 0, time - lastFrame < ChatMediaJob.minFrameSeconds { continue }
            lastFrame = time
            let value = min(1, time / duration.seconds)
            if value - lastProgress >= 0.02 {
              lastProgress = value
              progress(value)
            }
          }
          if !input.append(sample) {
            reader.cancelReading()
            input.markAsFinished()
            group.leave()
            self.queue.async { self.settle(nil, "failed") }
            return
          }
        }
      }
    }

    group.notify(queue: queue) {
      guard reader.status == .completed, writer.status == .writing else {
        writer.cancelWriting()
        return self.settle(nil, "failed")
      }
      writer.finishWriting {
        let turned = abs(track.preferredTransform.b) > abs(track.preferredTransform.a)
        let info: [String: Any] = [
          "width": turned ? height : width,
          "height": turned ? width : height,
          "durationMs": Int(CMTimeConvertScale(
            AVURLAsset(url: self.output).duration, timescale: 1000, method: .default).value),
          "sourceDurationMs": Int(CMTimeConvertScale(
            asset.duration, timescale: 1000, method: .default).value),
        ]
        let ok = writer.status == .completed
        self.queue.async { self.settle(ok ? info : nil, "failed") }
      }
    }
  }
}
