import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

const defaultLines = 300_000;
const brokenEvery = 1000;
const firstYear = 1990;
const yearSpan = 30;
const bytesInMegabyte = 1024 * 1024;

Future<void> main(List<String> args) async {
  final count = int.tryParse(args.firstOrNull ?? '') ?? defaultLines;
  final file = File(p.join('build', 'large.csv'));
  await file.parent.create(recursive: true);
  final sink = file.openWrite();
  await sink.addStream(
    Stream.fromIterable(Iterable.generate(count, (i) => '${csvLine(i + 1)}\n'))
        .transform(utf8.encoder),
  );
  await sink.close();
  final megabytes = await file.length() / bytesInMegabyte;
  print('${file.path}: рядків $count, ${megabytes.toStringAsFixed(1)} МБ');
}

String csvLine(int number) {
  final minutes = number % brokenEvery == 0 ? 'сорок' : '${15 + number % 180}';
  final year = firstYear + number % yearSpan;
  return 'Тестова гра $number;Видавець ${number % 50};2-4;$minutes;'
      '2.5;$year;2024-05-17;+380501234567';
}
