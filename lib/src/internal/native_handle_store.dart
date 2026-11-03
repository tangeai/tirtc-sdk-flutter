import 'dart:ffi';

final class TiRtcNativeHandleEntry<T extends NativeType, M> {
  TiRtcNativeHandleEntry({required this.pointer, this.metadata});

  final Pointer<T> pointer;
  M? metadata;
}

final class TiRtcNativeHandleStore<T extends NativeType, M> {
  final Map<int, TiRtcNativeHandleEntry<T, M>> _entries = <int, TiRtcNativeHandleEntry<T, M>>{};

  int register(Pointer<T> pointer, {M? metadata}) {
    final int handle = pointer.address;
    _entries[handle] = TiRtcNativeHandleEntry<T, M>(pointer: pointer, metadata: metadata);
    return handle;
  }

  bool contains(int handle) {
    return _entries.containsKey(handle);
  }

  TiRtcNativeHandleEntry<T, M>? entryOf(int handle) {
    return _entries[handle];
  }

  TiRtcNativeHandleEntry<T, M>? remove(int handle) {
    return _entries.remove(handle);
  }

  Iterable<TiRtcNativeHandleEntry<T, M>> get entries => _entries.values;

  void clear() {
    _entries.clear();
  }

  bool get isEmpty => _entries.isEmpty;

  bool get isNotEmpty => _entries.isNotEmpty;
}
