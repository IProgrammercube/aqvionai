import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/core/ssh/ssh_service.dart';

void main() {
  test('decodes output in the form dartssh2 sends it', () async {
    final bytes = Uint8List.fromList(utf8.encode('first\ncafé\nlast'));
    // Split inside the two bytes of "é", as a network packet may be.
    final split = bytes.indexOf(0xC3) + 1;
    final Stream<Uint8List> output = Stream.fromIterable(
        [bytes.sublist(0, split), bytes.sublist(split)]);
    expect(await sshLines(output).toList(), ['first', 'café', 'last']);
  });
}
