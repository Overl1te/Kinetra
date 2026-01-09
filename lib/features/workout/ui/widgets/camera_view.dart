import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:provider/provider.dart'; // 👇
import '../../../../core/camera_utils.dart';
import '../../logic/workout_logic.dart'; 
import 'package:kinetra/features/settings/settings_logic.dart';
import 'pose_painter.dart';

class CameraView extends StatefulWidget {
  final Function(Pose pose) onPoseDetected;
  final ExerciseType currentExercise;

  const CameraView({
    super.key, 
    required this.onPoseDetected,
    required this.currentExercise,
  });

  @override
  State<CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends State<CameraView> {
  CameraController? _controller;
  bool _isBusy = false;
  CameraLensDirection _currentDirection = CameraLensDirection.front;
  
  final PoseDetector _poseDetector = PoseDetector(options: PoseDetectorOptions());
  CustomPaint? _customPaint;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  @override
  void dispose() {
    _stopCamera();
    _poseDetector.close();
    super.dispose();
  }
  
  Future<void> _stopCamera() async {
    await _controller?.stopImageStream();
    await _controller?.dispose();
    _controller = null;
  }

  Future<void> _initializeCamera() async {
    final cameras = await availableCameras();
    var camera = cameras.firstWhere(
      (c) => c.lensDirection == _currentDirection,
      orElse: () => cameras.first,
    );

    _controller = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid 
          ? ImageFormatGroup.nv21 
          : ImageFormatGroup.bgra8888,
    );

    try {
      await _controller!.initialize();
      _controller!.startImageStream(_processCameraImage);
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint("Camera error: $e");
    }
  }
  
  void _switchCamera() async {
    if (_isBusy) return;
    await _stopCamera();
    setState(() {
      _currentDirection = _currentDirection == CameraLensDirection.front
          ? CameraLensDirection.back
          : CameraLensDirection.front;
    });
    _initializeCamera();
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isBusy) return;
    _isBusy = true;

    try {
      // Получаем настройки
      final settings = Provider.of<SettingsLogic>(context, listen: false);

      final Size imageSize = Size(image.width.toDouble(), image.height.toDouble());
      final camera = _controller!.description;
      final imageRotation = CameraUtils.rotationIntToImageRotation(camera.sensorOrientation);
      final inputImageFormat = InputImageFormatValue.fromRawValue(image.format.raw) ?? InputImageFormat.nv21;

      final WriteBuffer allBytes = WriteBuffer();
      for (final Plane plane in image.planes) {
        allBytes.putUint8List(plane.bytes);
      }
      final bytes = allBytes.done().buffer.asUint8List();

      final metadata = InputImageMetadata(
        size: imageSize,
        rotation: imageRotation,
        format: inputImageFormat,
        bytesPerRow: image.planes[0].bytesPerRow,
      );

      final inputImage = InputImage.fromBytes(bytes: bytes, metadata: metadata);
      final List<Pose> poses = await _poseDetector.processImage(inputImage);

      if (poses.isNotEmpty) {
        final pose = poses.first;
        widget.onPoseDetected(pose);

        if (mounted) {
          setState(() {
            _customPaint = CustomPaint(
              painter: PosePainter(
                  pose, 
                  imageSize, 
                  imageRotation,
                  _currentDirection == CameraLensDirection.front,
                  widget.currentExercise,
                  settings.showSkeleton // 👈 Передаем настройку скелета
              ),
            );
          });
        }
      } else {
        _customPaint = null;
      }
    } catch (e) {
      debugPrint("Error processing image: $e");
    }

    _isBusy = false;
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null || !_controller!.value.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }
    
    return Stack(
      fit: StackFit.expand,
      children: [
        CameraPreview(_controller!),
        if (_customPaint != null) _customPaint!,
        Positioned(
          top: 50,
          right: 20,
          child: FloatingActionButton(
            heroTag: "switch_cam",
            mini: true,
            onPressed: _switchCamera,
            backgroundColor: Colors.black54,
            child: Icon(
              Platform.isIOS ? Icons.flip_camera_ios : Icons.flip_camera_android, 
              color: Colors.white
            ),
          ),
        ),
      ],
    );
  }
}