import 'dart:ffi';
import 'dart:typed_data';

import 'package:meta/meta.dart';

/// Pointer and byte length returned by a generated native asset loader.
typedef EmbeddedSlice = ({Pointer<Uint8> data, int size});

final _emptyReadOnlyView = Uint8List(0).asUnmodifiableView();

/// Handle to a file embedded in a native library's read-only data section.
final class EmbeddedFile {
  /// Internal entry point called by generated `_$<name>` constants.
  @internal
  const EmbeddedFile.fromLoader({
    required this.path,
    required this.symbol,
    required EmbeddedSlice Function() loader,
  }) : _loader = loader;

  /// Package-relative POSIX path declared in `@EmbedAsset`.
  final String path;

  /// Resolved native C symbol name.
  final String symbol;

  final EmbeddedSlice Function() _loader;

  /// File length in bytes without allocating a typed-data view.
  int get length => _loader().size;

  /// Zero-copy read-only view over the native library's constant data.
  ///
  /// Attempting to mutate elements throws [UnsupportedError]. Call [clone]
  /// when a mutable Dart-owned buffer is required.
  Uint8List get bytes {
    final slice = _loader();
    if (slice.size == 0) return _emptyReadOnlyView;
    return slice.data.asTypedList(slice.size).asUnmodifiableView();
  }

  /// Allocates a mutable Dart-owned copy of the embedded bytes on the heap.
  Uint8List clone() {
    final slice = _loader();
    if (slice.size == 0) return Uint8List(0);
    return Uint8List.fromList(slice.data.asTypedList(slice.size));
  }
}
