import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;

/// Handwriting recognition model for letter detection
class HandwritingRecognition {
  static Interpreter? _interpreter;
  static bool _isLoaded = false;
  
  // Letter classes A-Z
  static const List<String> letterClasses = [
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J',
    'K', 'L', 'M', 'N', 'O', 'P', 'Q', 'R', 'S', 'T',
    'U', 'V', 'W', 'X', 'Y', 'Z'
  ];

  /// Load the handwriting recognition model
  static Future<bool> loadModel() async {
    try {
      _interpreter = await Interpreter.fromAsset('assets/models/handwriting_model.tflite');
      _isLoaded = true;
      return true;
    } catch (e) {
      debugPrint('Failed to load handwriting model: $e');
      return false;
    }
  }

  /// Recognize handwritten letter from image data
  static Future<String?> recognizeLetter(Uint8List imageData, int width, int height) async {
    if (!_isLoaded || _interpreter == null) {
      // Fallback: Simple rule-based recognition for testing
      return _fallbackRecognition(imageData, width, height);
    }

    try {
      // Decode and preprocess image
      final image = img.decodeImage(imageData);
      if (image == null) return null;

      // Resize to model input size (typically 28x28 for MNIST-style models)
      final resizedImage = img.copyResize(image, width: 28, height: 28);
      
      // Convert to grayscale and normalize
      final grayscaleImage = img.grayscale(resizedImage);
      
      // Convert to float array and normalize to [0, 1]
      final inputArray = _imageToFloatArray(grayscaleImage);
      
      // Prepare input tensor
      final inputShape = _interpreter!.getInputTensor(0).shape;
      final input = inputArray.reshape(inputShape);
      
      // Prepare output tensor
      final outputShape = _interpreter!.getOutputTensor(0).shape;
      final output = List.filled(
        outputShape.reduce((a, b) => a * b),
        0.0,
      ).reshape(outputShape);
      
      // Run inference
      _interpreter!.run(input, output);
      
      // Get prediction
      final predictions = output.flatten().cast<double>();
      final maxIndex = predictions.indexOf(predictions.reduce((a, b) => a > b ? a : b));
      
      // Return predicted letter
      if (maxIndex >= 0 && maxIndex < letterClasses.length) {
        return letterClasses[maxIndex];
      }
      
      return null;
    } catch (e) {
      debugPrint('Error recognizing letter: $e');
      return _fallbackRecognition(imageData, width, height);
    }
  }

  /// Fallback recognition system for testing without a model
  static String? _fallbackRecognition(Uint8List imageData, int width, int height) {
    // Simple fallback: analyze image characteristics
    try {
      final image = img.decodeImage(imageData);
      if (image == null) return null;

      // Convert to grayscale
      final grayscaleImage = img.grayscale(image);
      
      // Calculate basic features
      final features = _calculateImageFeatures(grayscaleImage);
      
      // Simple rule-based classification
      return _classifyByFeatures(features);
    } catch (e) {
      debugPrint('Fallback recognition error: $e');
      return null;
    }
  }

  /// Calculate basic image features for fallback recognition
  static Map<String, double> _calculateImageFeatures(img.Image image) {
    int totalPixels = image.width * image.height;
    int darkPixels = 0;
    int centerPixels = 0;
    int topPixels = 0;
    int bottomPixels = 0;
    int leftPixels = 0;
    int rightPixels = 0;

    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        final brightness = pixel.r / 255.0;
        
        if (brightness < 0.5) { // Dark pixel
          darkPixels++;
          
          // Check position
          if (y < image.height / 3) topPixels++;
          if (y > 2 * image.height / 3) bottomPixels++;
          if (x < image.width / 3) leftPixels++;
          if (x > 2 * image.width / 3) rightPixels++;
          if (x > image.width / 4 && x < 3 * image.width / 4 && 
              y > image.height / 4 && y < 3 * image.height / 4) {
            centerPixels++;
          }
        }
      }
    }

    return {
      'darkRatio': darkPixels / totalPixels,
      'centerRatio': centerPixels / totalPixels,
      'topRatio': topPixels / totalPixels,
      'bottomRatio': bottomPixels / totalPixels,
      'leftRatio': leftPixels / totalPixels,
      'rightRatio': rightPixels / totalPixels,
    };
  }

  /// Simple classification based on image features
  static String? _classifyByFeatures(Map<String, double> features) {
    final darkRatio = features['darkRatio']!;
    final centerRatio = features['centerRatio']!;
    final topRatio = features['topRatio']!;
    final bottomRatio = features['bottomRatio']!;
    final leftRatio = features['leftRatio']!;
    final rightRatio = features['rightRatio']!;

    // Very simple classification rules
    if (darkRatio < 0.1) return null; // Too light, no letter detected
    
    // Simple pattern matching
    if (topRatio > 0.3 && centerRatio > 0.2) return 'A';
    if (leftRatio > 0.2 && rightRatio > 0.2) return 'B';
    if (centerRatio > 0.4) return 'O';
    if (topRatio > 0.4) return 'T';
    if (bottomRatio > 0.4) return 'Y';
    if (leftRatio > 0.3) return 'L';
    if (rightRatio > 0.3) return 'J';
    
    // Default to a random letter for testing
    return letterClasses[DateTime.now().millisecond % letterClasses.length];
  }

  /// Convert image to float array for model input
  static List<List<List<List<double>>>> _imageToFloatArray(img.Image image) {
    final List<List<List<List<double>>>> inputArray = [];
    
    for (int y = 0; y < image.height; y++) {
      final List<List<List<double>>> row = [];
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        final gray = pixel.r / 255.0; // Normalize to [0, 1]
        row.add([[gray]]); // Single channel
      }
      inputArray.add(row);
    }
    
    return inputArray;
  }

  /// Check if model is loaded
  static bool get isLoaded => _isLoaded;

  /// Dispose of the model
  static Future<void> dispose() async {
    _interpreter?.close();
    _interpreter = null;
    _isLoaded = false;
  }
}

/// Handwriting canvas for drawing letters
class HandwritingCanvas extends StatefulWidget {
  final String targetLetter;
  final Function(String?) onLetterRecognized;
  final double width;
  final double height;

  const HandwritingCanvas({
    Key? key,
    required this.targetLetter,
    required this.onLetterRecognized,
    this.width = 300,
    this.height = 300,
  }) : super(key: key);

  @override
  State<HandwritingCanvas> createState() => _HandwritingCanvasState();
}

class _HandwritingCanvasState extends State<HandwritingCanvas> {
  List<Offset> _points = [];
  GlobalKey _canvasKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey, width: 2),
        borderRadius: BorderRadius.circular(8),
        color: Colors.white,
      ),
      child: GestureDetector(
        onPanStart: (details) {
          setState(() {
            _points = [details.localPosition];
          });
        },
        onPanUpdate: (details) {
          setState(() {
            _points.add(details.localPosition);
          });
        },
        onPanEnd: (details) {
          _recognizeLetter();
        },
        child: CustomPaint(
          key: _canvasKey,
          painter: HandwritingPainter(_points),
          size: Size(widget.width, widget.height),
        ),
      ),
    );
  }

  void _recognizeLetter() async {
    try {
      // Capture the canvas as image
      final RenderRepaintBoundary boundary = 
          _canvasKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final ui.Image image = await boundary.toImage(pixelRatio: 1.0);
      final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      
      if (byteData != null) {
        final Uint8List imageBytes = byteData.buffer.asUint8List();
        final String? recognizedLetter = await HandwritingRecognition.recognizeLetter(
          imageBytes,
          widget.width.toInt(),
          widget.height.toInt(),
        );
        
        widget.onLetterRecognized(recognizedLetter);
      }
    } catch (e) {
      debugPrint('Error recognizing letter: $e');
      widget.onLetterRecognized(null);
    }
  }

  void clearCanvas() {
    setState(() {
      _points = [];
    });
  }
}

/// Custom painter for drawing handwriting
class HandwritingPainter extends CustomPainter {
  final List<Offset> points;

  HandwritingPainter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < points.length - 1; i++) {
      canvas.drawLine(points[i], points[i + 1], paint);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}

/// Letter teaching app with handwriting recognition
class LetterTeachingApp extends StatefulWidget {
  const LetterTeachingApp({Key? key}) : super(key: key);

  @override
  State<LetterTeachingApp> createState() => _LetterTeachingAppState();
}

class _LetterTeachingAppState extends State<LetterTeachingApp> {
  int _currentLetterIndex = 0;
  String? _recognizedLetter;
  String _feedback = '';
  bool _isModelLoaded = false;
  final GlobalKey<_HandwritingCanvasState> _canvasKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadModel();
  }

  Future<void> _loadModel() async {
    final success = await HandwritingRecognition.loadModel();
    setState(() {
      _isModelLoaded = success;
    });
  }

  String get currentLetter => HandwritingRecognition.letterClasses[_currentLetterIndex];

  void _onLetterRecognized(String? recognizedLetter) {
    setState(() {
      _recognizedLetter = recognizedLetter;
      _generateFeedback(recognizedLetter);
    });
  }

  void _generateFeedback(String? recognizedLetter) {
    if (recognizedLetter == null) {
      _feedback = 'Try again! Draw the letter clearly.';
    } else if (recognizedLetter == currentLetter) {
      _feedback = 'Good job! You wrote the letter $currentLetter correctly! 🎉';
    } else {
      _feedback = 'This is not letter $currentLetter, it\'s letter $recognizedLetter. Try again!';
    }
  }

  void _nextLetter() {
    if (_currentLetterIndex < HandwritingRecognition.letterClasses.length - 1) {
      setState(() {
        _currentLetterIndex++;
        _recognizedLetter = null;
        _feedback = '';
      });
      _clearCanvas();
    }
  }

  void _previousLetter() {
    if (_currentLetterIndex > 0) {
      setState(() {
        _currentLetterIndex--;
        _recognizedLetter = null;
        _feedback = '';
      });
      _clearCanvas();
    }
  }

  void _clearCanvas() {
    _canvasKey.currentState?.clearCanvas();
  }

  void _tryAgain() {
    setState(() {
      _recognizedLetter = null;
      _feedback = '';
    });
    _clearCanvas();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Learn to Write - Letter $currentLetter'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Progress indicator
            LinearProgressIndicator(
              value: (_currentLetterIndex + 1) / HandwritingRecognition.letterClasses.length,
              backgroundColor: Colors.grey[300],
              valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
            ),
            const SizedBox(height: 20),
            
            // Current letter display
            Text(
              'Write the letter: $currentLetter',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            
            // Handwriting canvas
            if (_isModelLoaded) ...[
              HandwritingCanvas(
                key: _canvasKey,
                targetLetter: currentLetter,
                onLetterRecognized: _onLetterRecognized,
                width: 300,
                height: 300,
              ),
            ] else ...[
              Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey, width: 2),
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.grey[200],
                ),
                child: const Center(
                  child: Text('Loading model...'),
                ),
              ),
            ],
            
            const SizedBox(height: 20),
            
            // Feedback
            if (_feedback.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _recognizedLetter == currentLetter ? Colors.green[100] : Colors.red[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _recognizedLetter == currentLetter ? Colors.green : Colors.red,
                    width: 2,
                  ),
                ),
                child: Text(
                  _feedback,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _recognizedLetter == currentLetter ? Colors.green[800] : Colors.red[800],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 20),
            ],
            
            // Action buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: _previousLetter,
                  child: const Text('Previous'),
                ),
                ElevatedButton(
                  onPressed: _tryAgain,
                  child: const Text('Try Again'),
                ),
                ElevatedButton(
                  onPressed: _nextLetter,
                  child: const Text('Next'),
                ),
              ],
            ),
            
            const SizedBox(height: 20),
            
            // Letter progress
            Text(
              'Letter ${_currentLetterIndex + 1} of ${HandwritingRecognition.letterClasses.length}',
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    HandwritingRecognition.dispose();
    super.dispose();
  }
}
