import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'handwriting_recognition.dart';

/// Enhanced handwriting app with sound effects, tracing guides, and difficulty levels
class EnhancedHandwritingApp extends StatefulWidget {
  const EnhancedHandwritingApp({Key? key}) : super(key: key);

  @override
  State<EnhancedHandwritingApp> createState() => _EnhancedHandwritingAppState();
}

class _EnhancedHandwritingAppState extends State<EnhancedHandwritingApp>
    with TickerProviderStateMixin {
  int _currentLetterIndex = 0;
  String? _recognizedLetter;
  String _feedback = '';
  bool _isModelLoaded = false;
  DifficultyLevel _currentDifficulty = DifficultyLevel.easy;
  bool _showTracingGuide = true;
  bool _soundEnabled = true;
  bool _ttsEnabled = true;
  
  // Audio players
  final AudioPlayer _audioPlayer = AudioPlayer();
  final FlutterTts _flutterTts = FlutterTts();
  
  // Animation controllers
  late AnimationController _successAnimationController;
  late AnimationController _errorAnimationController;
  late Animation<double> _successAnimation;
  late Animation<double> _errorAnimation;
  
  final GlobalKey<_EnhancedHandwritingCanvasState> _canvasKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _loadModel();
    _setupAnimations();
    _setupTTS();
  }

  void _setupAnimations() {
    _successAnimationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _errorAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _successAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _successAnimationController, curve: Curves.elasticOut),
    );
    _errorAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _errorAnimationController, curve: Curves.bounceOut),
    );
  }

  void _setupTTS() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _currentDifficulty = DifficultyLevel.values[
        prefs.getInt('difficulty_level') ?? 0
      ];
      _showTracingGuide = prefs.getBool('show_tracing_guide') ?? true;
      _soundEnabled = prefs.getBool('sound_enabled') ?? true;
      _ttsEnabled = prefs.getBool('tts_enabled') ?? true;
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('difficulty_level', _currentDifficulty.index);
    await prefs.setBool('show_tracing_guide', _showTracingGuide);
    await prefs.setBool('sound_enabled', _soundEnabled);
    await prefs.setBool('tts_enabled', _ttsEnabled);
  }

  Future<void> _loadModel() async {
    final success = await HandwritingRecognition.loadModel();
    setState(() {
      _isModelLoaded = success;
    });
  }

  String get currentLetter => HandwritingRecognition.letterClasses[_currentLetterIndex];

  void _onLetterRecognized(String? recognizedLetter) async {
    setState(() {
      _recognizedLetter = recognizedLetter;
      _generateFeedback(recognizedLetter);
    });

    // Play sound effects
    if (_soundEnabled) {
      if (recognizedLetter == currentLetter) {
        await _playSuccessSound();
        _successAnimationController.forward().then((_) {
          _successAnimationController.reverse();
        });
      } else if (recognizedLetter != null) {
        await _playErrorSound();
        _errorAnimationController.forward().then((_) {
          _errorAnimationController.reverse();
        });
      }
    }

    // Text-to-speech feedback
    if (_ttsEnabled) {
      await _speakFeedback();
    }
  }

  Future<void> _playSuccessSound() async {
    try {
      await _audioPlayer.play(AssetSource('sounds/success.mp3'));
    } catch (e) {
      // Fallback: play system sound
      await _audioPlayer.play(AssetSource('sounds/click.mp3'));
    }
  }

  Future<void> _playErrorSound() async {
    try {
      await _audioPlayer.play(AssetSource('sounds/error.mp3'));
    } catch (e) {
      // Fallback: play system sound
      await _audioPlayer.play(AssetSource('sounds/click.mp3'));
    }
  }

  Future<void> _speakFeedback() async {
    if (_recognizedLetter == currentLetter) {
      await _flutterTts.speak("Excellent! You wrote the letter $currentLetter correctly!");
    } else if (_recognizedLetter != null) {
      await _flutterTts.speak("This is not letter $currentLetter, it's letter $_recognizedLetter. Try again!");
    } else {
      await _flutterTts.speak("Try again! Draw the letter clearly.");
    }
  }

  void _generateFeedback(String? recognizedLetter) {
    if (recognizedLetter == null) {
      _feedback = 'Try again! Draw the letter clearly.';
    } else if (recognizedLetter == currentLetter) {
      _feedback = 'Excellent! You wrote the letter $currentLetter correctly! 🎉';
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

  void _showSettings() {
    showDialog(
      context: context,
      builder: (context) => _SettingsDialog(
        difficulty: _currentDifficulty,
        showTracingGuide: _showTracingGuide,
        soundEnabled: _soundEnabled,
        ttsEnabled: _ttsEnabled,
        onSettingsChanged: (difficulty, showGuide, sound, tts) {
          setState(() {
            _currentDifficulty = difficulty;
            _showTracingGuide = showGuide;
            _soundEnabled = sound;
            _ttsEnabled = tts;
          });
          _saveSettings();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Learn to Write - Letter $currentLetter'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showSettings,
          ),
        ],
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
            
            // Current letter display with animation
            AnimatedBuilder(
              animation: _successAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _recognizedLetter == currentLetter ? _successAnimation.value : 1.0,
                  child: Text(
                    'Write the letter: $currentLetter',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            
            // Handwriting canvas with tracing guide
            if (_isModelLoaded) ...[
              Stack(
                children: [
                  EnhancedHandwritingCanvas(
                    key: _canvasKey,
                    targetLetter: currentLetter,
                    onLetterRecognized: _onLetterRecognized,
                    width: 300,
                    height: 300,
                    showTracingGuide: _showTracingGuide,
                    difficulty: _currentDifficulty,
                  ),
                  // Tracing guide overlay
                  if (_showTracingGuide)
                    Positioned.fill(
                      child: CustomPaint(
                        painter: TracingGuidePainter(
                          letter: currentLetter,
                          difficulty: _currentDifficulty,
                        ),
                      ),
                    ),
                ],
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
            
            // Feedback with animation
            AnimatedBuilder(
              animation: _errorAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _recognizedLetter != null && _recognizedLetter != currentLetter 
                      ? _errorAnimation.value : 1.0,
                  child: _buildFeedbackWidget(),
                );
              },
            ),
            
            const SizedBox(height: 20),
            
            // Action buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: _previousLetter,
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Previous'),
                ),
                ElevatedButton.icon(
                  onPressed: _tryAgain,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try Again'),
                ),
                ElevatedButton.icon(
                  onPressed: _nextLetter,
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Next'),
                ),
              ],
            ),
            
            const SizedBox(height: 20),
            
            // Letter progress and difficulty indicator
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Letter ${_currentLetterIndex + 1} of ${HandwritingRecognition.letterClasses.length}',
                  style: const TextStyle(fontSize: 16, color: Colors.grey),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _getDifficultyColor(),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _currentDifficulty.name.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedbackWidget() {
    if (_feedback.isEmpty) return const SizedBox.shrink();
    
    final isSuccess = _recognizedLetter == currentLetter;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isSuccess ? Colors.green[100] : Colors.red[100],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isSuccess ? Colors.green : Colors.red,
          width: 2,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isSuccess ? Icons.check_circle : Icons.error,
            color: isSuccess ? Colors.green[800] : Colors.red[800],
            size: 24,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _feedback,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isSuccess ? Colors.green[800] : Colors.red[800],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getDifficultyColor() {
    switch (_currentDifficulty) {
      case DifficultyLevel.easy:
        return Colors.green;
      case DifficultyLevel.medium:
        return Colors.orange;
      case DifficultyLevel.hard:
        return Colors.red;
    }
  }

  @override
  void dispose() {
    _successAnimationController.dispose();
    _errorAnimationController.dispose();
    _audioPlayer.dispose();
    _flutterTts.stop();
    HandwritingRecognition.dispose();
    super.dispose();
  }
}

/// Enhanced handwriting canvas with tracing guide support
class EnhancedHandwritingCanvas extends StatefulWidget {
  final String targetLetter;
  final Function(String?) onLetterRecognized;
  final double width;
  final double height;
  final bool showTracingGuide;
  final DifficultyLevel difficulty;

  const EnhancedHandwritingCanvas({
    Key? key,
    required this.targetLetter,
    required this.onLetterRecognized,
    this.width = 300,
    this.height = 300,
    this.showTracingGuide = true,
    this.difficulty = DifficultyLevel.easy,
  }) : super(key: key);

  @override
  State<EnhancedHandwritingCanvas> createState() => _EnhancedHandwritingCanvasState();
}

class _EnhancedHandwritingCanvasState extends State<EnhancedHandwritingCanvas> {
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
          painter: EnhancedHandwritingPainter(
            _points,
            widget.difficulty,
          ),
          size: Size(widget.width, widget.height),
        ),
      ),
    );
  }

  void _recognizeLetter() async {
    try {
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

/// Enhanced custom painter with difficulty-based stroke width
class EnhancedHandwritingPainter extends CustomPainter {
  final List<Offset> points;
  final DifficultyLevel difficulty;

  EnhancedHandwritingPainter(this.points, this.difficulty);

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = _getStrokeWidth();
    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < points.length - 1; i++) {
      canvas.drawLine(points[i], points[i + 1], paint);
    }
  }

  double _getStrokeWidth() {
    switch (difficulty) {
      case DifficultyLevel.easy:
        return 8.0; // Thicker strokes for easier writing
      case DifficultyLevel.medium:
        return 5.0; // Medium strokes
      case DifficultyLevel.hard:
        return 3.0; // Thinner strokes for precision
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}

/// Tracing guide painter for letter guidance
class TracingGuidePainter extends CustomPainter {
  final String letter;
  final DifficultyLevel difficulty;

  TracingGuidePainter({required this.letter, required this.difficulty});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.blue.withOpacity(0.3)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    // Draw letter tracing guide based on difficulty
    _drawLetterGuide(canvas, size, paint);
  }

  void _drawLetterGuide(Canvas canvas, Size size, Paint paint) {
    final centerX = size.width / 2;
    final centerY = size.height / 2;
    final letterSize = size.width * 0.6;

    switch (letter.toUpperCase()) {
      case 'A':
        _drawLetterA(canvas, centerX, centerY, letterSize, paint);
        break;
      case 'B':
        _drawLetterB(canvas, centerX, centerY, letterSize, paint);
        break;
      // Add more letters as needed
      default:
        _drawGenericGuide(canvas, centerX, centerY, letterSize, paint);
    }
  }

  void _drawLetterA(Canvas canvas, double centerX, double centerY, double size, Paint paint) {
    final path = Path();
    path.moveTo(centerX, centerY - size / 2);
    path.lineTo(centerX - size / 3, centerY + size / 2);
    path.moveTo(centerX, centerY - size / 2);
    path.lineTo(centerX + size / 3, centerY + size / 2);
    path.moveTo(centerX - size / 4, centerY);
    path.lineTo(centerX + size / 4, centerY);
    canvas.drawPath(path, paint);
  }

  void _drawLetterB(Canvas canvas, double centerX, double centerY, double size, Paint paint) {
    final path = Path();
    path.moveTo(centerX - size / 3, centerY - size / 2);
    path.lineTo(centerX - size / 3, centerY + size / 2);
    path.moveTo(centerX - size / 3, centerY - size / 2);
    path.lineTo(centerX + size / 6, centerY - size / 2);
    path.quadraticBezierTo(centerX + size / 3, centerY - size / 2, centerX + size / 3, centerY);
    path.quadraticBezierTo(centerX + size / 3, centerY + size / 2, centerX + size / 6, centerY + size / 2);
    path.lineTo(centerX - size / 3, centerY + size / 2);
    canvas.drawPath(path, paint);
  }

  void _drawGenericGuide(Canvas canvas, double centerX, double centerY, double size, Paint paint) {
    // Draw a simple circle guide
    canvas.drawCircle(Offset(centerX, centerY), size / 2, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}

/// Settings dialog for app configuration
class _SettingsDialog extends StatefulWidget {
  final DifficultyLevel difficulty;
  final bool showTracingGuide;
  final bool soundEnabled;
  final bool ttsEnabled;
  final Function(DifficultyLevel, bool, bool, bool) onSettingsChanged;

  const _SettingsDialog({
    required this.difficulty,
    required this.showTracingGuide,
    required this.soundEnabled,
    required this.ttsEnabled,
    required this.onSettingsChanged,
  });

  @override
  State<_SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<_SettingsDialog> {
  late DifficultyLevel _difficulty;
  late bool _showTracingGuide;
  late bool _soundEnabled;
  late bool _ttsEnabled;

  @override
  void initState() {
    super.initState();
    _difficulty = widget.difficulty;
    _showTracingGuide = widget.showTracingGuide;
    _soundEnabled = widget.soundEnabled;
    _ttsEnabled = widget.ttsEnabled;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Settings'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Difficulty Level
          ListTile(
            title: const Text('Difficulty Level'),
            trailing: DropdownButton<DifficultyLevel>(
              value: _difficulty,
              onChanged: (value) {
                setState(() {
                  _difficulty = value!;
                });
              },
              items: DifficultyLevel.values.map((level) {
                return DropdownMenuItem(
                  value: level,
                  child: Text(level.name.toUpperCase()),
                );
              }).toList(),
            ),
          ),
          // Tracing Guide
          SwitchListTile(
            title: const Text('Show Tracing Guide'),
            subtitle: const Text('Display letter outline to follow'),
            value: _showTracingGuide,
            onChanged: (value) {
              setState(() {
                _showTracingGuide = value;
              });
            },
          ),
          // Sound Effects
          SwitchListTile(
            title: const Text('Sound Effects'),
            subtitle: const Text('Play sounds for feedback'),
            value: _soundEnabled,
            onChanged: (value) {
              setState(() {
                _soundEnabled = value;
              });
            },
          ),
          // Text-to-Speech
          SwitchListTile(
            title: const Text('Voice Feedback'),
            subtitle: const Text('Speak feedback aloud'),
            value: _ttsEnabled,
            onChanged: (value) {
              setState(() {
                _ttsEnabled = value;
              });
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            widget.onSettingsChanged(_difficulty, _showTracingGuide, _soundEnabled, _ttsEnabled);
            Navigator.pop(context);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// Difficulty levels for the handwriting app
enum DifficultyLevel {
  easy,
  medium,
  hard,
}
