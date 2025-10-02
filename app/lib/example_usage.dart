import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'tensorflow.dart';

/// Example usage of TensorFlow.dart
class TensorFlowExample extends StatefulWidget {
  const TensorFlowExample({Key? key}) : super(key: key);

  @override
  State<TensorFlowExample> createState() => _TensorFlowExampleState();
}

class _TensorFlowExampleState extends State<TensorFlowExample> {
  String _status = 'Ready';
  List<double> _lastPrediction = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('TensorFlow Example'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Status: $_status',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _initializeTensorFlow,
              child: const Text('Initialize TensorFlow'),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _loadModel,
              child: const Text('Load Model (requires model file)'),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _runInference,
              child: const Text('Run Sample Inference'),
            ),
            const SizedBox(height: 20),
            if (_lastPrediction.isNotEmpty) ...[
              const Text(
                'Last Prediction:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text(_lastPrediction.toString()),
            ],
            const SizedBox(height: 20),
            const Text(
              'Usage Examples:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Text(
              '1. Initialize TensorFlow: await TensorFlow.initialize()\n'
              '2. Load model: await TensorFlow.loadModel("assets/model.tflite")\n'
              '3. Run inference: await TensorFlow.runInference(inputData)\n'
              '4. For images: await TensorFlow.runInferenceOnImage(imageData, width, height)',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _initializeTensorFlow() async {
    setState(() {
      _status = 'Initializing...';
    });

    try {
      final success = await TensorFlow.initialize();
      setState(() {
        _status = success ? 'Initialized successfully' : 'Initialization failed';
      });
    } catch (e) {
      setState(() {
        _status = 'Error: $e';
      });
    }
  }

  Future<void> _loadModel() async {
    setState(() {
      _status = 'Loading model...';
    });

    try {
      // Note: You need to add a .tflite model file to assets/models/ in your project
      final success = await TensorFlow.loadModel('assets/models/sample_model.tflite');
      setState(() {
        _status = success ? 'Model loaded successfully' : 'Model loading failed';
      });
    } catch (e) {
      setState(() {
        _status = 'Error loading model: $e';
      });
    }
  }

  Future<void> _runInference() async {
    setState(() {
      _status = 'Running inference...';
    });

    try {
      // Sample input data (you would replace this with your actual data)
      final inputData = List.generate(10, (index) => (index + 1) * 0.1);
      
      final results = await TensorFlow.runInference(inputData);
      
      setState(() {
        _lastPrediction = results;
        _status = 'Inference completed';
      });
    } catch (e) {
      setState(() {
        _status = 'Error running inference: $e';
      });
    }
  }
}

/// Example of using TensorFlowModel class
class TensorFlowModelExample {
  static Future<void> demonstrateModelUsage() async {
    // Create a model instance
    final model = TensorFlowModel(modelPath: 'assets/models/my_model.tflite');
    
    // Load the model
    final success = await model.load();
    if (success) {
      print('Model loaded successfully');
      
      // Get model information
      final inputShape = model.getInputShape();
      final outputShape = model.getOutputShape();
      print('Input shape: $inputShape');
      print('Output shape: $outputShape');
      
      // Run prediction
      final inputData = List.generate(5, (index) => (index + 1) * 0.2);
      final prediction = await model.predict(inputData);
      print('Prediction: $prediction');
      
      // Dispose of the model
      await model.dispose();
    } else {
      print('Failed to load model');
    }
  }
}

/// Example of using TensorFlowModelManager
class TensorFlowManagerExample {
  static Future<void> demonstrateManagerUsage() async {
    final manager = TensorFlowModelManager();
    
    // Add multiple models
    manager.addModel('classification', 'assets/models/classifier.tflite');
    manager.addModel('regression', 'assets/models/regressor.tflite');
    
    // Load all models
    final loadResults = await manager.loadAllModels();
    print('Load results: $loadResults');
    
    // Run predictions with different models
    final inputData = List.generate(3, (index) => (index + 1) * 0.3);
    
    try {
      final classificationResult = await manager.predict('classification', inputData);
      print('Classification result: $classificationResult');
    } catch (e) {
      print('Classification error: $e');
    }
    
    try {
      final regressionResult = await manager.predict('regression', inputData);
      print('Regression result: $regressionResult');
    } catch (e) {
      print('Regression error: $e');
    }
    
    // Clean up
    await manager.disposeAll();
  }
}
