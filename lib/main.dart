import 'package:excel/excel.dart' hide Border;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Excel Viewer',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const ExcelViewerScreen(),
    );
  }
}

class ExcelViewerScreen extends StatefulWidget {
  const ExcelViewerScreen({super.key});

  @override
  State<ExcelViewerScreen> createState() => _ExcelViewerScreenState();
}

class ExcelSheetData {
  final String name;
  final List<List<String>> rows;
  final int maxColumns;

  const ExcelSheetData({
    required this.name,
    required this.rows,
    required this.maxColumns,
  });
}

class _ExcelViewerScreenState extends State<ExcelViewerScreen> {
  bool _loading = false;
  String? _error;
  String? _fileName;
  List<ExcelSheetData> _sheets = const [];
  int _selectedSheetIndex = 0;

  Future<void> _pickExcelFile() async {
    setState(() {
      _loading = true;
      _error = null;
      _fileName = null;
      _sheets = const [];
      _selectedSheetIndex = 0;
    });

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['xlsx', 'xls'],
        withData: true,
      );

      if (!mounted) return;

      if (result == null || result.files.isEmpty) {
        setState(() {
          _loading = false;
        });
        return;
      }

      final picked = result.files.single;
      final bytes = picked.bytes;
      if (bytes == null) {
        throw Exception('No file bytes received from picker.');
      }

      final excel = Excel.decodeBytes(bytes);
      final sheets = <ExcelSheetData>[];

      for (final name in excel.tables.keys) {
        final sheet = excel.tables[name];
        if (sheet == null) continue;

        final maxCols = sheet.rows.fold<int>(
          0,
          (m, row) => row.length > m ? row.length : m,
        );

        final rows = <List<String>>[];
        for (final row in sheet.rows) {
          rows.add(List<String>.generate(maxCols, (i) {
            final cell = (i < row.length) ? row[i] : null;
            return cell?.value?.toString() ?? '';
          }));
        }

        sheets.add(
          ExcelSheetData(name: name, rows: rows, maxColumns: maxCols),
        );
      }

      setState(() {
        _fileName = picked.name;
        _sheets = sheets;
        _selectedSheetIndex = 0;
        _loading = false;
        if (_sheets.isEmpty) {
          _error = 'No sheets found in this Excel file.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Failed to read Excel file: $e';
      });
    }
  }

  ExcelSheetData? get _selectedSheet {
    if (_sheets.isEmpty) return null;
    final idx =
        (_selectedSheetIndex >= 0 && _selectedSheetIndex < _sheets.length)
            ? _selectedSheetIndex
            : 0;
    return _sheets[idx];
  }

  @override
  Widget build(BuildContext context) {
    final sheet = _selectedSheet;

    const maxRowsToShow = 200;
    final rowsToShow = (sheet == null)
        ? const <List<String>>[]
        : (sheet.rows.length <= maxRowsToShow
            ? sheet.rows
            : sheet.rows.take(maxRowsToShow).toList(growable: false));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Excel Viewer'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: _loading ? null : _pickExcelFile,
              icon: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.upload_file),
              label: Text(_loading ? 'Loading...' : 'Select Excel File'),
            ),
            const SizedBox(height: 12),
            if (_fileName != null) ...[
              Text(
                _fileName!,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
            ],
            if (_error != null) ...[
              _ErrorBanner(message: _error!),
              const SizedBox(height: 12),
            ],
            if (_sheets.isNotEmpty) ...[
              Row(
                children: [
                  const Text('Sheet:'),
                  const SizedBox(width: 12),
                  DropdownButton<int>(
                    value: _selectedSheetIndex,
                    items: [
                      for (var i = 0; i < _sheets.length; i++)
                        DropdownMenuItem(
                          value: i,
                          child: Text(_sheets[i].name),
                        ),
                    ],
                    onChanged: _loading
                        ? null
                        : (value) {
                            if (value == null) return;
                            setState(() {
                              _selectedSheetIndex = value;
                            });
                          },
                  ),
                  const Spacer(),
                  if (sheet != null)
                    Text('${sheet.rows.length} rows, ${sheet.maxColumns} cols'),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: sheet == null
                    ? const Center(child: Text('No sheet selected'))
                    : _SheetTable(
                        rows: rowsToShow,
                        maxColumns: sheet.maxColumns,
                        clipped: sheet.rows.length > maxRowsToShow,
                      ),
              ),
            ] else if (!_loading && _error == null) ...[
              const Expanded(
                child: Center(
                  child: Text('Pick an Excel file (.xlsx/.xls) to view it.'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.colorScheme.error),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: theme.colorScheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: theme.colorScheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetTable extends StatelessWidget {
  final List<List<String>> rows;
  final int maxColumns;
  final bool clipped;

  const _SheetTable({
    required this.rows,
    required this.maxColumns,
    required this.clipped,
  });

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return const Center(child: Text('This sheet is empty.'));
    }

    final columns = <DataColumn>[
      const DataColumn(label: Text('#')),
      for (var c = 0; c < maxColumns; c++)
        DataColumn(label: Text(_excelColumnName(c))),
    ];

    final dataRows = <DataRow>[
      for (var r = 0; r < rows.length; r++)
        DataRow(
          cells: [
            DataCell(Text('${r + 1}')),
            for (var c = 0; c < maxColumns; c++)
              DataCell(
                Text(
                  c < rows[r].length ? rows[r][c] : '',
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                ),
              ),
          ],
        ),
    ];

    final table = DataTable(
      columns: columns,
      rows: dataRows,
      headingRowHeight: 40,
      dataRowMinHeight: 36,
      dataRowMaxHeight: 48,
      columnSpacing: 24,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (clipped)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Showing first ${rows.length} rows.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        Expanded(
          child: Scrollbar(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                scrollDirection: Axis.vertical,
                child: table,
              ),
            ),
          ),
        ),
      ],
    );
  }

  static String _excelColumnName(int index) {
    var n = index + 1;
    var name = '';
    while (n > 0) {
      final rem = (n - 1) % 26;
      name = String.fromCharCode(65 + rem) + name;
      n = (n - 1) ~/ 26;
    }
    return name;
  }
}
