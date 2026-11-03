import 'generated/runtime_bindings.g.dart' as abi;
import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'native_api.dart';
import 'runtime_callback_dispatcher.dart';

typedef TiRtcConnCommandCallback = void Function(int commandId, Uint8List data);
typedef TiRtcConnStreamMessageCallback = void Function(
  int streamId,
  int timestampMs,
  Uint8List data,
);
typedef TiRtcOutputSizeChangedCallback = void Function(int width, int height);
typedef TiRtcErrorCallback = void Function(int code, String? message);

typedef TiRtcConnServiceConnectedCallback = void Function(
  Pointer<abi.TiRtcConn> connection,
);

final class TiRtcConnCallbacks {
  TiRtcConnCallbacks({
    required int handle,
    required void Function(int state, int errorCode) onStateChanged,
    required TiRtcConnCommandCallback onCommand,
    required TiRtcConnStreamMessageCallback onStreamMessage,
  })  : userData = Pointer<Void>.fromAddress(handle),
        _dispatcher = TiRtcRuntimeCallbackDispatcher(),
        _callbacks = calloc<abi.TiRtcConnCallbacks>(),
        _onStateChangedCallable = NativeCallable<
            Void Function(
              Pointer<abi.TiRtcConn>,
              Uint32,
              Int32,
              Pointer<Void>,
            )>.isolateLocal((
          Pointer<abi.TiRtcConn> _,
          int state,
          int errorCode,
          Pointer<Void> __,
        ) {
          onStateChanged(state, errorCode);
        }),
        _onCommandCallable = NativeCallable<
            Void Function(
              Pointer<abi.TiRtcConn>,
              Uint32,
              Pointer<Uint8>,
              Uint64,
              Pointer<Void>,
            )>.isolateLocal((
          Pointer<abi.TiRtcConn> _,
          int commandId,
          Pointer<Uint8> payload,
          int payloadSize,
          Pointer<Void> __,
        ) {
          onCommand(commandId, _bytesFromPointer(payload.cast(), payloadSize));
        }),
        _onStreamMessageCallable = NativeCallable<
            Void Function(
              Pointer<abi.TiRtcConn>,
              Uint8,
              Uint32,
              Pointer<Uint8>,
              Uint64,
              Pointer<Void>,
            )>.isolateLocal((
          Pointer<abi.TiRtcConn> _,
          int streamId,
          int timestampMs,
          Pointer<Uint8> payload,
          int payloadSize,
          Pointer<Void> __,
        ) {
          onStreamMessage(streamId, timestampMs, _bytesFromPointer(payload.cast(), payloadSize));
        }) {
    _callbacks.ref
      ..on_state_changed = _onStateChangedCallable.nativeFunction
      ..on_command = _onCommandCallable.nativeFunction
      ..on_stream_message = _onStreamMessageCallable.nativeFunction
      ..on_subscribe_audio = nullptr
      ..on_unsubscribe_audio = nullptr
      ..on_subscribe_video = nullptr
      ..on_unsubscribe_video = nullptr;
    _dispatcher.writeTo(_callbacks.ref.dispatcher);
  }

  final Pointer<Void> userData;
  final TiRtcRuntimeCallbackDispatcher _dispatcher;
  final Pointer<abi.TiRtcConnCallbacks> _callbacks;
  final NativeCallable<
      Void Function(
        Pointer<abi.TiRtcConn>,
        Uint32,
        Int32,
        Pointer<Void>,
      )> _onStateChangedCallable;
  final NativeCallable<
      Void Function(
        Pointer<abi.TiRtcConn>,
        Uint32,
        Pointer<Uint8>,
        Uint64,
        Pointer<Void>,
      )> _onCommandCallable;
  final NativeCallable<
      Void Function(
        Pointer<abi.TiRtcConn>,
        Uint8,
        Uint32,
        Pointer<Uint8>,
        Uint64,
        Pointer<Void>,
      )> _onStreamMessageCallable;

  Pointer<abi.TiRtcConnCallbacks> get callbacks => _callbacks;

  void close() {
    _onStateChangedCallable.close();
    _onCommandCallable.close();
    _onStreamMessageCallable.close();
    _dispatcher.close();
    calloc.free(_callbacks);
  }
}

final class TiRtcConnServiceCallbacks {
  TiRtcConnServiceCallbacks({
    required void Function() onStarted,
    required void Function() onStopped,
    required TiRtcConnServiceConnectedCallback onConnected,
    required TiRtcErrorCallback onError,
  })  : userData = nullptr,
        _dispatcher = TiRtcRuntimeCallbackDispatcher(),
        _callbacks = calloc<abi.TiRtcConnServiceCallbacks>(),
        _onStartedCallable = NativeCallable<
            Void Function(
              Pointer<abi.TiRtcConnService>,
              Pointer<Void>,
            )>.isolateLocal((
          Pointer<abi.TiRtcConnService> service,
          Pointer<Void> _,
        ) {
          onStarted();
        }),
        _onStoppedCallable = NativeCallable<
            Void Function(
              Pointer<abi.TiRtcConnService>,
              Pointer<Void>,
            )>.isolateLocal((
          Pointer<abi.TiRtcConnService> service,
          Pointer<Void> _,
        ) {
          onStopped();
        }),
        _onConnectedCallable = NativeCallable<
            Void Function(
              Pointer<abi.TiRtcConnService>,
              Pointer<abi.TiRtcConn>,
              Pointer<Void>,
            )>.isolateLocal((
          Pointer<abi.TiRtcConnService> service,
          Pointer<abi.TiRtcConn> connection,
          Pointer<Void> _,
        ) {
          onConnected(connection);
        }),
        _onErrorCallable = NativeCallable<
            Void Function(
              Pointer<abi.TiRtcConnService>,
              Int32,
              Pointer<Char>,
              Pointer<Void>,
            )>.isolateLocal((
          Pointer<abi.TiRtcConnService> service,
          int code,
          Pointer<Char> message,
          Pointer<Void> _,
        ) {
          onError(code, message == nullptr ? null : message.cast<Utf8>().toDartString());
        }) {
    _callbacks.ref
      ..on_started = _onStartedCallable.nativeFunction
      ..on_stopped = _onStoppedCallable.nativeFunction
      ..on_connected = _onConnectedCallable.nativeFunction
      ..on_error = _onErrorCallable.nativeFunction;
    _dispatcher.writeTo(_callbacks.ref.dispatcher);
  }

  final Pointer<Void> userData;
  final TiRtcRuntimeCallbackDispatcher _dispatcher;
  final Pointer<abi.TiRtcConnServiceCallbacks> _callbacks;
  final NativeCallable<
      Void Function(
        Pointer<abi.TiRtcConnService>,
        Pointer<Void>,
      )> _onStartedCallable;
  final NativeCallable<
      Void Function(
        Pointer<abi.TiRtcConnService>,
        Pointer<Void>,
      )> _onStoppedCallable;
  final NativeCallable<
      Void Function(
        Pointer<abi.TiRtcConnService>,
        Pointer<abi.TiRtcConn>,
        Pointer<Void>,
      )> _onConnectedCallable;
  final NativeCallable<
      Void Function(
        Pointer<abi.TiRtcConnService>,
        Int32,
        Pointer<Char>,
        Pointer<Void>,
      )> _onErrorCallable;

  Pointer<abi.TiRtcConnServiceCallbacks> get callbacks => _callbacks;

  void close() {
    _onStartedCallable.close();
    _onStoppedCallable.close();
    _onConnectedCallable.close();
    _onErrorCallable.close();
    _dispatcher.close();
    calloc.free(_callbacks);
  }
}

final class TiRtcAudioOutputCallbacks {
  TiRtcAudioOutputCallbacks({
    required int handle,
    required void Function(int state) onStateChanged,
    required TiRtcErrorCallback onError,
  })  : userData = Pointer<Void>.fromAddress(handle),
        _dispatcher = TiRtcRuntimeCallbackDispatcher(),
        _callbacks = calloc<abi.TiAudioOutputCallbacks>(),
        _onStateChangedCallable = NativeCallable<
            Void Function(
              Pointer<abi.TiAudioOutput>,
              Uint32,
              Pointer<Void>,
            )>.isolateLocal((
          Pointer<abi.TiAudioOutput> _,
          int state,
          Pointer<Void> __,
        ) {
          onStateChanged(state);
        }),
        _onErrorCallable = NativeCallable<
            Void Function(
              Pointer<abi.TiAudioOutput>,
              Int32,
              Pointer<Char>,
              Pointer<Void>,
            )>.isolateLocal((
          Pointer<abi.TiAudioOutput> _,
          int code,
          Pointer<Char> message,
          Pointer<Void> __,
        ) {
          onError(code, message == nullptr ? null : message.cast<Utf8>().toDartString());
        }) {
    _callbacks.ref
      ..on_frame = nullptr
      ..on_state_changed = _onStateChangedCallable.nativeFunction
      ..on_error = _onErrorCallable.nativeFunction;
    _dispatcher.writeTo(_callbacks.ref.dispatcher);
  }

  final Pointer<Void> userData;
  final TiRtcRuntimeCallbackDispatcher _dispatcher;
  final Pointer<abi.TiAudioOutputCallbacks> _callbacks;
  final NativeCallable<
      Void Function(
        Pointer<abi.TiAudioOutput>,
        Uint32,
        Pointer<Void>,
      )> _onStateChangedCallable;
  final NativeCallable<
      Void Function(
        Pointer<abi.TiAudioOutput>,
        Int32,
        Pointer<Char>,
        Pointer<Void>,
      )> _onErrorCallable;

  Pointer<abi.TiAudioOutputCallbacks> get callbacks => _callbacks;

  void close() {
    _onStateChangedCallable.close();
    _onErrorCallable.close();
    _dispatcher.close();
    calloc.free(_callbacks);
  }
}

final class TiRtcVideoOutputCallbacks {
  TiRtcVideoOutputCallbacks({
    required int handle,
    required void Function(int state) onStateChanged,
    required TiRtcOutputSizeChangedCallback onOutputSizeChanged,
    required TiRtcErrorCallback onError,
  })  : userData = Pointer<Void>.fromAddress(handle),
        _dispatcher = TiRtcRuntimeCallbackDispatcher(),
        _callbacks = calloc<abi.TiVideoOutputCallbacks>(),
        _onStateChangedCallable = NativeCallable<
            Void Function(
              Pointer<abi.TiVideoOutput>,
              Uint32,
              Pointer<Void>,
            )>.isolateLocal((
          Pointer<abi.TiVideoOutput> _,
          int state,
          Pointer<Void> __,
        ) {
          onStateChanged(state);
        }),
        _onOutputSizeChangedCallable = NativeCallable<
            Void Function(
              Pointer<abi.TiVideoOutput>,
              Uint32,
              Uint32,
              Pointer<Void>,
            )>.isolateLocal((
          Pointer<abi.TiVideoOutput> _,
          int width,
          int height,
          Pointer<Void> __,
        ) {
          onOutputSizeChanged(width, height);
        }),
        _onErrorCallable = NativeCallable<
            Void Function(
              Pointer<abi.TiVideoOutput>,
              Int32,
              Pointer<Char>,
              Pointer<Void>,
            )>.isolateLocal((
          Pointer<abi.TiVideoOutput> _,
          int code,
          Pointer<Char> message,
          Pointer<Void> __,
        ) {
          onError(code, message == nullptr ? null : message.cast<Utf8>().toDartString());
        }) {
    _callbacks.ref
      ..on_frame = tiRtcWindowsVideoOutputOnFrameCallback()
      ..on_state_changed = _onStateChangedCallable.nativeFunction
      ..on_output_size_changed = _onOutputSizeChangedCallable.nativeFunction
      ..on_error = _onErrorCallable.nativeFunction;
    _dispatcher.writeTo(_callbacks.ref.dispatcher);
  }

  final Pointer<Void> userData;
  final TiRtcRuntimeCallbackDispatcher _dispatcher;
  final Pointer<abi.TiVideoOutputCallbacks> _callbacks;
  final NativeCallable<
      Void Function(
        Pointer<abi.TiVideoOutput>,
        Uint32,
        Pointer<Void>,
      )> _onStateChangedCallable;
  final NativeCallable<
      Void Function(
        Pointer<abi.TiVideoOutput>,
        Uint32,
        Uint32,
        Pointer<Void>,
      )> _onOutputSizeChangedCallable;
  final NativeCallable<
      Void Function(
        Pointer<abi.TiVideoOutput>,
        Int32,
        Pointer<Char>,
        Pointer<Void>,
      )> _onErrorCallable;

  Pointer<abi.TiVideoOutputCallbacks> get callbacks => _callbacks;

  void close() {
    _onStateChangedCallable.close();
    _onOutputSizeChangedCallable.close();
    _onErrorCallable.close();
    _dispatcher.close();
    calloc.free(_callbacks);
  }
}

Uint8List _bytesFromPointer(Pointer<Void> data, int length) {
  if (data == nullptr || length <= 0) {
    return Uint8List(0);
  }
  return Uint8List.fromList(data.cast<Uint8>().asTypedList(length));
}
