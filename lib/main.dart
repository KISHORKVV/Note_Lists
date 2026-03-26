import 'dart:convert';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

// ----- Data Model -----
class JournalEntry {
  final String id;
  final String date;
  final String content;
  final int color;

  JournalEntry({required this.id, required this.date, required this.content, required this.color});

  Map<String, dynamic> toMap() => {'id': id, 'date': date, 'content': content, 'color': color};

  factory JournalEntry.fromMap(Map<String, dynamic> map) => JournalEntry(
      id: map['id'], date: map['date'], content: map['content'], color: map['color']);
}

const List<Color> pastelColors = [
  Color(0xFFD4EAD6), Color(0xFFF7D1D6), Color(0xFFE2D4F0),
  Color(0xFFFFE4D6), Color(0xFFD6E4F0), Color(0xFFFFF1D6),
];

void main() => runApp(const SoulJournalApp());

class SoulJournalApp extends StatelessWidget {
  const SoulJournalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'soulJournal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFF4F1EA)),
        useMaterial3: true,
      ),
      home: const JournalScreen(),
    );
  }
}

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});
  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  final List<JournalEntry> _entries = [];
  bool _isLoading = true;
  double _scrollOffset = 0.0;
  static const String _prefsKey = 'journal_entries';

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  Future<void> _loadEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_prefsKey);
    if (jsonString != null) {
      final List<dynamic> jsonList = jsonDecode(jsonString);
      final loaded = jsonList.map((e) => JournalEntry.fromMap(e)).toList();
      _entries.addAll(loaded);
    }
    setState(() => _isLoading = false);
  }

  Future<void> _saveEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = _entries.map((e) => e.toMap()).toList();
    await prefs.setString(_prefsKey, jsonEncode(jsonList));
  }

  void _addEntry(JournalEntry entry) {
    setState(() {
      _entries.insert(0, entry);
    });
    _saveEntries();
  }

  void _updateEntry(JournalEntry entry) {
    final index = _entries.indexWhere((e) => e.id == entry.id);
    if (index >= 0) {
      setState(() => _entries[index] = entry);
      _saveEntries();
    }
  }

  void _deleteEntry(String id, int displayIndex) {
    setState(() {
      _entries.removeAt(displayIndex);
    });
    _saveEntries();
  }

  void _confirmDelete(JournalEntry entry, int index) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFFF6F4EE),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Delete Story?', style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: const Color(0xFF3A3A3A))),
          content: Text('Are you sure you want to delete this story?', style: GoogleFonts.poppins(color: Colors.black54)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: GoogleFonts.inter(color: Colors.black45)),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _deleteEntry(entry.id, index);
              },
              child: Text('Delete', style: GoogleFonts.inter(color: const Color(0xFFFF5252), fontWeight: FontWeight.w600)),
            ),
          ],
        );
      }
    );
  }

  void _openEditor({JournalEntry? existingEntry}) {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, animation, secondaryAnimation) {
          return EntryEditorScreen(
            existingEntry: existingEntry,
            onSave: (entry) {
              if (existingEntry != null) {
                if (entry.content.trim().isEmpty) {
                  final idx = _entries.indexWhere((e) => e.id == entry.id);
                  if (idx >= 0) _deleteEntry(entry.id, idx);
                } else {
                  _updateEntry(entry);
                }
              } else {
                if (entry.content.trim().isNotEmpty) _addEntry(entry);
              }
            },
          );
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFFF6F4EE);

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(child: FilmGrain(scrollOffset: _scrollOffset)),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 24.0, top: 30.0, bottom: 20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.spa_rounded, color: Color(0xFF888888), size: 28),
                          const SizedBox(width: 8),
                          Text(
                            'soulJournal',
                            style: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w500, color: const Color(0xFF3A3A3A), letterSpacing: -1.2),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Your mind\'s quiet resting place.',
                        style: GoogleFonts.inter(fontSize: 13, color: Colors.black45, letterSpacing: 0.3, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: Colors.grey))
                      : _entries.isEmpty
                          ? Center(
                              child: Text('ningalde story evide start cheyunuu...!',
                                  style: GoogleFonts.poppins(fontSize: 15, color: Colors.black45, fontWeight: FontWeight.w500)),
                            )
                          : NotificationListener<ScrollNotification>(
                              onNotification: (notif) {
                                setState(() => _scrollOffset = notif.metrics.pixels);
                                return true;
                              },
                              child: MasonryGridView.count(
                                crossAxisCount: 2,
                                mainAxisSpacing: 20,
                                crossAxisSpacing: 20,
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10).copyWith(bottom: 80),
                                itemCount: _entries.length,
                                itemBuilder: (context, index) {
                                  final entry = _entries[index];
                                  return GestureDetector(
                                    onTap: () => _openEditor(existingEntry: entry),
                                    child: Hero(
                                      tag: 'entry_${entry.id}',
                                      child: ScrapbookCard(
                                        entry: entry,
                                        index: index,
                                        onDelete: () => _confirmDelete(entry, index),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'entry_new',
        onPressed: () => _openEditor(),
        backgroundColor: bgColor,
        elevation: 0,
        highlightElevation: 0,
        shape: const CircleBorder(side: BorderSide(color: Color(0xFFDCD6CC), width: 1)),
        child: const Icon(Icons.add, color: Color(0xFF555555), size: 28),
      ),
    );
  }
}

class EntryEditorScreen extends StatefulWidget {
  final JournalEntry? existingEntry;
  final Function(JournalEntry) onSave;

  const EntryEditorScreen({super.key, this.existingEntry, required this.onSave});

  @override
  State<EntryEditorScreen> createState() => _EntryEditorScreenState();
}

class _EntryEditorScreenState extends State<EntryEditorScreen> with SingleTickerProviderStateMixin {
  late TextEditingController _controller;
  late Color _currentColor;
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;
  
  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.existingEntry?.content ?? '');
    _currentColor = widget.existingEntry != null ? Color(widget.existingEntry!.color) : pastelColors[0];

    _shakeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    _shakeAnimation = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 10.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 10.0, end: -10.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -10.0, end: 10.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 10.0, end: 0.0), weight: 1),
    ]).animate(_shakeController);
  }

  @override
  void dispose() {
    _controller.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  void _onTextChanged(String text) {
    if (text.length > 100) {
      _controller.text = text.substring(0, 100);
      _controller.selection = TextSelection.collapsed(offset: 100);
      HapticFeedback.vibrate();
      if (!_shakeController.isAnimating) _shakeController.forward(from: 0.0);
      return;
    }
    setState(() {
      _currentColor = pastelColors[(text.length ~/ 15) % pastelColors.length];
    });
  }

  void _saveAndClose() {
    final now = DateTime.now();
    final months = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
    widget.onSave(JournalEntry(
      id: widget.existingEntry?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      date: widget.existingEntry?.date ?? '${months[now.month - 1]} ${now.day.toString().padLeft(2, '0')}',
      content: _controller.text,
      color: _currentColor.value,
    ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    Widget screenContent = AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      color: _currentColor,
      padding: EdgeInsets.only(left: 24, right: 24, top: topPadding + 20, bottom: 20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.close, color: Colors.black54),
                onPressed: () => Navigator.pop(context),
                padding: EdgeInsets.zero,
                alignment: Alignment.centerLeft,
              ),
              Text(widget.existingEntry != null ? 'Edit Story' : 'New Story',
                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black38, letterSpacing: 1.0),
              ),
              Row(
                children: [
                  Text('${_controller.text.length}/100', style: GoogleFonts.inter(fontSize: 12, color: Colors.black45, fontWeight: FontWeight.w600)),
                  const SizedBox(width: 16),
                  TextButton(
                    onPressed: _saveAndClose,
                    style: TextButton.styleFrom(backgroundColor: Colors.white.withAlpha(102), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                    child: Text('Save', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black87)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 32),
          Expanded(
            child: AnimatedBuilder(
              animation: _shakeAnimation,
              builder: (context, child) => Transform.translate(
                offset: Offset(_shakeAnimation.value, 0),
                child: child,
              ),
              child: TextField(
                controller: _controller,
                autofocus: true,
                maxLines: null,
                expands: true,
                keyboardType: TextInputType.multiline,
                onChanged: _onTextChanged,
                style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w500, color: const Color(0xFF222222), height: 1.5),
                decoration: InputDecoration(hintText: 'Start writing...', hintStyle: GoogleFonts.poppins(color: Colors.black26), border: InputBorder.none),
                cursorColor: Colors.black45,
              ),
            ),
          ),
        ],
      ),
    );

    final heroTag = widget.existingEntry != null ? 'entry_${widget.existingEntry!.id}' : 'entry_new';
    
    return Scaffold(
      body: Hero(
        tag: heroTag, 
        child: Material(color: Colors.transparent, child: screenContent)
      )
    );
  }
}

class ScrapbookCard extends StatefulWidget {
  final JournalEntry entry;
  final int index;
  final VoidCallback? onDelete;

  const ScrapbookCard({super.key, required this.entry, required this.index, this.onDelete});

  @override
  State<ScrapbookCard> createState() => _ScrapbookCardState();
}

class _ScrapbookCardState extends State<ScrapbookCard> {
  bool _showDelete = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: () {
        HapticFeedback.heavyImpact();
        setState(() => _showDelete = !_showDelete);
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          _buildCard(),
          if (_showDelete)
            Positioned(
              top: -8, right: -8,
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.mediumImpact();
                  if (widget.onDelete != null) widget.onDelete!();
                  setState(() => _showDelete = false);
                },
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(color: Color(0xFFFF5252), shape: BoxShape.circle),
                  child: const Icon(Icons.close, color: Colors.white, size: 16),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCard() {
    return Material(
      type: MaterialType.transparency,
      child: Container(
        constraints: const BoxConstraints(minHeight: 180),
        decoration: BoxDecoration(
          color: Color(widget.entry.color),
          borderRadius: BorderRadius.circular(24), 
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 15, offset: const Offset(4, 6))],
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min, // Vital for Masonry layout spacing
          children: [
            Text(widget.entry.date, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black45, letterSpacing: 0.5)),
            const SizedBox(height: 12),
            Text(widget.entry.content, style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w500, color: const Color(0xFF333333), height: 1.4)),
          ],
        ),
      ),
    );
  }
}

class FilmGrain extends StatelessWidget {
  final double scrollOffset;
  const FilmGrain({super.key, this.scrollOffset = 0.0});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: FilmGrainPainter(scrollOffset), size: Size.infinite);
  }
}

class FilmGrainPainter extends CustomPainter {
  final double scrollOffset;
  FilmGrainPainter(this.scrollOffset);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width == 0 || size.height == 0) return;
    final random = Random(42);
    final paint = Paint()..color = Colors.black.withAlpha(4)..strokeWidth = 1;

    final numDots = (size.width * size.height * 0.08).toInt();
    List<Offset> points = List.generate(numDots, (index) {
      double rawY = random.nextDouble() * size.height;
      double shiftedY = (rawY - scrollOffset * 0.15) % size.height;
      if (shiftedY < 0) shiftedY += size.height;
      return Offset(random.nextDouble() * size.width, shiftedY);
    });
    canvas.drawPoints(PointMode.points, points, paint);
  }

  @override
  bool shouldRepaint(covariant FilmGrainPainter oldDelegate) => oldDelegate.scrollOffset != scrollOffset;
}
