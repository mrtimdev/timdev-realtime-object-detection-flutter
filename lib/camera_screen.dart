import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:tflite_v2/tflite_v2.dart';
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'models.dart';
import 'object_painter.dart';
import 'history_screen.dart';
import 'color_detector.dart'; // NEW IMPORT

class CameraScreen extends StatefulWidget {
  final List<CameraDescription> cameras;

  const CameraScreen({Key? key, required this.cameras}) : super(key: key);

  @override
  _CameraScreenState createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with TickerProviderStateMixin {
  late CameraController _controller;
  bool isModelLoaded = false;
  List<DetectionResult> detections = [];
  int imageHeight = 0;
  int imageWidth = 0;
  File? _capturedImage;
  Map<String, int> _objectCounts = {};
  Map<String, int> _colorCounts = {};
  int _totalObjects = 0;
  bool _isCapturing = false;
  late AnimationController _animationController;
  int _framesProcessed = 0;
  int _startTime = 0;
  double _fps = 0;
  String _currentModel = 'SSDMobileNet';
  bool _isProcessing = false;
  int _selectedTab = 0;
  List<DetectionHistoryItem> _detectionHistory = [];
  bool _enableColorDetection = false; // NEW: Color detection toggle

  final List<Map<String, dynamic>> _models = [
    {'name': 'SSDMobileNet', 'icon': Icons.view_in_ar, 'color': Colors.blue},
    {'name': 'YOLO', 'icon': Icons.view_quilt, 'color': Colors.green},
    {'name': 'PoseNet', 'icon': Icons.accessibility, 'color': Colors.orange},
  ];

  @override
  void initState() {
    super.initState();
    loadModel();
    initializeCamera(widget.cameras[0]);
    
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1000),
    );
    
    _startTime = DateTime.now().millisecondsSinceEpoch;
    _loadDetectionHistory();
  }

  @override
  void dispose() {
    _controller.dispose();
    _animationController.dispose();
    Tflite.close();
    super.dispose();
  }

  Future<void> _loadDetectionHistory() async {
    // In a real app, load from persistent storage
  }

  Future<void> loadModel() async {
    try {
      String? res = await Tflite.loadModel(
        model: 'assets/detect.tflite',
        labels: 'assets/labelmap.txt',
      );
      setState(() {
        isModelLoaded = res != null;
      });
    } catch (e) {
      print('Error loading model: $e');
    }
  }

  void initializeCamera(CameraDescription camera) async {
    _controller = CameraController(
      camera,
      ResolutionPreset.medium, // Reduced resolution for better performance
      enableAudio: false,
    );

    try {
      await _controller.initialize();
      if (!mounted) return;
      
      _controller.startImageStream((CameraImage image) {
        if (isModelLoaded && !_isProcessing) {
          runModel(image);
        }
      });
      
      setState(() {});
    } catch (e) {
      print('Error initializing camera: $e');
    }
  }

  void toggleCamera() {
    final lensDirection = _controller.description.lensDirection;
    CameraDescription newCamera;
    
    if (lensDirection == CameraLensDirection.front) {
      newCamera = widget.cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back
      );
    } else {
      newCamera = widget.cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front
      );
    }
    
    initializeCamera(newCamera);
  }

  void runModel(CameraImage image) async {
    if (image.planes.isEmpty) return;
    
    setState(() {
      _isProcessing = true;
    });

    try {
      final results = await Tflite.detectObjectOnFrame(
        bytesList: image.planes.map((plane) => plane.bytes).toList(),
        model: _currentModel,
        imageHeight: image.height,
        imageWidth: image.width,
        imageMean: 127.5,
        imageStd: 127.5,
        threshold: 0.4,
        numResultsPerClass: 5,
      );

      // Calculate FPS
      _framesProcessed++;
      final currentTime = DateTime.now().millisecondsSinceEpoch;
      final elapsed = currentTime - _startTime;
      
      if (elapsed >= 1000) {
        setState(() {
          _fps = (_framesProcessed * 1000) / elapsed;
          _framesProcessed = 0;
          _startTime = currentTime;
        });
      }

      // Process detections - FIXED TYPE CASTING
      final Map<String, int> counts = {};
      final List<DetectionResult> newDetections = [];
      int total = 0;

      if (results != null) {
        for (var result in results) {
          // Convert to Map<String, dynamic> if it's Map<Object?, Object?>
          final Map<String, dynamic> convertedResult = {};
          result.forEach((key, value) {
            convertedResult[key.toString()] = value;
          });
          
          final detection = DetectionResult.fromMap(convertedResult);
          newDetections.add(detection);
          
          counts[detection.label] = (counts[detection.label] ?? 0) + 1;
          total++;
        }
      }

      setState(() {
        detections = newDetections;
        _objectCounts = counts;
        _totalObjects = total;
        imageHeight = image.height;
        imageWidth = image.width;
        _isProcessing = false;
      });
    } catch (e) {
      print('Error running model: $e');
      setState(() {
        _isProcessing = false;
      });
    }
  }

  Future<void> captureImage() async {
    if (_isCapturing) return;
    
    setState(() {
      _isCapturing = true;
    });
    
    try {
      final image = await _controller.takePicture();
      final imageFile = File(image.path);
      final imageBytes = await imageFile.readAsBytes();
      
      // Process the captured image
      final results = await Tflite.detectObjectOnImage(
        path: image.path,
        model: _currentModel,
        imageMean: 127.5,
        imageStd: 127.5,
        threshold: 0.4,
        numResultsPerClass: 5,
      );
      
      // Count objects
      final Map<String, int> counts = {};
      final List<DetectionResult> newDetections = [];
      int total = 0;

      if (results != null) {
        for (var result in results) {
          // Convert to Map<String, dynamic> if it's Map<Object?, Object?>
          final Map<String, dynamic> convertedResult = {};
          result.forEach((key, value) {
            convertedResult[key.toString()] = value;
          });
          
          final detection = DetectionResult.fromMap(convertedResult);
          newDetections.add(detection);
          
          counts[detection.label] = (counts[detection.label] ?? 0) + 1;
          total++;
        }
      }
      
      // Detect colors if enabled
      Map<String, int> colorCounts = {};
      if (_enableColorDetection) {
        colorCounts = ColorDetector.detectDominantColors(imageBytes, 10);
        
        // Add dominant color to each detection
        for (var detection in newDetections) {
          // In a real app, you'd crop the detection area and analyze its colors
          // This is a simplified version
          final dominantColor = ColorDetector.getDominantColor(colorCounts);
          detection = DetectionResult(
            label: detection.label,
            confidence: detection.confidence,
            rect: detection.rect,
            dominantColor: dominantColor,
          );
        }
      }
      
      // Add to history
      final historyItem = DetectionHistoryItem(
        imagePath: image.path,
        detections: newDetections,
        timestamp: DateTime.now(),
        modelUsed: _currentModel,
        objectCounts: counts,
        colorCounts: colorCounts,
      );
      
      _detectionHistory.insert(0, historyItem);
      
      setState(() {
        _capturedImage = imageFile;
        detections = newDetections;
        _objectCounts = counts;
        _colorCounts = colorCounts;
        _totalObjects = total;
      });
      
      await _saveImageToAppDirectory(imageFile);
    } catch (e) {
      print('Error capturing image: $e');
    } finally {
      setState(() {
        _isCapturing = false;
      });
    }
  }

  Future<void> _saveImageToAppDirectory(File imageFile) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final historyDir = Directory('${directory.path}/detection_history');
      if (!await historyDir.exists()) {
        await historyDir.create(recursive: true);
      }
      
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final newPath = '${historyDir.path}/detection_$timestamp.jpg';
      await imageFile.copy(newPath);
    } catch (e) {
      print('Error saving image: $e');
    }
  }

  void _selectModel(String model) {
    setState(() {
      _currentModel = model;
    });
  }

  void _toggleColorDetection() {
    setState(() {
      _enableColorDetection = !_enableColorDetection;
    });
  }

  void _navigateToHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HistoryScreen(history: _detectionHistory),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_controller.value.isInitialized) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
              ),
              SizedBox(height: 20),
              Text(
                'Initializing Camera...',
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
            ],
          ),
        ),
      );
    }
    
    return Scaffold(
      appBar: AppBar(
        title: Text('AI Vision Detector', style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 20,
          shadows: [Shadow(color: Colors.black, blurRadius: 10)],
        )),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.blue.shade800, Colors.purple.shade800],
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _enableColorDetection ? Icons.color_lens : Icons.color_lens_outlined,
              color: _enableColorDetection ? Colors.yellow : Colors.white,
            ),
            onPressed: _toggleColorDetection,
            tooltip: 'Toggle Color Detection',
          ),
          PopupMenuButton<String>(
            onSelected: _selectModel,
            itemBuilder: (BuildContext context) {
              return _models.map((model) {
                return PopupMenuItem<String>(
                  value: model['name'],
                  child: Row(
                    children: [
                      Icon(model['icon'], color: model['color']),
                      SizedBox(width: 10),
                      Text(model['name']),
                    ],
                  ),
                );
              }).toList();
            },
            child: Padding(
              padding: EdgeInsets.all(8.0),
              child: Icon(Icons.model_training, size: 28),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Camera preview
          Container(
            width: MediaQuery.of(context).size.width,
            height: MediaQuery.of(context).size.height,
            child: CameraPreview(_controller),
          ),
          
          // Object detection overlay
          if (detections.isNotEmpty)
            CustomPaint(
              painter: ObjectPainter(
                detections: detections,
                imageSize: Size(imageWidth.toDouble(), imageHeight.toDouble()),
                screenSize: Size(
                  MediaQuery.of(context).size.width,
                  MediaQuery.of(context).size.height,
                ),
                showColorInfo: _enableColorDetection,
              ),
            ),
          
          // Stats overlay
          Positioned(
            top: 10,
            left: 10,
            child: Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.white.withOpacity(0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Model: $_currentModel',
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  Text(
                    'FPS: ${_fps.toStringAsFixed(1)}',
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  Text(
                    'Objects: $_totalObjects',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_enableColorDetection && _colorCounts.isNotEmpty)
                    Text(
                      'Colors: ${_colorCounts.length}',
                      style: TextStyle(color: Colors.yellow, fontSize: 12),
                    ),
                ],
              ),
            ),
          ),
          
          // Object count list
          if (_objectCounts.isNotEmpty)
            Positioned(
              bottom: 100,
              left: 10,
              child: Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.white.withOpacity(0.2)),
                ),
                constraints: BoxConstraints(maxWidth: 200, maxHeight: 150),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _objectCounts.entries.map((entry) {
                      return Padding(
                        padding: EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          '${entry.key}: ${entry.value}',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Container(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Camera toggle button
            FloatingActionButton(
              onPressed: toggleCamera,
              heroTag: 'toggle',
              backgroundColor: Colors.black.withOpacity(0.6),
              child: Icon(
                _controller.description.lensDirection == CameraLensDirection.front
                    ? Icons.camera_rear
                    : Icons.camera_front,
                color: Colors.white,
              ),
            ),
            
            // Capture button
            FloatingActionButton(
              onPressed: captureImage,
              heroTag: 'capture',
              backgroundColor: Colors.white,
              child: AnimatedContainer(
                duration: Duration(milliseconds: 300),
                width: _isCapturing ? 30 : 20,
                height: _isCapturing ? 30 : 20,
                decoration: BoxDecoration(
                  shape: BoxShape.rectangle,
                  borderRadius: BorderRadius.circular(_isCapturing ? 8 : 0),
                  color: Colors.blue,
                ),
              ),
            ),
            
            // History button
            FloatingActionButton(
              onPressed: _navigateToHistory,
              heroTag: 'history',
              backgroundColor: Colors.black.withOpacity(0.6),
              child: Icon(Icons.history, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}