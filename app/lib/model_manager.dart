import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;

class ModelManager {
  static Interpreter? _interpreter;
  static bool _isLoaded = false;
  
  // Model configuration based on your TensorFlow.js model
  static const int inputSize = 224; // Your model expects 224x224 images
  static const int numClasses = 2; // ALCOHOL and HELMET
  static const List<String> labels = ['ALCOHOL', 'HELMET'];
  
  static Future<bool> loadModel() async {
    try {
      // For now, we'll use a placeholder since we need to convert your TensorFlow.js model
      // to TensorFlow Lite format first
      debugPrint('Model loading not implemented yet - using simulation');
      _isLoaded = false;
      return false;
      
      // TODO: Load actual .tflite model when available
      // _interpreter = await Interpreter.fromAsset('assets/models/model.tflite');
      // _isLoaded = true;
      // return true;
    } catch (e) {
      debugPrint('Error loading model: $e');
      _isLoaded = false;
      return false;
    }
  }
  
  static Future<Map<String, dynamic>> predict(File imageFile) async {
    if (!_isLoaded) {
      // Return simulation result if model not loaded
      return _simulatePrediction();
    }
    
    try {
      // Load and preprocess image
      final imageBytes = await imageFile.readAsBytes();
      final image = img.decodeImage(imageBytes);
      
      if (image == null) {
        throw Exception('Could not decode image');
      }
      
      // Resize image to 224x224 (required by your model)
      final resizedImage = img.copyResize(image, width: inputSize, height: inputSize);
      
      // Convert to float32 array and normalize
      final inputArray = _imageToFloatList(resizedImage);
      
      // Prepare input tensor
      final input = [inputArray];
      
      // Prepare output tensor
      final output = List.filled(1 * numClasses, 0.0).reshape([1, numClasses]);
      
      // Run inference
      _interpreter!.run(input, output);
      
      // Get predictions
      final predictions = output[0] as List<double>;
      
      // Find the class with highest probability
      int maxIndex = 0;
      double maxValue = predictions[0];
      
      for (int i = 1; i < predictions.length; i++) {
        if (predictions[i] > maxValue) {
          maxValue = predictions[i];
          maxIndex = i;
        }
      }
      
      // Determine result
      String detectedObject;
      double confidence;
      
      if (maxValue > 0.6) {
        detectedObject = labels[maxIndex];
        confidence = maxValue;
      } else {
        detectedObject = 'NOT_DETECTED';
        confidence = 0.0;
      }
      
      return {
        'object': detectedObject,
        'confidence': confidence,
      };
      
    } catch (e) {
      debugPrint('Error during prediction: $e');
      return _simulatePrediction();
    }
  }
  
  static Map<String, dynamic> _simulatePrediction() {
    // Enhanced simulation based on your model structure
    final random = DateTime.now().millisecond;
    
    // Generate confidence scores for both classes
    final alcoholScore = (random % 100) / 100.0;
    final helmetScore = ((random * 7) % 100) / 100.0;
    
    // Normalize to get probabilities
    final totalScore = alcoholScore + helmetScore;
    final alcoholProb = alcoholScore / totalScore;
    final helmetProb = helmetScore / totalScore;
    
    String detectedObject;
    double confidence;
    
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
    
    debugPrint('Simulation - Alcohol: ${alcoholProb.toStringAsFixed(3)}, Helmet: ${helmetProb.toStringAsFixed(3)}');
    debugPrint('Detected: $detectedObject with confidence: ${confidence.toStringAsFixed(3)}');
    
    return {
      'object': detectedObject,
      'confidence': confidence,
    };
  }
  
  static List<List<List<double>>> _imageToFloatList(img.Image image) {
    final List<List<List<double>>> inputArray = List.generate(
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
  
  static void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _isLoaded = false;
  }
}
