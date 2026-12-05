import AVFoundation
import Flutter
import PDFKit
import PhotosUI
import UIKit
import UniformTypeIdentifiers
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "DavaZekasiCameraPlugin") {
      let factory = NativeCameraViewFactory(messenger: registrar.messenger())
      registrar.register(factory, withId: "dava_zekasi/native_camera")
    }
  }
}

class CameraSessionManager: NSObject, AVCapturePhotoCaptureDelegate {
  static let shared = CameraSessionManager()

  let session = AVCaptureSession()
  private let photoOutput = AVCapturePhotoOutput()
  private let sessionQueue = DispatchQueue(label: "dava_zekasi.camera.queue")
  private var currentPosition: AVCaptureDevice.Position = .back
  private var isConfigured = false
  private var isTorchOn = false
  private var isRequestingAccess = false
  private var pendingStartCompletions: [(Bool) -> Void] = []
  private var photoCaptureCompletion: ((String?) -> Void)?

  func start(completion: ((Bool) -> Void)? = nil) {
    let status = AVCaptureDevice.authorizationStatus(for: .video)
    switch status {
    case .authorized:
      configureAndRun(completion: completion)
    case .notDetermined:
      DispatchQueue.main.async {
        if let cb = completion {
          self.pendingStartCompletions.append(cb)
        }
        guard !self.isRequestingAccess else { return }
        self.isRequestingAccess = true
        AVCaptureDevice.requestAccess(for: .video) { granted in
          DispatchQueue.main.async {
            self.isRequestingAccess = false
            let callbacks = self.pendingStartCompletions
            self.pendingStartCompletions.removeAll()
            if granted {
              self.configureAndRun { ok in
                for cb in callbacks { cb(ok) }
              }
            } else {
              for cb in callbacks { cb(false) }
            }
          }
        }
      }
    default:
      DispatchQueue.main.async { completion?(false) }
    }
  }

  private func configureAndRun(completion: ((Bool) -> Void)?) {
    sessionQueue.async {
      if !self.isConfigured {
        self.session.beginConfiguration()
        self.session.sessionPreset = .photo
        let ok = self.setupInput(for: self.currentPosition)
        if self.session.canAddOutput(self.photoOutput) {
          self.session.addOutput(self.photoOutput)
        }
        self.session.commitConfiguration()
        self.isConfigured = ok
      }
      if self.isConfigured && !self.session.isRunning {
        self.session.startRunning()
      }
      let running = self.session.isRunning
      DispatchQueue.main.async {
        completion?(running)
      }
    }
  }

  @discardableResult
  private func setupInput(for position: AVCaptureDevice.Position) -> Bool {
    for input in session.inputs {
      session.removeInput(input)
    }
    guard
      let device = AVCaptureDevice.default(
        .builtInWideAngleCamera,
        for: .video,
        position: position
      ) ?? AVCaptureDevice.default(for: .video),
      let input = try? AVCaptureDeviceInput(device: device),
      session.canAddInput(input)
    else {
      return false
    }
    session.addInput(input)
    return true
  }

  func switchCamera(completion: ((String) -> Void)? = nil) {
    sessionQueue.async {
      let nextPosition: AVCaptureDevice.Position = (self.currentPosition == .back) ? .front : .back
      self.session.beginConfiguration()
      if self.setupInput(for: nextPosition) {
        self.currentPosition = nextPosition
      }
      self.session.commitConfiguration()
      let posName = (self.currentPosition == .front) ? "front" : "back"
      DispatchQueue.main.async {
        completion?(posName)
      }
    }
  }

  func setTorch(enabled: Bool) -> Bool {
    guard
      let device = AVCaptureDevice.default(
        .builtInWideAngleCamera,
        for: .video,
        position: currentPosition
      ),
      device.hasTorch
    else {
      return false
    }
    do {
      try device.lockForConfiguration()
      device.torchMode = enabled ? .on : .off
      device.unlockForConfiguration()
      isTorchOn = enabled
      return isTorchOn
    } catch {
      return false
    }
  }

  func capturePhoto(completion: @escaping (String?) -> Void) {
    sessionQueue.async {
      guard self.session.isRunning else {
        DispatchQueue.main.async { completion(nil) }
        return
      }
      self.photoCaptureCompletion = completion
      let settings = AVCapturePhotoSettings()
      self.photoOutput.capturePhoto(with: settings, delegate: self)
    }
  }

  func photoOutput(
    _ output: AVCapturePhotoOutput,
    didFinishProcessingPhoto photo: AVCapturePhoto,
    error: Error?
  ) {
    guard error == nil, let data = photo.fileDataRepresentation() else {
      let cb = photoCaptureCompletion
      photoCaptureCompletion = nil
      DispatchQueue.main.async { cb?(nil) }
      return
    }
    let fileName = "scan_\(Int(Date().timeIntervalSince1970 * 1000)).jpg"
    let fileURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(fileName)
    do {
      try data.write(to: fileURL)
      let cb = photoCaptureCompletion
      photoCaptureCompletion = nil
      DispatchQueue.main.async { cb?(fileURL.path) }
    } catch {
      let cb = photoCaptureCompletion
      photoCaptureCompletion = nil
      DispatchQueue.main.async { cb?(nil) }
    }
  }

  func stop() {
    sessionQueue.async {
      if self.session.isRunning {
        _ = self.setTorch(enabled: false)
        self.session.stopRunning()
      }
    }
  }
}

class PreviewUIView: UIView {
  override class var layerClass: AnyClass {
    return AVCaptureVideoPreviewLayer.self
  }

  var videoPreviewLayer: AVCaptureVideoPreviewLayer {
    return layer as! AVCaptureVideoPreviewLayer
  }
}

class NativeCameraPlatformView: NSObject, FlutterPlatformView {
  private let previewView = PreviewUIView()

  init(frame: CGRect) {
    super.init()
    previewView.frame = frame
    previewView.backgroundColor = .black
    previewView.videoPreviewLayer.session = CameraSessionManager.shared.session
    previewView.videoPreviewLayer.videoGravity = .resizeAspectFill
    CameraSessionManager.shared.start()
  }

  func view() -> UIView {
    return previewView
  }
}

class NativePickerCoordinator: NSObject, UIDocumentPickerDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate, PHPickerViewControllerDelegate {
  static let shared = NativePickerCoordinator()
  private var pendingResult: FlutterResult?

  private func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    for scene in scenes {
      if let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController ?? scene.windows.first?.rootViewController {
        var top = root
        while let presented = top.presentedViewController {
          top = presented
        }
        return top
      }
    }
    return nil
  }

  func pickDocument(result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      guard let presenter = self.topViewController() else {
        result(nil)
        return
      }
      self.pendingResult = result
      let picker: UIDocumentPickerViewController
      if #available(iOS 14.0, *) {
        picker = UIDocumentPickerViewController(
          forOpeningContentTypes: [.pdf],
          asCopy: true
        )
      } else {
        picker = UIDocumentPickerViewController(documentTypes: ["com.adobe.pdf"], in: .import)
      }
      picker.delegate = self
      picker.allowsMultipleSelection = false
      presenter.present(picker, animated: true)
    }
  }

  func takePhotoWithCamera(result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
        result(
          FlutterError(
            code: "no_available_camera",
            message: "Bu cihazda kamera donanımı bulunamadı (Simülatör).",
            details: nil
          )
        )
        return
      }
      let authStatus = AVCaptureDevice.authorizationStatus(for: .video)
      switch authStatus {
      case .denied, .restricted:
        result(
          FlutterError(
            code: "camera_access_denied",
            message: "Kamera izni reddedildi, lütfen uygulama ayarlarından izin verin.",
            details: nil
          )
        )
      case .notDetermined:
        AVCaptureDevice.requestAccess(for: .video) { granted in
          DispatchQueue.main.async {
            if granted {
              self.presentCameraPicker(result: result)
            } else {
              result(
                FlutterError(
                  code: "camera_access_denied",
                  message: "Kamera izni reddedildi, lütfen uygulama ayarlarından izin verin.",
                  details: nil
                )
              )
            }
          }
        }
      case .authorized:
        self.presentCameraPicker(result: result)
      @unknown default:
        self.presentCameraPicker(result: result)
      }
    }
  }

  private func presentCameraPicker(result: @escaping FlutterResult) {
    guard let presenter = self.topViewController() else {
      result(nil)
      return
    }
    self.pendingResult = result
    let picker = UIImagePickerController()
    picker.sourceType = .camera
    picker.delegate = self
    presenter.present(picker, animated: true)
  }

  func recognizeTextFromPath(_ path: String, result: @escaping FlutterResult) {
    DispatchQueue.global(qos: .userInitiated).async {
      let url = URL(fileURLWithPath: path)
      guard let data = try? Data(contentsOf: url), let image = UIImage(data: data) else {
        DispatchQueue.main.async {
          result("")
        }
        return
      }
      let text = Self.recognizeText(from: image)
      DispatchQueue.main.async {
        result(text)
      }
    }
  }

  func shareText(_ text: String, result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      guard let presenter = self.topViewController() else {
        result(false)
        return
      }
      let activityVC = UIActivityViewController(
        activityItems: [text],
        applicationActivities: nil
      )
      if let popover = activityVC.popoverPresentationController {
        popover.sourceView = presenter.view
        popover.sourceRect = CGRect(
          x: presenter.view.bounds.midX,
          y: presenter.view.bounds.midY,
          width: 0,
          height: 0
        )
        popover.permittedArrowDirections = []
      }
      presenter.present(activityVC, animated: true) {
        result(true)
      }
    }
  }

  func pickImage(result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      guard let presenter = self.topViewController() else {
        result(nil)
        return
      }
      self.pendingResult = result
      if #available(iOS 14.0, *) {
        var config = PHPickerConfiguration()
        config.selectionLimit = 1
        config.filter = .images
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = self
        presenter.present(picker, animated: true)
      } else if UIImagePickerController.isSourceTypeAvailable(.photoLibrary) {
        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary
        picker.delegate = self
        presenter.present(picker, animated: true)
      } else {
        self.pendingResult = nil
        result(nil)
      }
    }
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    guard let url = urls.first else {
      pendingResult?(nil)
      pendingResult = nil
      return
    }
    let secured = url.startAccessingSecurityScopedResource()
    defer {
      if secured { url.stopAccessingSecurityScopedResource() }
    }

    let fileName = url.lastPathComponent
    var pageCount = 1
    var extractedText = ""
    var previewImagePath = ""
    var localFilePath = url.path

    let tempCopyURL = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("picked_\(Int(Date().timeIntervalSince1970 * 1000))_\(fileName)")
    if let rawData = try? Data(contentsOf: url) {
      if (try? rawData.write(to: tempCopyURL)) != nil {
        localFilePath = tempCopyURL.path
      }
    }

    if url.pathExtension.lowercased() == "pdf", let pdf = PDFDocument(url: url) {
      pageCount = max(1, pdf.pageCount)
      var fullTextParts: [String] = []
      for i in 0..<min(pdf.pageCount, 10) {
        if let pageText = pdf.page(at: i)?.string,
           !pageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
          fullTextParts.append(pageText)
        }
      }
      extractedText = fullTextParts.joined(separator: "\n\n")

      if let firstPage = pdf.page(at: 0) {
        let pageRect = firstPage.bounds(for: .mediaBox)
        let renderer = UIGraphicsImageRenderer(size: pageRect.size)
        let img = renderer.image { ctx in
          UIColor.white.set()
          ctx.fill(pageRect)
          ctx.cgContext.translateBy(x: 0.0, y: pageRect.size.height)
          ctx.cgContext.scaleBy(x: 1.0, y: -1.0)
          firstPage.draw(with: .mediaBox, to: ctx.cgContext)
        }
        if let data = img.jpegData(compressionQuality: 0.82) {
          let thumbURL = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("pdf_thumb_\(Int(Date().timeIntervalSince1970 * 1000)).jpg")
          if (try? data.write(to: thumbURL)) != nil {
            previewImagePath = thumbURL.path
          }
        }
      }
    } else if ["jpg", "jpeg", "png", "heic"].contains(url.pathExtension.lowercased()) {
      if let data = try? Data(contentsOf: url), let img = UIImage(data: data), let jpg = img.jpegData(compressionQuality: 0.85) {
        let dest = URL(fileURLWithPath: NSTemporaryDirectory())
          .appendingPathComponent("doc_img_\(Int(Date().timeIntervalSince1970 * 1000)).jpg")
        if (try? jpg.write(to: dest)) != nil {
          previewImagePath = dest.path
          localFilePath = dest.path
        }
        extractedText = Self.recognizeText(from: img)
      }
    } else if let text = try? String(contentsOf: url, encoding: .utf8) {
      extractedText = text
    }

    pendingResult?([
      "name": fileName,
      "path": localFilePath,
      "imagePath": previewImagePath,
      "pageCount": pageCount,
      "excerpt": extractedText
    ])
    pendingResult = nil
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    pendingResult?(nil)
    pendingResult = nil
  }

  @available(iOS 14.0, *)
  func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
    picker.dismiss(animated: true)
    guard let item = results.first else {
      pendingResult?(nil)
      pendingResult = nil
      return
    }
    let suggestedName = item.itemProvider.suggestedName ?? "Galeri_Evrak_\(Int(Date().timeIntervalSince1970))"
    if item.itemProvider.canLoadObject(ofClass: UIImage.self) {
      item.itemProvider.loadObject(ofClass: UIImage.self) { object, _ in
        var savedPath = ""
        if let image = object as? UIImage {
          if let data = image.jpegData(compressionQuality: 0.85) {
            let fileURL = URL(fileURLWithPath: NSTemporaryDirectory())
              .appendingPathComponent("gallery_\(Int(Date().timeIntervalSince1970 * 1000)).jpg")
            if (try? data.write(to: fileURL)) != nil {
              savedPath = fileURL.path
            }
          }
        }
        DispatchQueue.main.async {
          self.pendingResult?([
            "name": "\(suggestedName).jpg",
            "path": savedPath,
            "imagePath": savedPath,
            "pageCount": 1,
            "excerpt": ""
          ])
          self.pendingResult = nil
        }
      }
    } else {
      pendingResult?(nil)
      pendingResult = nil
    }
  }

  static func recognizeText(from image: UIImage) -> String {
    guard let cgImage = image.cgImage else { return "" }
    var recognizedLines: [String] = []
    let request = VNRecognizeTextRequest { req, _ in
      guard let observations = req.results as? [VNRecognizedTextObservation] else { return }
      for obs in observations {
        if let top = obs.topCandidates(1).first {
          recognizedLines.append(top.string)
        }
      }
    }
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = true
    let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
    try? handler.perform([request])
    return recognizedLines.joined(separator: "\n")
  }

  func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
    picker.dismiss(animated: true)
    var name = "Kamera_Evrak_\(Int(Date().timeIntervalSince1970)).jpg"
    if let imgUrl = info[.imageURL] as? URL {
      name = imgUrl.lastPathComponent
    }
    var savedPath = ""
    if let image = info[.originalImage] as? UIImage {
      if let data = image.jpegData(compressionQuality: 0.85) {
        let fileURL = URL(fileURLWithPath: NSTemporaryDirectory())
          .appendingPathComponent("camera_\(Int(Date().timeIntervalSince1970 * 1000)).jpg")
        if (try? data.write(to: fileURL)) != nil {
          savedPath = fileURL.path
        }
      }
    }
    pendingResult?([
      "name": name,
      "path": savedPath,
      "imagePath": savedPath,
      "pageCount": 1,
      "excerpt": ""
    ])
    pendingResult = nil
  }

  func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
    picker.dismiss(animated: true)
    pendingResult?(nil)
    pendingResult = nil
  }
}

class NativeCameraViewFactory: NSObject, FlutterPlatformViewFactory {
  private let channel: FlutterMethodChannel

  init(messenger: FlutterBinaryMessenger) {
    self.channel = FlutterMethodChannel(
      name: "dava_zekasi/camera_control",
      binaryMessenger: messenger
    )
    super.init()

    self.channel.setMethodCallHandler { call, result in
      switch call.method {
      case "startCamera":
        CameraSessionManager.shared.start { ok in
          result(ok)
        }
      case "switchCamera":
        CameraSessionManager.shared.switchCamera { pos in
          result(pos)
        }
      case "setFlash":
        let args = call.arguments as? [String: Any]
        let enable = args?["enabled"] as? Bool ?? false
        let state = CameraSessionManager.shared.setTorch(enabled: enable)
        result(state)
      case "capturePhoto":
        CameraSessionManager.shared.capturePhoto { path in
          result(path)
        }
      case "stopCamera":
        CameraSessionManager.shared.stop()
        result(true)
      case "pickDocument":
        NativePickerCoordinator.shared.pickDocument(result: result)
      case "pickImage":
        NativePickerCoordinator.shared.pickImage(result: result)
      case "takePhotoWithCamera":
        NativePickerCoordinator.shared.takePhotoWithCamera(result: result)
      case "recognizeTextFromPath":
        let args = call.arguments as? [String: Any]
        let path = args?["path"] as? String ?? ""
        NativePickerCoordinator.shared.recognizeTextFromPath(path, result: result)
      case "shareText":
        let args = call.arguments as? [String: Any]
        let text = args?["text"] as? String ?? ""
        NativePickerCoordinator.shared.shareText(text, result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    return NativeCameraPlatformView(frame: frame)
  }
}
