import 'dart:ffi';

import 'generated/runtime_bindings.g.dart' as abi;

/// Internal bridge that transfers Runtime-owned callback tasks onto the Dart isolate.
///
/// Uses a process-wide singleton listener (`keepIsolateAlive = false`) so closing an
/// individual Dart controller never drops already-queued native callback tasks; Runtime's
/// `CallbackGate` closed tombstone skips user handlers and releases each task cleanly.
final class TiRtcRuntimeCallbackDispatcher {
  TiRtcRuntimeCallbackDispatcher();

  static final NativeCallable<Void Function(abi.TiCallbackTaskFn, Pointer<Void>, Pointer<Void>)> _sharedCallable =
      NativeCallable<Void Function(abi.TiCallbackTaskFn, Pointer<Void>, Pointer<Void>)>.listener((
    abi.TiCallbackTaskFn task,
    Pointer<Void> taskData,
    Pointer<Void> _,
  ) {
    final void Function(Pointer<Void>) invoke = task.asFunction();
    invoke(taskData);
  })
        ..keepIsolateAlive = false;

  abi.TiCallbackDispatchFn get nativeFunction => _sharedCallable.nativeFunction;

  void writeTo(abi.TiCallbackDispatcher target) {
    target
      ..dispatch = _sharedCallable.nativeFunction
      ..user_data = nullptr;
  }

  void close() {
    // Keep the shared isolate listener open so queued native callback tasks drain cleanly.
  }
}
