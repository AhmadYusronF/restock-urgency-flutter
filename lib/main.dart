import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/brand_tokens.dart';
import 'core/sugeno_engine.dart';
import 'data/evaluation_db.dart';
import 'data/evaluation_record.dart';
import 'screens/about_screen.dart';
import 'screens/calculator_screen.dart';
import 'screens/history_screen.dart';
import 'widgets/shared_widgets.dart';

const String kRulesAssetPath = 'assets/rules/rules_sugeno_v2.json';
const String kSumsAssetPath = 'assets/rules/SHA256SUMS.txt';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RestockUrgencyBootstrap());
}

/// Loads pinned rule assets, verifies SHA-256 checksums, and opens local SQLite.
class RestockUrgencyBootstrap extends StatefulWidget {
  const RestockUrgencyBootstrap({super.key});

  @override
  State<RestockUrgencyBootstrap> createState() =>
      _RestockUrgencyBootstrapState();
}

class _RestockUrgencyBootstrapState extends State<RestockUrgencyBootstrap> {
  late final Future<_AppDeps> _initFuture;

  @override
  void initState() {
    super.initState();
    _initFuture = _initialize();
  }

  Future<_AppDeps> _initialize() async {
    final rulesBytes = await rootBundle.load(kRulesAssetPath);
    final rulesRaw = rulesBytes.buffer.asUint8List(
      rulesBytes.offsetInBytes,
      rulesBytes.lengthInBytes,
    );
    final rulesJsonStr = utf8.decode(rulesRaw);
    final sumsContent = await rootBundle.loadString(kSumsAssetPath);

    final report = verifyChecksumsFromBytes(
      sumsContent: sumsContent,
      filesBytes: {'rules_sugeno_v2.json': rulesRaw},
    );

    final engine = SugenoEngine.fromJsonString(rulesJsonStr);
    final db = await EvaluationDb.open();
    return _AppDeps(engine: engine, db: db, checksumReport: report);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_AppDeps>(
      future: _initFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return MaterialApp(
            title: 'Restock Urgency',
            theme: buildRestockTheme(),
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'Gagal memuat aset aturan lokal: ${snapshot.error}',
                      style: const TextStyle(color: BrandColors.error),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return MaterialApp(
            title: 'Restock Urgency',
            theme: buildRestockTheme(),
            debugShowCheckedModeBanner: false,
            home: const Scaffold(
              body: Center(
                child: CircularProgressIndicator(color: BrandColors.primary),
              ),
            ),
          );
        }

        final deps = snapshot.data!;
        return RestockUrgencyApp(
          engine: deps.engine,
          db: deps.db,
          checksumReport: deps.checksumReport,
        );
      },
    );
  }
}

class _AppDeps {
  const _AppDeps({
    required this.engine,
    required this.db,
    required this.checksumReport,
  });

  final SugenoEngine engine;
  final EvaluationDb db;
  final ChecksumReport checksumReport;
}

class RestockUrgencyApp extends StatelessWidget {
  const RestockUrgencyApp({
    super.key,
    required this.engine,
    required this.db,
    required this.checksumReport,
  });

  final SugenoEngine engine;
  final EvaluationDb db;
  final ChecksumReport checksumReport;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Restock Urgency',
      theme: buildRestockTheme(),
      debugShowCheckedModeBanner: false,
      home: HomeShell(
        engine: engine,
        db: db,
        checksumReport: checksumReport,
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.engine,
    required this.db,
    required this.checksumReport,
  });

  final SugenoEngine engine;
  final EvaluationDb db;
  final ChecksumReport checksumReport;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  List<EvaluationRecord> _records = const [];

  @override
  void initState() {
    super.initState();
    _reloadRecords();
  }

  Future<void> _reloadRecords() async {
    final rows = await widget.db.listAll();
    if (!mounted) return;
    setState(() => _records = rows);
  }

  Future<void> _saveEvaluation(EvaluationRecord record) async {
    await widget.db.insert(record);
    await _reloadRecords();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Hasil evaluasi disimpan ke Riwayat Lokal.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _tabIndex,
          children: [
            CalculatorScreen(
              engine: widget.engine,
              onSaveEvaluation: _saveEvaluation,
            ),
            HistoryScreen(
              records: _records,
              db: widget.db,
              onChanged: _reloadRecords,
            ),
            AboutScreen(
              engine: widget.engine,
              checksumReport: widget.checksumReport,
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          child: FloatingPillNav(
            currentIndex: _tabIndex,
            onSelect: (idx) => setState(() => _tabIndex = idx),
          ),
        ),
      ),
    );
  }
}
