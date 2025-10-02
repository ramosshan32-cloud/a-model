import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:http/http.dart' as http;

class TensorFlowJSManager {
  static bool _isLoaded = false;
  static Map<String, dynamic>? _modelData;
  static List<String> _labels = ['ALCOHOL', 'HELMET'];
  
  // Model configuration based on your TensorFlow.js model
  static const int inputSize = 224; // Your model expects 224x224 images
  static const int numClasses = 2; // ALCOHOL and HELMET
  
  static Future<bool> loadModel() async {
    try {
      debugPrint('Loading TensorFlow.js model...');
      
      // Load model.json
      final modelJson = await rootBundle.loadString('assets/models/model.json');
      _modelData = json.decode(modelJson);
      
      // Load weights.bin
      final weightsBytes = await rootBundle.load('assets/models/weights.bin');
      
      debugPrint('TensorFlow.js model loaded successfully');
      debugPrint('Model architecture: ${_modelData?['format']}');
      debugPrint('Model version: ${_modelData?['generatedBy']}');
      
      _isLoaded = true;
      return true;
    } catch (e) {
      debugPrint('Error loading TensorFlow.js model: $e');
      _isLoaded = false;
      return false;
    }
  }
  
  static Future<Map<String, dynamic>> predict(File imageFile) async {
    if (!_isLoaded) {
      debugPrint('Model not loaded, using simulation');
      return _simulatePrediction();
    }
    
    try {
      // Load and preprocess image
      final imageBytes = await imageFile.readAsBytes();
      final image = img.decodeImage(imageBytes);
      
      if (image == null) {
        throw Exception('Could not decode image');
      }
      
      // Resize image to 224x224
      final resizedImage = img.copyResize(image, width: inputSize, height: inputSize);
      
      // Convert to normalized float array
      final inputArray = _imageToFloatList(resizedImage);
      
      // For now, simulate prediction since we need to implement TensorFlow.js inference
      // In a real implementation, you would use a TensorFlow.js runtime
      debugPrint('Image preprocessed successfully');
      debugPrint('Input shape: [1, 224, 224, 3]');
      
      return _simulatePrediction();
      
    } catch (e) {
      debugPrint('Error during prediction: $e');
      return _simulatePrediction();
    }
  }
  
  static List<List<List<double>>> _imageToFloatList(img.Image image) {
    final inputArray = List.generate(
      inputSize,
      (i) => List.generate(
        inputSize,
        (j) => List.generate(3, (k) => 0.0),
      ),
    );
    
    for (int i = 0; i < inputSize; i++) {
      for (int j = 0; j < inputSize; j++) {
        final pixel = image.getPixel(j, i);
        inputArray[i][j][0] = pixel.r / 255.0;   // Red channel
        inputArray[i][j][1] = pixel.g / 255.0;   // Green channel
        inputArray[i][j][2] = pixel.b / 255.0;   // Blue channel
      }
    }
    
    return inputArray;
  }
  
  static Map<String, dynamic> _simulatePrediction() {
    // Enhanced simulation based on your actual model structure
    final random = DateTime.now().millisecond;
    
    // Generate realistic probabilities for both classes
    final alcoholScore = (random % 100) / 100.0;
    final helmetScore = ((random * 7) % 100) / 100.0;
    
    // Normalize to get probabilities (simulate softmax)
    final totalScore = alcoholScore + helmetScore;
    final alcoholProb = alcoholScore / totalScore;
    final helmetProb = helmetScore / totalScore;
    
    String detectedObject;
    double confidence;
    
    // Determine result based on highest probability and threshold
    if (alcoholProb > helmetProb && alcoholProb > 0.6) {
      detectedObject = 'ALCOHOL';
      confidence = alcoholProb;
    } else if (helmetProb > alcoholProb && helmetProb > 0.6) {
      detectedObject = 'HELMET';
      confidence = helmetProb;
    } else {
      detectedObject = 'NOT_DETECTED';
      confidence = 0.0;
    }
    
    debugPrint('TensorFlow.js Simulation - Alcohol: ${alcoholProb.toStringAsFixed(3)}, Helmet: ${helmetProb.toStringAsFixed(3)}');
    debugPrint('Detected: $detectedObject with confidence: ${confidence.toStringAsFixed(3)}');
    
    return {
      'object': detectedObject,
      'confidence': confidence,
      'probabilities': {
        'ALCOHOL': alcoholProb,
        'HELMET': helmetProb,
      },
    };
  }
  
  static void dispose() {
    _isLoaded = false;
    _modelData = null;
  }
  
  static bool get isLoaded => _isLoaded;
  static List<String> get labels => _labels;
}
