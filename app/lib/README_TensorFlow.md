# TensorFlow.dart - Flutter TensorFlow Lite Integration

This file provides a comprehensive wrapper for TensorFlow Lite integration in Flutter applications.

## Features

- **TensorFlow Class**: Static methods for basic TensorFlow Lite operations
- **TensorFlowModel Class**: Object-oriented approach for managing individual models
- **TensorFlowModelManager**: Manage multiple models simultaneously
- **ImagePreprocessor**: Utilities for image preprocessing
- **TensorFlowExamples**: Ready-to-use example implementations

## Dependencies

Add these to your `pubspec.yaml`:

```yaml
dependencies:
  tflite_flutter: ^0.10.4
  image: ^4.1.7
```

## Basic Usage

### 1. Initialize TensorFlow

```dart
import 'tensorflow.dart';

// Initialize TensorFlow Lite
await TensorFlow.initialize();
```

### 2. Load a Model

```dart
// Load a model from assets
final success = await TensorFlow.loadModel('assets/models/my_model.tflite');
if (success) {
  print('Model loaded successfully');
}
```

### 3. Run Inference

```dart
// For numerical data
final inputData = [1.0, 2.0, 3.0, 4.0];
final results = await TensorFlow.runInference(inputData);

// For image data
final imageData = Uint8List.fromList(/* your image bytes */);
final imageResults = await TensorFlow.runInferenceOnImage(imageData, width, height);
```

## Advanced Usage

### Using TensorFlowModel Class

```dart
// Create a model instance
final model = TensorFlowModel(modelPath: 'assets/models/my_model.tflite');

// Load the model
await model.load();

// Run predictions
final prediction = await model.predict(inputData);

// Get model information
final inputShape = model.getInputShape();
final outputShape = model.getOutputShape();

// Dispose when done
await model.dispose();
```

### Using TensorFlowModelManager

```dart
final manager = TensorFlowModelManager();

// Add multiple models
manager.addModel('classifier', 'assets/models/classifier.tflite');
manager.addModel('regressor', 'assets/models/regressor.tflite');

// Load all models
await manager.loadAllModels();

// Run predictions
final result1 = await manager.predict('classifier', inputData);
final result2 = await manager.predict('regressor', inputData);

// Clean up
await manager.disposeAll();
```

### Image Preprocessing

```dart
// Resize image
final resizedImage = ImagePreprocessor.resizeImage(
  imageData, 
  originalWidth, 
  originalHeight, 
  targetWidth, 
  targetHeight
);

// Convert to grayscale
final grayscaleImage = ImagePreprocessor.toGrayscale(imageData);

// Convert to float array for model input
final floatArray = ImagePreprocessor.imageToFloatArray(
  imageData, 
  targetWidth, 
  targetHeight, 
  channels
);
```

## Model Setup

1. **Add your .tflite model files to the `assets/models/` directory**
2. **Update `pubspec.yaml` to include the assets:**

```yaml
flutter:
  assets:
    - assets/models/
```

3. **Ensure your model files are compatible with TensorFlow Lite**

## Example Applications

### Image Classification

```dart
// Load a classification model
await TensorFlow.loadModel('assets/models/classifier.tflite');

// Process an image
final imageData = Uint8List.fromList(/* your image bytes */);
final predictions = await TensorFlow.runInferenceOnImage(imageData, width, height);

// Find the class with highest probability
final maxIndex = predictions.indexOf(predictions.reduce((a, b) => a > b ? a : b));
print('Predicted class: $maxIndex');
```

### Text Analysis

```dart
// Load a text analysis model
await TensorFlow.loadModel('assets/models/text_model.tflite');

// Prepare text features (you would need to implement text preprocessing)
final textFeatures = [0.1, 0.2, 0.3, 0.4]; // Your processed text features
final analysis = await TensorFlow.runInference(textFeatures);
```

### Regression

```dart
// Load a regression model
await TensorFlow.loadModel('assets/models/regressor.tflite');

// Prepare input features
final features = [1.0, 2.0, 3.0, 4.0];
final prediction = await TensorFlow.runInference(features);
print('Predicted value: ${prediction.first}');
```

## Error Handling

Always wrap TensorFlow operations in try-catch blocks:

```dart
try {
  await TensorFlow.initialize();
  await TensorFlow.loadModel('assets/models/my_model.tflite');
  final results = await TensorFlow.runInference(inputData);
  // Process results
} catch (e) {
  print('Error: $e');
  // Handle error appropriately
}
```

## Memory Management

Remember to dispose of models when done:

```dart
// For static TensorFlow class
await TensorFlow.dispose();

// For TensorFlowModel instances
await model.dispose();

// For TensorFlowModelManager
await manager.disposeAll();
```

## Performance Tips

1. **Load models once** and reuse them for multiple predictions
2. **Use TensorFlowModelManager** for applications with multiple models
3. **Preprocess images** to match model input requirements
4. **Dispose of models** when no longer needed to free memory
5. **Run inference on background threads** for better UI responsiveness

## Troubleshooting

### Common Issues

1. **Model not found**: Ensure the model path is correct and the file exists in assets
2. **Input shape mismatch**: Check that your input data matches the model's expected input shape
3. **Memory issues**: Dispose of models when done, especially in long-running applications
4. **Image processing errors**: Ensure images are properly decoded and resized

### Debug Information

Enable debug prints to see detailed error messages:

```dart
// The library automatically prints debug information for errors
// Check your console output for detailed error messages
```

## License

This TensorFlow.dart wrapper is provided as-is for educational and development purposes. Make sure to comply with TensorFlow Lite's licensing terms when using in production applications.
