import 'dart:math';

import 'package:flutter/material.dart';

void main() {
  runApp(const AhmRaffleApp());
}

class AhmRaffleApp extends StatelessWidget {
  const AhmRaffleApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF6750A4);
    return MaterialApp(
      title: 'AHM Raffle',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        useMaterial3: true,
        fontFamily: 'Arial',
        scaffoldBackgroundColor: const Color(0xFFF7F5FA),
      ),
      home: const RaffleHomePage(),
    );
  }
}

class RaffleHomePage extends StatefulWidget {
  const RaffleHomePage({super.key});

  @override
  State<RaffleHomePage> createState() => _RaffleHomePageState();
}

class _RaffleHomePageState extends State<RaffleHomePage>
    with SingleTickerProviderStateMixin {
  final _inputController = TextEditingController();
  final _singleNameController = TextEditingController();
  final _winnerCountController = TextEditingController(text: '1');
  final _random = Random.secure();
  final List<String> _participants = [];
  final List<String> _winners = [];
  late final AnimationController _spinController;
  int _winnerCount = 1;
  bool _isDrawing = false;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
  }

  @override
  void dispose() {
    _inputController.dispose();
    _singleNameController.dispose();
    _winnerCountController.dispose();
    _spinController.dispose();
    super.dispose();
  }

  void _addSingleParticipant() {
    final name = _singleNameController.text.trim();
    if (name.isEmpty) return;
    setState(() {
      _participants.add(name);
      _singleNameController.clear();
    });
  }

  void _updateWinnerCount(String value) {
    final parsed = int.tryParse(value.trim());
    if (parsed != null && parsed > 0) {
      setState(() => _winnerCount = parsed);
    }
  }

  void _addParticipants() {
    final names = _inputController.text
        .split(RegExp(r'[\r\n,;]+'))
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty)
        .toList();

    if (names.isEmpty) return;
    setState(() {
      _participants.addAll(names);
      _inputController.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${names.length} شرکت‌کننده اضافه شد')),
    );
  }

  Future<void> _drawWinners() async {
    if (_isDrawing || _participants.isEmpty) return;
    final requestedCount = int.tryParse(_winnerCountController.text.trim());
    if (requestedCount == null || requestedCount < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعداد برنده‌ها را با یک عدد صحیح مثبت وارد کن.')),
      );
      return;
    }
    if (requestedCount > _participants.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعداد برنده‌ها نمی‌تواند از تعداد شرکت‌کنندگان بیشتر باشد.')),
      );
      return;
    }
    final count = requestedCount;
    setState(() {
      _isDrawing = true;
      _winners.clear();
    });

    await _spinController.forward(from: 0);

    final pool = List<String>.of(_participants);
    final selected = <String>[];
    for (var i = 0; i < count; i++) {
      final index = _random.nextInt(pool.length);
      selected.add(pool.removeAt(index));
    }

    if (!mounted) return;
    setState(() {
      _winners.addAll(selected);
      _isDrawing = false;
    });
  }

  void _reset() {
    setState(() {
      _participants.clear();
      _winners.clear();
      _winnerCount = 1;
      _winnerCountController.text = '1';
    });
  }

  @override
  Widget build(BuildContext context) {
    final canDraw = _participants.isNotEmpty && !_isDrawing;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('AHM Raffle'),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: 'پاک‌کردن همه اطلاعات',
              onPressed: _participants.isEmpty ? null : _reset,
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 850),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const _IntroCard(),
                  const SizedBox(height: 18),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('افزودن دستی شرکت‌کننده',
                              style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _singleNameController,
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: (_) => _addSingleParticipant(),
                                  decoration: const InputDecoration(
                                    hintText: 'نام یک شرکت‌کننده',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              FilledButton(
                                onPressed: _addSingleParticipant,
                                child: const Text('افزودن'),
                              ),
                            ],
                          ),
                          const Divider(height: 28),
                          Text('افزودن چند نفر باهم',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 8),
                          Text(
                            'هر نام را در یک خط بنویس یا نام‌ها را با ویرگول جدا کن.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _inputController,
                            minLines: 3,
                            maxLines: 6,
                            decoration: const InputDecoration(
                              hintText: 'مثلاً:\nآراد\nسارا\nپارسا',
                              border: OutlineInputBorder(),
                              alignLabelWithHint: true,
                            ),
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: _addParticipants,
                            icon: const Icon(Icons.person_add_alt_1),
                            label: const Text('افزودن به فهرست'),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'تعداد شرکت‌کنندگان: ${_participants.length}',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('تنظیم قرعه‌کشی',
                              style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _winnerCountController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'تعداد دلخواه برنده‌ها',
                              helperText: 'هر عدد مثبتی وارد کن؛ تعداد برنده‌ها نباید از شرکت‌کنندگان بیشتر باشد.',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: _updateWinnerCount,
                          ),
                          const SizedBox(height: 18),
                          AnimatedBuilder(
                            animation: _spinController,
                            builder: (context, child) => Transform.rotate(
                              angle: _spinController.value * pi * 8,
                              child: child,
                            ),
                            child: const Icon(
                              Icons.casino_rounded,
                              size: 76,
                              color: Color(0xFF6750A4),
                            ),
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: canDraw ? _drawWinners : null,
                            icon: const Icon(Icons.casino),
                            label: Text(_isDrawing
                                ? 'در حال انتخاب...'
                                : 'شروع انتخاب تصادفی'),
                          ),
                          if (_participants.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text(
                                'برای شروع، ابتدا شرکت‌کننده اضافه کن.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('نتیجه انتخاب',
                              style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 10),
                          if (_winners.isEmpty)
                            const Text(
                              'هنوز برنده‌ای انتخاب نشده است.',
                              textAlign: TextAlign.center,
                            )
                          else
                            ..._winners.asMap().entries.map(
                                  (entry) => ListTile(
                                    leading: CircleAvatar(
                                      child: Text('${entry.key + 1}'),
                                    ),
                                    title: Text(
                                      entry.value,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: const Text('برنده'),
                                    trailing: const Icon(
                                      Icons.emoji_events_rounded,
                                      color: Color(0xFFE0A000),
                                    ),
                                  ),
                                ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'نسخه آزمایشی ۰.۱.۰ • اطلاعات این نمونه پس از بستن برنامه باقی نمی‌ماند.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IntroCard extends StatelessWidget {
  const _IntroCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFF6750A4), Color(0xFF9675D8)],
        ),
      ),
      child: const Column(
        children: [
          Icon(Icons.stars_rounded, color: Colors.white, size: 42),
          SizedBox(height: 8),
          Text(
            'انتخابی ساده، شفاف و آفلاین',
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'ابزار رایگان انتخاب تصادفی برای دورهمی‌ها و فعالیت‌های آموزشی',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }
}
