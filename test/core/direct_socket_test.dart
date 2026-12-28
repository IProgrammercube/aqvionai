import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/core/ssh/direct_socket.dart';

void main() {
  test('key presses are sent without waiting for the server', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    server.listen((client) => client.listen(client.add));

    final socket = await DirectSocket.connect('127.0.0.1', server.port);
    addTearDown(socket.destroy);
    // TCP_NODELAY is option 1 on every platform.
    final option =
        RawSocketOption(RawSocketOption.levelTcp, 1, Uint8List(4));
    expect((socket.sink as Socket).getRawOption(option), isNot(everyElement(0)));

    socket.sink.add([108, 115]);
    expect(await socket.stream.first, [108, 115]);
  });
}
