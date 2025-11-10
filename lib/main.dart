import 'package:flutter/material.dart';
import 'package:math_expressions/math_expressions.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyApp());
}

// -----------------------------------------------------------------
// 1. Main Application Widget (Stateful)
// -----------------------------------------------------------------
// Manages the theme state and persistence.
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.light;

  @override
  void initState() {
    super.initState();
    _loadTheme(); // Load the saved theme on startup
  }

  // Load Theme from Persistence
  void _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('isDark') ?? false;
    setState(() {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    });
  }

  // Toggle and Save Theme
  void _toggleTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _themeMode =
      _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
      prefs.setBool('isDark', _themeMode == ThemeMode.dark);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Flutter Calculator',
      // --- Light Theme ---
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF7F7F7),
        primarySwatch: Colors.blue,
        textTheme: const TextTheme(
          headlineMedium: TextStyle(color: Colors.black, fontSize: 60, fontWeight: FontWeight.w300), // Result
          headlineSmall: TextStyle(color: Colors.black54, fontSize: 28), // Input
        ),
      ),
      // --- Dark Theme ---
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        primarySwatch: Colors.orange,
        textTheme: const TextTheme(
          headlineMedium: TextStyle(color: Colors.white, fontSize: 60, fontWeight: FontWeight.w300), // Result
          headlineSmall: TextStyle(color: Colors.white70, fontSize: 28), // Input
        ),
      ),
      themeMode: _themeMode,
      home: CalculatorScreen(
        onThemeToggle: _toggleTheme,
        currentTheme: _themeMode,
      ),
    );
  }
}

// -----------------------------------------------------------------
// 2. Calculator Screen Widget (Stateful)
// -----------------------------------------------------------------
// Manages the calculator's state, UI, and history.
class CalculatorScreen extends StatefulWidget {
  final VoidCallback onThemeToggle;
  final ThemeMode currentTheme;

  const CalculatorScreen({
    super.key,
    required this.onThemeToggle,
    required this.currentTheme,
  });

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _userInput = ''; // The full expression string
  String _answer = '';   // The result to display

  // --- NEW: History State ---
  List<String> _history = [];
  late SharedPreferences _prefs; // For saving history

  // Button layout matching the user's image
  final List<String> buttons = [
    'AC', '%', 'DEL', '÷',
    '7', '8', '9', '×',
    '4', '5', '6', '-',
    '1', '2', '3', '+',
    '00', '0', '.', '=',
  ];

  @override
  void initState() {
    super.initState();
    _loadHistory(); // Load history on startup
  }

  // --- NEW: Load History from SharedPreferences ---
  void _loadHistory() async {
    _prefs = await SharedPreferences.getInstance();
    setState(() {
      _history = _prefs.getStringList('calc_history') ?? [];
    });
  }

  // --- NEW: Save History to SharedPreferences ---
  void _saveHistory() {
    _prefs.setStringList('calc_history', _history);
  }

  // --- NEW: Clear History ---
  void _clearHistory() {
    setState(() {
      _history = [];
    });
    _saveHistory();
    Navigator.pop(context); // Close the drawer
  }

  // --- Main Button Press Logic ---
  void _onButtonPressed(String buttonText) {
    setState(() {
      if (buttonText == 'AC') {
        _userInput = '';
        _answer = '';
      } else if (buttonText == 'DEL') {
        // Backspace
        if (_userInput.isNotEmpty) {
          _userInput = _userInput.substring(0, _userInput.length - 1);
        }
      } else if (buttonText == '=') {
        _calculate();
      } else if (buttonText == '00') {
        // --- FIX: Check the last character, not endsWith() ---
        if (_userInput.isNotEmpty && !_isOperator(_userInput[_userInput.length - 1])) {
          _userInput += '00';
        }
      } else {
        // Prevent multiple operators
        if (_isOperator(buttonText) &&
            _userInput.isNotEmpty &&
            _isOperator(_userInput[_userInput.length - 1])) {
          _userInput = _userInput.substring(0, _userInput.length - 1) + buttonText;
        } else {
          _userInput += buttonText;
        }
      }
    });
  }

  // --- Calculation Logic ---
  void _calculate() {
    String expression = _userInput
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('%', '*0.01'); // Handle percentage

    if(expression.isEmpty) return;

    try {
      Parser p = Parser();
      Expression exp = p.parse(expression);
      ContextModel cm = ContextModel();
      double result = exp.evaluate(EvaluationType.REAL, cm);

      // Format result
      if (result == result.toInt()) {
        _answer = result.toInt().toString();
      } else {
        _answer = result.toStringAsFixed(2);
      }

      // --- NEW: Save to History ---
      String historyEntry = '$_userInput = $_answer';
      setState(() {
        _history.insert(0, historyEntry); // Add to top of list
      });
      _saveHistory();

    } catch (e) {
      _answer = 'Error';
    }
  }

  // Helper function to check if a string is an operator
  bool _isOperator(String s) {
    return ['÷', '×', '-', '+'].contains(s);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    bool isDark = widget.currentTheme == ThemeMode.dark;

    return Scaffold(
      // --- NEW: History Drawer ---
      drawer: _buildHistoryDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            // --- Header: Theme Toggle & History Button ---
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Builder(
                    builder: (context) => IconButton(
                      icon: Icon(Icons.history_rounded, color: isDark ? Colors.white : Colors.black),
                      onPressed: () => Scaffold.of(context).openDrawer(), // Open drawer
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                    onPressed: widget.onThemeToggle,
                  ),
                ],
              ),
            ),

            // --- Display Area ---
            Expanded(
              flex: 2,
              child: Container(
                padding: const EdgeInsets.all(24.0),
                alignment: Alignment.bottomRight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      _userInput,
                      style: textTheme.headlineSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _answer,
                      style: textTheme.headlineMedium,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ),

            // --- Button Area ---
            Expanded(
              flex: 4,
              child: Container(
                padding: const EdgeInsets.all(12.0),
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: buttons.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemBuilder: (BuildContext context, int index) {
                    final buttonText = buttons[index];
                    return CalculatorButton(
                      text: buttonText,
                      onPressed: () => _onButtonPressed(buttonText),
                      backgroundColor: _getButtonColor(buttonText, isDark),
                      textColor: _getTextColor(buttonText, isDark),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- NEW: History Drawer Widget ---
  Drawer _buildHistoryDrawer() {
    bool isDark = widget.currentTheme == ThemeMode.dark;
    return Drawer(
      backgroundColor: isDark ? const Color(0xFF1C1C1C) : Colors.white,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            color: isDark ? Colors.black : Colors.grey[200],
            child: SafeArea(
              child: Text(
                'History',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
            ),
          ),
          Expanded(
            child: _history.isEmpty
                ? Center(
              child: Text(
                'No history yet',
                style: TextStyle(color: Colors.grey[600], fontSize: 18),
              ),
            )
                : ListView.builder(
              itemCount: _history.length,
              itemBuilder: (context, index) {
                final entry = _history[index];
                final parts = entry.split(' = ');
                // Handle cases where split might fail
                final String expression = parts.isNotEmpty ? parts[0] : '';
                final String result = parts.length > 1 ? parts[1] : '';

                return ListTile(
                  title: Text(expression, style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[700])), // Expression
                  subtitle: Text('= $result', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black, fontSize: 16)), // Result
                  onTap: () {
                    // Tap to reload
                    setState(() {
                      _userInput = expression;
                      _answer = result;
                    });
                    Navigator.pop(context); // Close drawer
                  },
                );
              },
            ),
          ),
          if (_history.isNotEmpty)
            TextButton(
              onPressed: _clearHistory,
              child: const Text('Clear History', style: TextStyle(color: Colors.red)),
            ),
        ],
      ),
    );
  }

  // --- Button Color Styling ---
  Color _getButtonColor(String buttonText, bool isDark) {
    // Orange buttons for operators
    if (['÷', '×', '-', '+', '='].contains(buttonText)) {
      return Colors.orange;
    }
    // Light grey buttons for top row
    if (['AC', '%', 'DEL'].contains(buttonText)) {
      return isDark ? const Color(0xFF616161) : const Color(0xFFE0E0E0);
    }
    // Dark/White buttons for digits
    return isDark ? const Color(0xFF303030) : Colors.white;
  }

  Color _getTextColor(String buttonText, bool isDark) {
    // White text for orange buttons
    if (['÷', '×', '-', '+', '='].contains(buttonText)) {
      return Colors.white;
    }
    // Black/White text for top row
    if (['AC', '%', 'DEL'].contains(buttonText)) {
      return isDark ? Colors.white : Colors.black;
    }
    // Default text color
    return isDark ? Colors.white : Colors.black;
  }
}

// -----------------------------------------------------------------
// 3. Custom Calculator Button Widget
// -----------------------------------------------------------------
class CalculatorButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final Color backgroundColor;
  final Color textColor;

  const CalculatorButton({
    super.key,
    required this.text,
    required this.onPressed,
    required this.backgroundColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: textColor,
          shape: const CircleBorder(),
          padding: const EdgeInsets.all(16),
          elevation: 2,
        ),
        child: (text == 'DEL')
            ? const Icon(Icons.backspace_outlined, size: 28) // Use Icon for DEL
            : Text(
          text,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.normal,
          ),
        ),
      ),
    );
  }
}