/// Minimal CSV writer (RFC 4180 quoting).
class CsvWriter {
  final StringBuffer _buffer = StringBuffer();

  void writeRow(List<Object?> cells) {
    _buffer.writeln(cells.map(_escape).join(','));
  }

  String _escape(Object? value) {
    final text = value?.toString() ?? '';
    final needsQuotes = text.contains(',') ||
        text.contains('"') ||
        text.contains('\n') ||
        text.contains('\r');
    if (!needsQuotes) return text;
    return '"${text.replaceAll('"', '""')}"';
  }

  @override
  String toString() => _buffer.toString();
}

String toCsv(List<String> header, Iterable<List<Object?>> rows) {
  final writer = CsvWriter()..writeRow(header);
  for (final row in rows) {
    writer.writeRow(row);
  }
  return writer.toString();
}
