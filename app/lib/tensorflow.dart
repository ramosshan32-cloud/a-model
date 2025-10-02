import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;

/// TensorFlow Lite wrapper for Flutter
/// Provides machine learning capabilities for mobile applications
class TensorFlow {
  static Interpreter? _interpreter;

  /// Initialize TensorFlow Lite
  static Future<bool> initialize() async {
    try {
      return true;
    } catch (e) {
      debugPrint('Failed to initialize TensorFlow Lite: $e');
      return false;
    }
  }

  /// Load a TensorFlow Lite model
  static Future<bool> loadModel(String modelPath) async {
    try {
      _interpreter = await Interpreter.fromAsset(modelPath);
      return true;
    } catch (e) {
      debugPrint('Failed to load model: $e');
      return false;
    }
  }

  /// Run inference on input data
  static Future<List<double>> runInference(List<double> inputData) async {
    if (_interpreter == null) {
      throw Exception('Model not loaded. Call loadModel() first.');
    }

    try {
      // Convert input to Float32List
      final input = Float32List.fromList(inputData);
      final inputShape = _interpreter!.getInputTensor(0).shape;
      final inputArray = input.reshape(inputShape);

      // Prepare output
      final outputShape = _interpreter!.getOutputTensor(0).shape;
      final outputArray = List.filled(
        outputShape.reduce((a, b) => a * b),
        0.0,
      ).reshape(outputShape);

      // Run inference
      _interpreter!.run(inputArray, outputArray);

      // Convert output to List<double>
      return outputArray.flatten().cast<double>();
    } catch (e) {
      debugPrint('Failed to run inference: $e');
      return [];
    }
  }

  /// Run inference on image data
  static Future<List<double>> runInferenceOnImage(
    Uint8List imageData,
    int width,
    int height,
  ) async {
    if (_interpreter == null) {
      throw Exception('Model not loaded. Call loadModel() first.');
    }

    try {
      // Decode image
      final image = img.decodeImage(imageData);
      if (image == null) {
        throw Exception('Failed to decode image');
      }

      // Resize image to model input size
      final inputShape = _interpreter!.getInputTensor(0).shape;
      final targetWidth = inputShape[2];
      final targetHeight = inputShape[1];
      
      final resizedImage = img.copyResize(
        image,
        width: targetWidth,
        height: targetHeight,
      );

      // Convert to normalized float array
      final inputArray = _imageToFloatList(resizedImage, inputShape[3]);

      // Prepare output
      final outputShape = _interpreter!.getOutputTensor(0).shape;
      final outputArray = List.filled(
        outputShape.reduce((a, b) => a * b),
        0.0,
      ).reshape(outputShape);

      // Run inference
      _interpreter!.run(inputArray, outputArray);

      // Convert output to List<double>
      return outputArray.flatten().cast<double>();
    } catch (e) {
      debugPrint('Failed to run inference on image: $e');
      return [];
    }
  }

  /// Convert image to float list for model input
  static List<List<List<List<double>>>> _imageToFloatList(
    img.Image image,
    int channels,
  ) {
    final List<List<List<List<double>>>> inputArray = [];
    
    for (int y = 0; y < image.height; y++) {
      final List<List<List<double>>> row = [];
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        final List<List<double>> pixelData = [];
        
        if (channels == 1) {
          // Grayscale
          final gray = (pixel.r * 0.299 + 
                      pixel.g * 0.587 + 
                      pixel.b * 0.114) / 255.0;
          pixelData.add([gray]);
        } else if (channels == 3) {
          // RGB
          pixelData.add([
            pixel.r / 255.0,
            pixel.g / 255.0,
            pixel.b / 255.0,
          ]);
        }
        
        row.add(pixelData);
      }
      inputArray.add(row);
    }
    
    return inputArray;
  }

  /// Get model input shape
  static List<int> getInputShape() {
    if (_interpreter == null) {
      return [];
    }
    return _interpreter!.getInputTensor(0).shape;
  }

  /// Get model output shape
  static List<int> getOutputShape() {
    if (_interpreter == null) {
      return [];
    }
    return _interpreter!.getOutputTensor(0).shape;
  }

  /// Check if model is loaded
  static bool get isLoaded => _interpreter != null;

  /// Dispose of the model and free resources
  static Future<void> dispose() async {
    _interpreter?.close();
    _interpreter = null;
  }
}

/// TensorFlow Lite model wrapper with additional utilities
class TensorFlowModel {
  final String modelPath;
  Interpreter? _interpreter;
  bool _isLoaded = false;

  TensorFlowModel({required this.modelPath});

  /// Load the model
  Future<bool> load() async {
    try {
      _interpreter = await Interpreter.fromAsset(modelPath);
      _isLoaded = true;
      return true;
    } catch (e) {
      debugPrint('Failed to load model $modelPath: $e');
      return false;
    }
  }

  /// Check if model is loaded
  bool get isLoaded => _isLoaded && _interpreter != null;

  /// Run prediction on input data
  Future<List<double>> predict(List<double> inputData) async {
    if (!isLoaded) {
      throw Exception('Model not loaded. Call load() first.');
    }

    try {
      // Convert input to Float32List
      final input = Float32List.fromList(inputData);
      final inputShape = _interpreter!.getInputTensor(0).shape;
      final inputArray = input.reshape(inputShape);

      // Prepare output
      final outputShape = _interpreter!.getOutputTensor(0).shape;
      final outputArray = List.filled(
        outputShape.reduce((a, b) => a * b),
        0.0,
      ).reshape(outputShape);

      // Run inference
      _interpreter!.run(inputArray, outputArray);

      // Convert output to List<double>
      return outputArray.flatten().cast<double>();
    } catch (e) {
      debugPrint('Failed to run prediction: $e');
      return [];
    }
  }

  /// Run prediction on image
  Future<List<double>> predictImage(
    Uint8List imageData,
    int width,
    int height,
  ) async {
    if (!isLoaded) {
      throw Exception('Model not loaded. Call load() first.');
    }

    try {
      // Decode image
      final image = img.decodeImage(imageData);
      if (image == null) {
        throw Exception('Failed to decode image');
      }

      // Resize image to model input size
      final inputShape = _interpreter!.getInputTensor(0).shape;
      final targetWidth = inputShape[2];
      final targetHeight = inputShape[1];
      
      final resizedImage = img.copyResize(
        image,
        width: targetWidth,
        height: targetHeight,
      );

      // Convert to normalized float array
      final inputArray = _imageToFloatList(resizedImage, inputShape[3]);

      // Prepare output
      final outputShape = _interpreter!.getOutputTensor(0).shape;
      final outputArray = List.filled(
        outputShape.reduce((a, b) => a * b),
        0.0,
      ).reshape(outputShape);

      // Run inference
      _interpreter!.run(inputArray, outputArray);

      // Convert output to List<double>
      return outputArray.flatten().cast<double>();
    } catch (e) {
      debugPrint('Failed to run image prediction: $e');
      return [];
    }
  }

  /// Convert image to float list for model input
  List<List<List<List<double>>>> _imageToFloatList(
    img.Image image,
    int channels,
  ) {
    final List<List<List<List<double>>>> inputArray = [];
    
    for (int y = 0; y < image.height; y++) {
      final List<List<List<double>>> row = [];
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        final List<List<double>> pixelData = [];
        
        if (channels == 1) {
          // Grayscale
          final gray = (pixel.r * 0.299 + 
                      pixel.g * 0.587 + 
                      pixel.b * 0.114) / 255.0;
          pixelData.add([gray]);
        } else if (channels == 3) {
          // RGB
          pixelData.add([
            pixel.r / 255.0,
            pixel.g / 255.0,
            pixel.b / 255.0,
          ]);
        }
        
        row.add(pixelData);
      }
      inputArray.add(row);
    }
    
    return inputArray;
  }

  /// Get input shape
  List<int> getInputShape() {
    if (!isLoaded) return [];
    return _interpreter!.getInputTensor(0).shape;
  }

  /// Get output shape
  List<int> getOutputShape() {
    if (!isLoaded) return [];
    return _interpreter!.getOutputTensor(0).shape;
  }

  /// Dispose of the model
  Future<void> dispose() async {
    _interpreter?.close();
    _interpreter = null;
    _isLoaded = false;
  }
}

/// Image preprocessing utilities for TensorFlow Lite
class ImagePreprocessor {
  /// Resize image data to specified dimensions
  static Uint8List resizeImage(
    Uint8List imageData,
    int originalWidth,
    int originalHeight,
    int targetWidth,
    int targetHeight,
  ) {
    final image = img.decodeImage(imageData);
    if (image == null) return imageData;
    
    final resizedImage = img.copyResize(
      image,
      width: targetWidth,
      height: targetHeight,
    );
    
    return Uint8List.fromList(img.encodePng(resizedImage));
  }

  /// Normalize image data to [0, 1] range
  static List<double> normalizeImage(Uint8List imageData) {
    return imageData.map((pixel) => pixel / 255.0).toList();
  }

  /// Convert image to grayscale
  static Uint8List toGrayscale(Uint8List imageData) {
    final image = img.decodeImage(imageData);
    if (image == null) return imageData;
    
    final grayscaleImage = img.grayscale(image);
    return Uint8List.fromList(img.encodePng(grayscaleImage));
  }

  /// Convert image to float array for model input
  static List<List<List<List<double>>>> imageToFloatArray(
    Uint8List imageData,
    int targetWidth,
    int targetHeight,
    int channels,
  ) {
    final image = img.decodeImage(imageData);
    if (image == null) {
      throw Exception('Failed to decode image');
    }

    final resizedImage = img.copyResize(
      image,
      width: targetWidth,
      height: targetHeight,
    );

    final List<List<List<List<double>>>> inputArray = [];
    
    for (int y = 0; y < resizedImage.height; y++) {
      final List<List<List<double>>> row = [];
      for (int x = 0; x < resizedImage.width; x++) {
        final pixel = resizedImage.getPixel(x, y);
        final List<List<double>> pixelData = [];
        
        if (channels == 1) {
          // Grayscale
          final gray = (pixel.r * 0.299 + 
                      pixel.g * 0.587 + 
                      pixel.b * 0.114) / 255.0;
          pixelData.add([gray]);
        } else if (channels == 3) {
          // RGB
          pixelData.add([
            pixel.r / 255.0,
            pixel.g / 255.0,
            pixel.b / 255.0,
          ]);
        }
        
        row.add(pixelData);
      }
      inputArray.add(row);
    }
    
    return inputArray;
  }
}

/// TensorFlow Lite model manager for handling multiple models
class TensorFlowModelManager {
  final Map<String, TensorFlowModel> _models = {};

  /// Add a model to the manager
  void addModel(String name, String modelPath) {
    _models[name] = TensorFlowModel(modelPath: modelPath);
  }

  /// Load a specific model
  Future<bool> loadModel(String name) async {
    final model = _models[name];
    if (model == null) {
      debugPrint('Model $name not found');
      return false;
    }
    return await model.load();
  }

  /// Load all models
  Future<Map<String, bool>> loadAllModels() async {
    final results = <String, bool>{};
    for (final entry in _models.entries) {
      results[entry.key] = await entry.value.load();
    }
    return results;
  }

  /// Get a model by name
  TensorFlowModel? getModel(String name) {
    return _models[name];
  }

  /// Run prediction using a specific model
  Future<List<double>> predict(String modelName, List<double> inputData) async {
    final model = _models[modelName];
    if (model == null) {
      throw Exception('Model $modelName not found');
    }
    return await model.predict(inputData);
  }

  /// Run image prediction using a specific model
  Future<List<double>> predictImage(
    String modelName,
    Uint8List imageData,
    int width,
    int height,
  ) async {
    final model = _models[modelName];
    if (model == null) {
      throw Exception('Model $modelName not found');
    }
    return await model.predictImage(imageData, width, height);
  }

  /// Dispose all models
  Future<void> disposeAll() async {
    for (final model in _models.values) {
      await model.dispose();
    }
    _models.clear();
  }
}

/// Example usage and testing utilities
class TensorFlowExamples {
  /// Example: Image classification
  static Future<List<double>> classifyImage(
    Uint8List imageData,
    int width,
    int height,
    String modelPath,
  ) async {
    // Initialize TensorFlow
    await TensorFlow.initialize();
    
    // Load a classification model
    final success = await TensorFlow.loadModel(modelPath);
    if (!success) {
      throw Exception('Failed to load classification model');
    }
    
    // Run inference
    return await TensorFlow.runInferenceOnImage(imageData, width, height);
  }

  /// Example: Text analysis
  static Future<List<double>> analyzeText(
    List<double> textFeatures,
    String modelPath,
  ) async {
    // Initialize TensorFlow
    await TensorFlow.initialize();
    
    // Load a text analysis model
    final success = await TensorFlow.loadModel(modelPath);
    if (!success) {
      throw Exception('Failed to load text analysis model');
    }
    
    // Run inference
    return await TensorFlow.runInference(textFeatures);
  }

  /// Example: Number prediction
  static Future<double> predictNumber(
    List<double> inputFeatures,
    String modelPath,
  ) async {
    // Initialize TensorFlow
    await TensorFlow.initialize();
    
    // Load a regression model
    final success = await TensorFlow.loadModel(modelPath);
    if (!success) {
      throw Exception('Failed to load regression model');
    }
    
    // Run inference
    final results = await TensorFlow.runInference(inputFeatures);
    return results.isNotEmpty ? results.first : 0.0;
  }

  /// Example: Using TensorFlowModel class
  static Future<List<double>> classifyImageWithModel(
    Uint8List imageData,
    int width,
    int height,
    String modelPath,
  ) async {
    final model = TensorFlowModel(modelPath: modelPath);
    
    // Load the model
    final success = await model.load();
    if (!success) {
      throw Exception('Failed to load model');
    }
    
    // Run prediction
    final results = await model.predictImage(imageData, width, height);
    
    // Dispose of the model
    await model.dispose();
    
    return results;
  }

  /// Example: Using TensorFlowModelManager
  static Future<Map<String, List<double>>> runMultipleModels(
    List<double> inputData,
    Map<String, String> modelPaths,
  ) async {
    final manager = TensorFlowModelManager();
    
    // Add models to manager
    for (final entry in modelPaths.entries) {
      manager.addModel(entry.key, entry.value);
    }
    
    // Load all models
    final loadResults = await manager.loadAllModels();
    debugPrint('Model load results: $loadResults');
    
    // Run predictions on all loaded models
    final results = <String, List<double>>{};
    for (final modelName in modelPaths.keys) {
      if (loadResults[modelName] == true) {
        try {
          results[modelName] = await manager.predict(modelName, inputData);
        } catch (e) {
          debugPrint('Error running model $modelName: $e');
          results[modelName] = [];
        }
      }
    }
    
    // Clean up
    await manager.disposeAll();
    
    return results;
  }
}
