import 'dart:typed_data';

class SecureBuffer {
  Uint8List _buffer;
  final int _length;

  SecureBuffer(Uint8List data)
    : _buffer = Uint8List.fromList(data),
      _length = data.length;

  Uint8List get buffer => _buffer;
  int get length => _length;

  Uint8List toBytes() {
    return Uint8List.fromList(_buffer);
  }

  String toHex() {
    return _buffer.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  void wipe() {
    for (var i = 0; i < _buffer.length; i++) {
      _buffer[i] = 0;
    }
  }

  void dispose() {
    wipe();
    _buffer = Uint8List(0);
  }
}
