import 'dart:convert';

/// Colours and other control codes, which would show up as odd characters.
final _codes = RegExp(r'\x1b\[[0-9;?]*[ -/]*[@-~]|[\x00-\x08\x0b-\x1f\x7f]');

String cleanServerText(String text) =>
    text.replaceAll(_codes, '').replaceAll('\t', '    ').trimRight();

/// The lines of a command's output, as they arrive.
Stream<String> serverLines(Stream<List<int>> output) =>
    const Utf8Decoder(allowMalformed: true)
        .bind(output)
        .transform(const LineSplitter());
