import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';

/// A network connection that sends every key press at once.
///
/// The one in dartssh2 holds small packets back until the server has confirmed
/// the one before, which doubles the delay when typing on a distant server.
class DirectSocket implements SSHSocket {
  DirectSocket._(this._socket);

  static Future<DirectSocket> connect(String host, int port,
      {Duration? timeout}) async {
    final socket = await Socket.connect(host, port, timeout: timeout);
    socket.setOption(SocketOption.tcpNoDelay, true);
    return DirectSocket._(socket);
  }

  final Socket _socket;

  @override
  Stream<Uint8List> get stream => _socket;

  @override
  StreamSink<List<int>> get sink => _socket;

  @override
  Future<void> get done => _socket.done;

  @override
  Future<void> close() async => await _socket.close();

  @override
  void destroy() => _socket.destroy();

  @override
  Future<void> flush() async => await _socket.flush();
}
