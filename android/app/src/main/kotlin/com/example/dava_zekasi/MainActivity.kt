package com.example.dava_zekasi

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageFormat
import android.graphics.Matrix
import android.graphics.SurfaceTexture
import android.graphics.pdf.PdfRenderer
import androidx.core.content.FileProvider
import androidx.exifinterface.media.ExifInterface
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CameraMetadata
import android.hardware.camera2.CaptureRequest
import android.media.ImageReader
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.util.Size
import android.view.Surface
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.renderer.FlutterRenderer
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry
import java.io.File
import java.io.FileOutputStream
import kotlin.math.max

class MainActivity : FlutterActivity() {
    private val channelName = "dava_zekasi/camera_control"
    private var pendingPickerResult: MethodChannel.Result? = null
    private var pendingPermResult: MethodChannel.Result? = null
    private var pendingCaptureResult: MethodChannel.Result? = null
    private val reqPickDoc = 9001
    private val reqPickImg = 9002
    private val reqCameraPerm = 9003
    private val reqTakePhoto = 9004
    private val reqTakePhotoPerm = 9005
    private var currentCameraPhotoFile: File? = null

    private var flutterRenderer: FlutterRenderer? = null
    private var surfaceTextureEntry: TextureRegistry.SurfaceTextureEntry? = null
    private var previewSurface: Surface? = null
    private var imageReader: ImageReader? = null
    private var cameraDevice: CameraDevice? = null
    private var captureSession: CameraCaptureSession? = null
    private var previewRequestBuilder: CaptureRequest.Builder? = null
    private var previewSize: Size = Size(1280, 720)
    private var sensorOrientation: Int = 90
    private var useFrontCamera: Boolean = false
    private var isFlashOn: Boolean = false
    private var backgroundThread: HandlerThread? = null
    private var backgroundHandler: Handler? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterRenderer = flutterEngine.renderer

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startCamera" -> {
                        if (hasCameraPermission()) {
                            ensureTextureEntry()
                            openCamera()
                            result.success(true)
                        } else {
                            pendingPermResult = result
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                requestPermissions(arrayOf(Manifest.permission.CAMERA), reqCameraPerm)
                            } else {
                                result.success(false)
                            }
                        }
                    }
                    "getTextureId" -> {
                        val entry = ensureTextureEntry()
                        result.success(entry?.id())
                    }
                    "switchCamera" -> {
                        useFrontCamera = !useFrontCamera
                        isFlashOn = false
                        closeCameraDeviceOnly()
                        openCamera()
                        result.success(if (useFrontCamera) "front" else "back")
                    }
                    "setFlash" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val actual = setTorchEnabled(enabled)
                        result.success(actual)
                    }
                    "capturePhoto" -> {
                        captureStillPhoto(result)
                    }
                    "stopCamera" -> {
                        closeCameraAndReleaseTexture()
                        result.success(true)
                    }
                    "pickDocument" -> {
                        pendingPickerResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "application/pdf"
                        }
                        startActivityForResult(intent, reqPickDoc)
                    }
                    "pickImage" -> {
                        pendingPickerResult = result
                        val intent = Intent(
                            Intent.ACTION_PICK,
                            MediaStore.Images.Media.EXTERNAL_CONTENT_URI
                        )
                        startActivityForResult(intent, reqPickImg)
                    }
                    "takePhotoWithCamera" -> {
                        if (!packageManager.hasSystemFeature(PackageManager.FEATURE_CAMERA_ANY)) {
                            result.error(
                                "no_available_camera",
                                "Bu cihazda kamera donanımı bulunamadı (Simülatör).",
                                null
                            )
                        } else if (hasCameraPermission()) {
                            pendingPickerResult = result
                            launchSystemCameraCapture(result)
                        } else {
                            pendingPickerResult = result
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                requestPermissions(arrayOf(Manifest.permission.CAMERA), reqTakePhotoPerm)
                            } else {
                                result.error(
                                    "camera_access_denied",
                                    "Kamera izni reddedildi, lütfen uygulama ayarlarından izin verin.",
                                    null
                                )
                            }
                        }
                    }
                    "recognizeTextFromPath" -> {
                        val path = call.argument<String>("path") ?: ""
                        recognizeTextWithMlKit(path, result)
                    }
                    "readContentUriBytes" -> {
                        val uriString = call.argument<String>("uri") ?: ""
                        if (uriString.isEmpty()) {
                            result.success(null)
                        } else {
                            try {
                                val parsedUri = Uri.parse(uriString)
                                val bytes = contentResolver.openInputStream(parsedUri)?.use { it.readBytes() }
                                result.success(bytes)
                            } catch (_: Exception) {
                                result.success(null)
                            }
                        }
                    }
                    "shareText" -> {
                        val text = call.argument<String>("text") ?: ""
                        val sendIntent = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TEXT, text)
                        }
                        startActivity(Intent.createChooser(sendIntent, "Raporu Paylaş"))
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasCameraPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == reqCameraPerm) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            val res = pendingPermResult
            pendingPermResult = null
            if (granted) {
                ensureTextureEntry()
                openCamera()
                res?.success(true)
            } else {
                res?.success(false)
            }
        } else if (requestCode == reqTakePhotoPerm) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            val res = pendingPickerResult
            if (granted && res != null) {
                launchSystemCameraCapture(res)
            } else {
                pendingPickerResult = null
                res?.error(
                    "camera_access_denied",
                    "Kamera izni reddedildi, lütfen uygulama ayarlarından izin verin.",
                    null
                )
            }
        }
    }

    private fun launchSystemCameraCapture(result: MethodChannel.Result) {
        try {
            val photoFile = File(cacheDir, "raw_cam_${System.currentTimeMillis()}.jpg")
            currentCameraPhotoFile = photoFile
            val photoUri = FileProvider.getUriForFile(
                this,
                "${packageName}.fileprovider",
                photoFile
            )
            val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
                putExtra(MediaStore.EXTRA_OUTPUT, photoUri)
                addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivityForResult(intent, reqTakePhoto)
        } catch (e: Exception) {
            currentCameraPhotoFile = null
            pendingPickerResult = null
            result.error("camera_launch_failed", e.localizedMessage ?: "Kamera başlatılamadı.", null)
        }
    }

    private fun recognizeTextWithMlKit(path: String, result: MethodChannel.Result) {
        if (path.isBlank()) {
            result.success("")
            return
        }
        try {
            val imageUri = if (path.startsWith("content://") || path.startsWith("file://")) {
                Uri.parse(path)
            } else {
                val file = File(path)
                if (!file.exists()) {
                    result.success("")
                    return
                }
                Uri.fromFile(file)
            }
            val inputImage = InputImage.fromFilePath(this, imageUri)
            val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
            recognizer.process(inputImage)
                .addOnSuccessListener { visionText ->
                    recognizer.close()
                    result.success(visionText.text.trim())
                }
                .addOnFailureListener {
                    recognizer.close()
                    result.success("")
                }
        } catch (_: Exception) {
            result.success("")
        }
    }

    private fun ensureTextureEntry(): TextureRegistry.SurfaceTextureEntry? {
        if (surfaceTextureEntry == null) {
            surfaceTextureEntry = flutterRenderer?.createSurfaceTexture()
        }
        return surfaceTextureEntry
    }

    private fun startBackgroundThread() {
        if (backgroundThread != null) return
        backgroundThread = HandlerThread("DavaZekasiCameraThread").also {
            it.start()
            backgroundHandler = Handler(it.looper)
        }
    }

    private fun stopBackgroundThread() {
        backgroundThread?.quitSafely()
        try {
            backgroundThread?.join()
        } catch (_: InterruptedException) {
        }
        backgroundThread = null
        backgroundHandler = null
    }

    private fun openCamera() {
        if (!hasCameraPermission()) return
        if (cameraDevice != null) return
        val entry = ensureTextureEntry() ?: return
        startBackgroundThread()

        val manager = getSystemService(Context.CAMERA_SERVICE) as? CameraManager ?: return
        try {
            val targetFacing = if (useFrontCamera) {
                CameraCharacteristics.LENS_FACING_FRONT
            } else {
                CameraCharacteristics.LENS_FACING_BACK
            }

            var selectedCameraId: String? = null
            for (id in manager.cameraIdList) {
                val chars = manager.getCameraCharacteristics(id)
                val facing = chars.get(CameraCharacteristics.LENS_FACING)
                if (facing == targetFacing) {
                    selectedCameraId = id
                    sensorOrientation = chars.get(CameraCharacteristics.SENSOR_ORIENTATION) ?: 90
                    val map = chars.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)
                    val sizes = map?.getOutputSizes(SurfaceTexture::class.java)
                    if (!sizes.isNullOrEmpty()) {
                        previewSize = chooseOptimalSize(sizes)
                    }
                    break
                }
            }

            if (selectedCameraId == null && manager.cameraIdList.isNotEmpty()) {
                selectedCameraId = manager.cameraIdList[0]
            }
            val camId = selectedCameraId ?: return

            entry.surfaceTexture().setDefaultBufferSize(previewSize.width, previewSize.height)

            imageReader?.close()
            imageReader = ImageReader.newInstance(
                previewSize.width,
                previewSize.height,
                ImageFormat.JPEG,
                2
            ).apply {
                setOnImageAvailableListener({ reader ->
                    val image = try {
                        reader.acquireLatestImage()
                    } catch (_: Exception) {
                        null
                    } ?: return@setOnImageAvailableListener

                    var savedPath: String? = null
                    try {
                        val buffer = image.planes[0].buffer
                        val bytes = ByteArray(buffer.remaining())
                        buffer.get(bytes)
                        val outFile = File(cacheDir, "scan_${System.currentTimeMillis()}.jpg")
                        FileOutputStream(outFile).use { out ->
                            out.write(bytes)
                        }
                        savedPath = outFile.absolutePath
                    } catch (_: Exception) {
                    } finally {
                        image.close()
                    }

                    val cb = pendingCaptureResult
                    if (cb != null) {
                        pendingCaptureResult = null
                        mainHandler.post {
                            cb.success(savedPath)
                        }
                    }
                }, backgroundHandler)
            }

            manager.openCamera(
                camId,
                object : CameraDevice.StateCallback() {
                    override fun onOpened(camera: CameraDevice) {
                        cameraDevice = camera
                        createCameraPreviewSession()
                    }

                    override fun onDisconnected(camera: CameraDevice) {
                        camera.close()
                        cameraDevice = null
                    }

                    override fun onError(camera: CameraDevice, error: Int) {
                        camera.close()
                        cameraDevice = null
                    }
                },
                backgroundHandler
            )
        } catch (_: SecurityException) {
        } catch (_: Exception) {
        }
    }

    private fun chooseOptimalSize(choices: Array<Size>): Size {
        var best = choices[0]
        for (size in choices) {
            if (size.width in 720..1920 && size.height in 720..1920) {
                if (size.width * size.height > best.width * best.height) {
                    best = size
                }
            }
        }
        return best
    }

    private fun createCameraPreviewSession() {
        val camera = cameraDevice ?: return
        val entry = surfaceTextureEntry ?: return
        val readerSurface = imageReader?.surface

        try {
            val texture = entry.surfaceTexture()
            texture.setDefaultBufferSize(previewSize.width, previewSize.height)
            previewSurface?.release()
            val surface = Surface(texture)
            previewSurface = surface

            val builder = camera.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW)
            builder.addTarget(surface)
            builder.set(
                CaptureRequest.CONTROL_AF_MODE,
                CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_PICTURE
            )
            previewRequestBuilder = builder

            val targets = mutableListOf(surface)
            if (readerSurface != null) {
                targets.add(readerSurface)
            }

            camera.createCaptureSession(
                targets,
                object : CameraCaptureSession.StateCallback() {
                    override fun onConfigured(session: CameraCaptureSession) {
                        if (cameraDevice == null) return
                        captureSession = session
                        try {
                            session.setRepeatingRequest(builder.build(), null, backgroundHandler)
                        } catch (_: Exception) {
                        }
                    }

                    override fun onConfigureFailed(session: CameraCaptureSession) {}
                },
                backgroundHandler
            )
        } catch (_: Exception) {
        }
    }

    private fun setTorchEnabled(enabled: Boolean): Boolean {
        if (useFrontCamera) return false
        val session = captureSession ?: return false
        val builder = previewRequestBuilder ?: return false
        return try {
            builder.set(
                CaptureRequest.FLASH_MODE,
                if (enabled) CameraMetadata.FLASH_MODE_TORCH else CameraMetadata.FLASH_MODE_OFF
            )
            session.setRepeatingRequest(builder.build(), null, backgroundHandler)
            isFlashOn = enabled
            isFlashOn
        } catch (_: Exception) {
            false
        }
    }

    private fun captureStillPhoto(result: MethodChannel.Result) {
        val camera = cameraDevice
        val session = captureSession
        val readerSurface = imageReader?.surface
        if (camera == null || session == null || readerSurface == null) {
            result.success(null)
            return
        }

        pendingCaptureResult = result
        try {
            val captureBuilder = camera.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE)
            captureBuilder.addTarget(readerSurface)
            captureBuilder.set(
                CaptureRequest.CONTROL_AF_MODE,
                CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_PICTURE
            )
            captureBuilder.set(CaptureRequest.JPEG_ORIENTATION, sensorOrientation)
            if (isFlashOn && !useFrontCamera) {
                captureBuilder.set(CaptureRequest.FLASH_MODE, CameraMetadata.FLASH_MODE_TORCH)
            }
            session.capture(captureBuilder.build(), null, backgroundHandler)

            mainHandler.postDelayed({
                val cb = pendingCaptureResult
                if (cb != null) {
                    pendingCaptureResult = null
                    cb.success(null)
                }
            }, 2200)
        } catch (_: Exception) {
            pendingCaptureResult = null
            result.success(null)
        }
    }

    private fun closeCameraDeviceOnly() {
        try {
            captureSession?.close()
        } catch (_: Exception) {
        }
        captureSession = null

        try {
            cameraDevice?.close()
        } catch (_: Exception) {
        }
        cameraDevice = null
        previewRequestBuilder = null

        try {
            imageReader?.close()
        } catch (_: Exception) {
        }
        imageReader = null

        try {
            previewSurface?.release()
        } catch (_: Exception) {
        }
        previewSurface = null
    }

    private fun closeCameraAndReleaseTexture() {
        closeCameraDeviceOnly()
        try {
            surfaceTextureEntry?.release()
        } catch (_: Exception) {
        }
        surfaceTextureEntry = null
        stopBackgroundThread()
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == reqTakePhoto) {
            val res = pendingPickerResult
            pendingPickerResult = null
            val rawFile = currentCameraPhotoFile
            currentCameraPhotoFile = null
            if (resultCode != Activity.RESULT_OK) {
                try {
                    rawFile?.delete()
                } catch (_: Exception) {
                }
                res?.success(null)
                return
            }
            val fileName = "Kamera_Evrak_${System.currentTimeMillis()}.jpg"
            var savedPath = ""
            if (rawFile != null && rawFile.exists() && rawFile.length() > 0) {
                savedPath = saveOptimizedImageFromFile(rawFile, fileName)
                try {
                    rawFile.delete()
                } catch (_: Exception) {
                }
            } else {
                val dataUri = data?.data
                val bmp = data?.extras?.get("data") as? Bitmap
                if (dataUri != null) {
                    savedPath = saveOptimizedImageFromUri(dataUri, fileName)
                } else if (bmp != null) {
                    try {
                        val outFile = File(cacheDir, fileName)
                        FileOutputStream(outFile).use { out ->
                            bmp.compress(Bitmap.CompressFormat.JPEG, 85, out)
                        }
                        savedPath = outFile.absolutePath
                    } catch (_: Exception) {
                    }
                }
            }
            if (savedPath.isEmpty()) {
                res?.success(null)
                return
            }
            res?.success(
                mapOf(
                    "name" to fileName,
                    "path" to savedPath,
                    "imagePath" to savedPath,
                    "pageCount" to 1,
                    "excerpt" to ""
                )
            )
            return
        }
        if (requestCode != reqPickDoc && requestCode != reqPickImg) return

        val res = pendingPickerResult
        pendingPickerResult = null
        if (resultCode != Activity.RESULT_OK || data?.data == null) {
            res?.success(null)
            return
        }

        val uri: Uri = data.data!!
        val name = queryFileName(uri) ?: "Belge_${System.currentTimeMillis()}"
        var localFilePath = ""
        var previewImagePath = ""
        var pageCount = 1

        val lower = name.lowercase()
        if (lower.endsWith(".pdf")) {
            localFilePath = copyUriToCache(uri, name)
            val pdfInfo = renderPdfPreview(uri)
            pageCount = pdfInfo.first
            previewImagePath = pdfInfo.second
        } else if (requestCode == reqPickImg || lower.endsWith(".jpg") || lower.endsWith(".png") || lower.endsWith(".jpeg") || lower.endsWith(".webp")) {
            val optimizedPath = saveOptimizedImageFromUri(uri, name)
            localFilePath = optimizedPath
            previewImagePath = optimizedPath
        } else {
            localFilePath = copyUriToCache(uri, name)
        }

        res?.success(
            mapOf(
                "name" to name,
                "path" to localFilePath,
                "imagePath" to previewImagePath,
                "pageCount" to pageCount,
                "excerpt" to ""
            )
        )
    }

    private fun saveOptimizedImageFromUri(uri: Uri, name: String): String {
        val tempCopy = copyUriToCache(uri, name)
        if (tempCopy.isEmpty()) return ""
        val srcFile = File(tempCopy)
        val optimized = saveOptimizedImageFromFile(srcFile, name)
        if (optimized.isNotEmpty() && optimized != tempCopy) {
            try {
                srcFile.delete()
            } catch (_: Exception) {
            }
            return optimized
        }
        return tempCopy
    }

    private fun saveOptimizedImageFromFile(sourceFile: File, name: String): String {
        return try {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(sourceFile.absolutePath, bounds)
            val rawW = bounds.outWidth
            val rawH = bounds.outHeight
            if (rawW <= 0 || rawH <= 0) {
                return sourceFile.absolutePath
            }
            val maxDim = 1600
            var sampleSize = 1
            while ((rawW / sampleSize) > maxDim * 2 || (rawH / sampleSize) > maxDim * 2) {
                sampleSize *= 2
            }
            val decodeOpts = BitmapFactory.Options().apply { inSampleSize = sampleSize }
            val decoded = BitmapFactory.decodeFile(sourceFile.absolutePath, decodeOpts)
                ?: return sourceFile.absolutePath

            val rotationDegrees = try {
                val exif = ExifInterface(sourceFile.absolutePath)
                when (exif.getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)) {
                    ExifInterface.ORIENTATION_ROTATE_90 -> 90f
                    ExifInterface.ORIENTATION_ROTATE_180 -> 180f
                    ExifInterface.ORIENTATION_ROTATE_270 -> 270f
                    else -> 0f
                }
            } catch (_: Exception) {
                0f
            }

            val matrix = Matrix()
            if (rotationDegrees != 0f) {
                matrix.postRotate(rotationDegrees)
            }
            val largestSide = max(decoded.width, decoded.height)
            if (largestSide > maxDim) {
                val scale = maxDim.toFloat() / largestSide.toFloat()
                matrix.postScale(scale, scale)
            }

            val finalBitmap = if (!matrix.isIdentity) {
                Bitmap.createBitmap(decoded, 0, 0, decoded.width, decoded.height, matrix, true)
            } else {
                decoded
            }

            val cleanName = name.replace(Regex("[^a-zA-Z0-9._-]"), "_")
            val outFile = File(cacheDir, "opt_${System.currentTimeMillis()}_$cleanName.jpg")
            FileOutputStream(outFile).use { out ->
                finalBitmap.compress(Bitmap.CompressFormat.JPEG, 85, out)
            }
            if (finalBitmap != decoded) {
                finalBitmap.recycle()
            }
            decoded.recycle()
            outFile.absolutePath
        } catch (_: Exception) {
            sourceFile.absolutePath
        }
    }

    private fun renderPdfPreview(uri: Uri): Pair<Int, String> {
        var pages = 1
        var previewPath = ""
        try {
            contentResolver.openFileDescriptor(uri, "r")?.use { pfd ->
                PdfRenderer(pfd).use { renderer ->
                    pages = max(1, renderer.pageCount)
                    if (renderer.pageCount > 0) {
                        renderer.openPage(0).use { page ->
                            val bmp = Bitmap.createBitmap(
                                max(1, page.width * 2),
                                max(1, page.height * 2),
                                Bitmap.Config.ARGB_8888
                            )
                            bmp.eraseColor(android.graphics.Color.WHITE)
                            page.render(bmp, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                            val outFile = File(cacheDir, "pdf_thumb_${System.currentTimeMillis()}.jpg")
                            FileOutputStream(outFile).use { out ->
                                bmp.compress(Bitmap.CompressFormat.JPEG, 85, out)
                            }
                            previewPath = outFile.absolutePath
                        }
                    }
                }
            }
        } catch (_: Exception) {
        }
        return Pair(pages, previewPath)
    }

    private fun queryFileName(uri: Uri): String? {
        contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            if (idx >= 0 && cursor.moveToFirst()) {
                return cursor.getString(idx)
            }
        }
        return uri.lastPathSegment
    }

    private fun copyUriToCache(uri: Uri, name: String): String {
        return try {
            val cleanName = name.replace(Regex("[^a-zA-Z0-9._-]"), "_")
            val outFile = File(cacheDir, "picked_${System.currentTimeMillis()}_$cleanName")
            contentResolver.openInputStream(uri)?.use { input ->
                FileOutputStream(outFile).use { output ->
                    input.copyTo(output)
                }
            }
            outFile.absolutePath
        } catch (_: Exception) {
            ""
        }
    }
}
