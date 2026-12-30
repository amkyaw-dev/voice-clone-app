/// Minimal ONNX Runtime C-API binding (dart:ffi) used to run the Nara Mini v1
/// speech graphs on Android (libonnxruntime.so shipped in jniLibs) and on the
/// desktop for verification. The OrtApi struct is a table of function
/// pointers; fields are addressed by their ABI-stable ordinal in the 1.32
/// header (onnxruntime_c_api.h).
library;

import 'dart:ffi';
import 'dart:io' show Directory, File, Platform;
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

const int _apiVersion = 32;
const int kOrtFloat = 1;
const int kOrtInt64 = 7;
const int _logWarning = 2;
const int _deviceAllocator = 0;
const int _memDefault = 0;

const int _oGetErrorMessage = 2;
const int _oCreateEnv = 3;
const int _oCreateSession = 7;
const int _oRun = 9;
const int _oCreateSessionOptions = 10;
const int _oSetIntraOpNumThreads = 24;
const int _oCreateTensorWithDataAsOrtValue = 49;
const int _oGetTensorMutableData = 51;
const int _oGetTensorElementType = 60;
const int _oGetDimensionsCount = 61;
const int _oGetDimensions = 62;
const int _oGetTensorTypeAndShape = 65;
const int _oCreateCpuMemoryInfo = 69;

const int _oReleaseStatus = 93;

const int _oReleaseSession = 95;
const int _oReleaseValue = 96;
const int _oReleaseTensorTypeAndShapeInfo = 99;
const int _oReleaseSessionOptions = 100;

// Native signatures for NativeFunction<...>.
typedef _ApiBaseN = Pointer<Void> Function(Uint32);
typedef _CreateEnvN = Pointer<Void> Function(
    Int32, Pointer<Utf8>, Pointer<Pointer<Void>>);
typedef _CreateSessionN = Pointer<Void> Function(
    Pointer<Void>, Pointer<Utf8>, Pointer<Void>, Pointer<Pointer<Void>>);
typedef _RunN = Pointer<Void> Function(
    Pointer<Void>,
    Pointer<Void>,
    Pointer<Pointer<Utf8>>,
    Pointer<Pointer<Void>>,
    IntPtr,
    Pointer<Pointer<Utf8>>,
    IntPtr,
    Pointer<Pointer<Void>>);
typedef _CreateSessionOptionsN = Pointer<Void> Function(
    Pointer<Pointer<Void>>);
typedef _SetIntraThreadsN = Pointer<Void> Function(Pointer<Void>, Int32);
typedef _CreateTensorN = Pointer<Void> Function(
    Pointer<Void>, Pointer<Void>, IntPtr, Pointer<Int64>, IntPtr, Int32,
    Pointer<Pointer<Void>>);
typedef _GetTensorTypeAndShapeN = Pointer<Void> Function(
    Pointer<Void>, Pointer<Pointer<Void>>);
typedef _GetElementTypeN = Pointer<Void> Function(
    Pointer<Void>, Pointer<Int32>);
typedef _GetDimsCountN = Pointer<Void> Function(
    Pointer<Void>, Pointer<IntPtr>);
typedef _GetDimsN = Pointer<Void> Function(
    Pointer<Void>, Pointer<Int64>, IntPtr);
typedef _GetMutableDataN = Pointer<Void> Function(
    Pointer<Void>, Pointer<Pointer<Void>>);
typedef _CreateMemInfoN = Pointer<Void> Function(
    Int32, Int32, Pointer<Pointer<Void>>);
typedef _GetErrorMsgN = Pointer<Utf8> Function(Pointer<Void>);
typedef _ReleaseN = Void Function(Pointer<Void>);

// Dart-side signatures for asFunction<...>: native scalars become int,
// native Void becomes void.
typedef _ApiBaseD = Pointer<Void> Function(int);
typedef _CreateEnvD = Pointer<Void> Function(
    int, Pointer<Utf8>, Pointer<Pointer<Void>>);
typedef _CreateSessionD = Pointer<Void> Function(
    Pointer<Void>, Pointer<Utf8>, Pointer<Void>, Pointer<Pointer<Void>>);
typedef _RunD = Pointer<Void> Function(
    Pointer<Void>,
    Pointer<Void>,
    Pointer<Pointer<Utf8>>,
    Pointer<Pointer<Void>>,
    int,
    Pointer<Pointer<Utf8>>,
    int,
    Pointer<Pointer<Void>>);
typedef _CreateSessionOptionsD = Pointer<Void> Function(
    Pointer<Pointer<Void>>);
typedef _SetIntraThreadsD = Pointer<Void> Function(Pointer<Void>, int);
typedef _CreateTensorD = Pointer<Void> Function(
    Pointer<Void>, Pointer<Void>, int, Pointer<Int64>, int, int,
    Pointer<Pointer<Void>>);
typedef _GetTensorTypeAndShapeD = Pointer<Void> Function(
    Pointer<Void>, Pointer<Pointer<Void>>);
typedef _GetElementTypeD = Pointer<Void> Function(
    Pointer<Void>, Pointer<Int32>);
typedef _GetDimsCountD = Pointer<Void> Function(
    Pointer<Void>, Pointer<IntPtr>);
typedef _GetDimsD = Pointer<Void> Function(
    Pointer<Void>, Pointer<Int64>, int);
typedef _GetMutableDataD = Pointer<Void> Function(
    Pointer<Void>, Pointer<Pointer<Void>>);
typedef _CreateMemInfoD = Pointer<Void> Function(
    int, int, Pointer<Pointer<Void>>);
typedef _GetErrorMsgD = Pointer<Utf8> Function(Pointer<Void>);
typedef _ReleaseD = void Function(Pointer<Void>);

/// One loaded libonnxruntime instance (env + CPU memory info kept alive).
final class OnnxRuntime {
  OnnxRuntime._(this._api, this._env, this._memInfo);

  final Pointer<Void> _api;
  final Pointer<Void> _env;
  final Pointer<Void> _memInfo;

  static OnnxRuntime? _instance;

  static OnnxRuntime load() {
    final OnnxRuntime? cached = _instance;
    if (cached != null) return cached;
    final DynamicLibrary lib = _openLibrary();
    final Pointer<Void> Function() getApiBase = lib
        .lookupFunction<Pointer<Void> Function(), Pointer<Void> Function()>(
            'OrtGetApiBase');
    final Pointer<Pointer<Void>> base = getApiBase().cast<Pointer<Void>>();
    final Pointer<Void> getApiFnPtr = base.value;
    final Pointer<Void> Function(int) getApi =
        getApiFnPtr.cast<NativeFunction<_ApiBaseN>>().asFunction<_ApiBaseD>();
    final Pointer<Void> api = getApi(_apiVersion);
    final OnnxRuntime rt =
        OnnxRuntime._(api, _createEnv(api), _createMemInfo(api));
    _instance = rt;
    return rt;
  }

  static DynamicLibrary _openLibrary() {
    final String? path = Platform.environment['ORT_LIBRARY_PATH'];
    if (path != null && File(path).existsSync()) {
      return DynamicLibrary.open(path);
    }
    final List<String> candidates = <String>[
      if (Platform.isAndroid) 'libonnxruntime.so',
      if (Platform.isIOS) 'libonnxruntime.dylib',
      if (Platform.isMacOS) 'libonnxruntime.dylib',
      if (Platform.isLinux) 'libonnxruntime.so',
      if (Platform.isWindows) 'onnxruntime.dll',
    ];
    for (final String name in candidates) {
      try {
        return DynamicLibrary.open(name);
      } catch (_) {}
    }
    final File local = File('${Directory.current.path}/libonnxruntime.so');
    if (local.existsSync()) return DynamicLibrary.open(local.path);
    throw StateError('libonnxruntime was not found on this device.');
  }

  Pointer<Void> _fn(int ordinal) =>
      (_api.cast<Pointer<Void>>() + ordinal).value;

  _CreateSessionD get _createSessionFn =>
      _fn(_oCreateSession).cast<NativeFunction<_CreateSessionN>>().asFunction();
  _RunD get _runFn => _fn(_oRun).cast<NativeFunction<_RunN>>().asFunction();
  _CreateSessionOptionsD get _createOptsFn => _fn(_oCreateSessionOptions)
      .cast<NativeFunction<_CreateSessionOptionsN>>()
      .asFunction();
  _SetIntraThreadsD get _setThreadsFn =>
      _fn(_oSetIntraOpNumThreads)
          .cast<NativeFunction<_SetIntraThreadsN>>()
          .asFunction();
  _CreateTensorD get _tensorFn => _fn(_oCreateTensorWithDataAsOrtValue)
      .cast<NativeFunction<_CreateTensorN>>()
      .asFunction();
  _GetTensorTypeAndShapeD get _typeShapeFn => _fn(_oGetTensorTypeAndShape)
      .cast<NativeFunction<_GetTensorTypeAndShapeN>>()
      .asFunction();
  _GetElementTypeD get _elementTypeFn => _fn(_oGetTensorElementType)
      .cast<NativeFunction<_GetElementTypeN>>()
      .asFunction();
  _GetDimsCountD get _dimsCountFn => _fn(_oGetDimensionsCount)
      .cast<NativeFunction<_GetDimsCountN>>()
      .asFunction();
  _GetDimsD get _dimsFn =>
      _fn(_oGetDimensions).cast<NativeFunction<_GetDimsN>>().asFunction();
  _GetMutableDataD get _mutableDataFn => _fn(_oGetTensorMutableData)
      .cast<NativeFunction<_GetMutableDataN>>()
      .asFunction();

  static String? _err(Pointer<Void> api, Pointer<Void> status) {
    if (status == nullptr) return null;
    final _GetErrorMsgD getMsg = (api.cast<Pointer<Void>>() + _oGetErrorMessage)
        .value
        .cast<NativeFunction<_GetErrorMsgN>>()
        .asFunction();
    String msg;
    try {
      msg = getMsg(status).toDartString();
    } catch (_) {
      msg = 'ONNX Runtime error';
    }
    final _ReleaseD release = (api.cast<Pointer<Void>>() + _oReleaseStatus)
        .value
        .cast<NativeFunction<_ReleaseN>>()
        .asFunction();
    release(status);
    return msg;
  }

  void _check(Pointer<Void> status) {
    final String? err = _err(_api, status);
    if (err != null) throw StateError('ONNX Runtime call failed: $err');
  }

  void _release(int ordinal, Pointer<Void> ptr) {
    if (ptr != nullptr) {
      _fn(ordinal).cast<NativeFunction<_ReleaseN>>().asFunction<_ReleaseD>()(ptr);
    }
  }

  static Pointer<Void> _createEnv(Pointer<Void> api) {
    final _CreateEnvD createEnv = (api.cast<Pointer<Void>>() + _oCreateEnv)
        .value
        .cast<NativeFunction<_CreateEnvN>>()
        .asFunction();
    final Pointer<Pointer<Void>> out = calloc<Pointer<Void>>();
    final Pointer<Void> status =
        createEnv(_logWarning, 'nara_tts'.toNativeUtf8(), out);
    final String? err = _err(api, status);
    if (err != null) throw StateError('ONNX CreateEnv failed: $err');
    return out.value;
  }

  static Pointer<Void> _createMemInfo(Pointer<Void> api) {
    final _CreateMemInfoD info =
        (api.cast<Pointer<Void>>() + _oCreateCpuMemoryInfo)
            .value
            .cast<NativeFunction<_CreateMemInfoN>>()
            .asFunction();
    final Pointer<Pointer<Void>> out = calloc<Pointer<Void>>();
    final Pointer<Void> status = info(_deviceAllocator, _memDefault, out);
    final String? err = _err(api, status);
    if (err != null) throw StateError('ONNX CreateCpuMemoryInfo failed: $err');
    return out.value;
  }

  /// Wraps [bytes] of already-filled data as an OrtValue tensor.
  Pointer<Void> _tensor(
    Pointer<Uint8> data,
    int bytes,
    List<int> shape,
    int elementType,
  ) {
    final Pointer<Int64> shapePtr = malloc<Int64>(shape.length);
    for (int i = 0; i < shape.length; i++) {
      shapePtr[i] = shape[i];
    }
    final Pointer<Pointer<Void>> out = calloc<Pointer<Void>>();
    final Pointer<Void> status = _tensorFn(
      _memInfo,
      data.cast(),
      bytes,
      shapePtr,
      shape.length,
      elementType,
      out,
    );
    malloc.free(shapePtr);
    _check(status);
    return out.value;
  }
}

final class OrtSession {
  OrtSession._(this._rt, this._session, this._options);

  final OnnxRuntime _rt;
  final Pointer<Void> _session;
  final Pointer<Void> _options;
  bool _closed = false;

  factory OrtSession.open(
    String modelPath, {
    int threads = 1,
  }) {
    final OnnxRuntime rt = OnnxRuntime.load();
    final Pointer<Pointer<Void>> out = calloc<Pointer<Void>>();
    final Pointer<Utf8> name = modelPath.toNativeUtf8();
    final Pointer<Void> options = _optionsFor(rt, threads);
    final Pointer<Void> status =
        rt._createSessionFn(rt._env, name, options, out);
    malloc.free(name);
    final String? err = OnnxRuntime._err(rt._api, status);
    if (err != null) throw StateError('ONNX CreateSession failed: $err');
    return OrtSession._(rt, out.value, options);
  }

  static Pointer<Void> _optionsFor(OnnxRuntime rt, int threads) {
    final Pointer<Pointer<Void>> out = calloc<Pointer<Void>>();
    rt._check(rt._createOptsFn(out));
    final Pointer<Void> options = out.value;
    if (threads >= 1) {
      rt._check(rt._setThreadsFn(options, threads));
    }
    return options;
  }

  /// Runs the graph; the input tensors are consumed (freed) by this call.
  Map<String, OrtOutput> run(
    Map<String, OrtInput> inputs,
    List<String> outputNames,
  ) {
    final Pointer<Pointer<Utf8>> inNames = calloc<Pointer<Utf8>>(inputs.length);
    final Pointer<Pointer<Void>> inValues =
        calloc<Pointer<Void>>(inputs.length);
    final List<OrtInput> owned = <OrtInput>[];
    try {
      int i = 0;
      inputs.forEach((String name, OrtInput tensor) {
        inNames[i] = name.toNativeUtf8();
        inValues[i] = tensor._value;
        owned.add(tensor);
        i++;
      });
      final Pointer<Pointer<Utf8>> outNames =
          calloc<Pointer<Utf8>>(outputNames.length);
      final Pointer<Pointer<Void>> outValues =
          calloc<Pointer<Void>>(outputNames.length);
      for (int j = 0; j < outputNames.length; j++) {
        outNames[j] = outputNames[j].toNativeUtf8();
      }
      final Pointer<Void> status = _rt._runFn(
        _session,
        nullptr,
        inNames,
        inValues,
        inputs.length,
        outNames,
        outputNames.length,
        outValues,
      );
      final String? err = OnnxRuntime._err(_rt._api, status);
      if (err != null) throw StateError('ONNX Run failed: $err');
      try {
        final Map<String, OrtOutput> result = <String, OrtOutput>{};
        for (int j = 0; j < outputNames.length; j++) {
          result[outputNames[j]] = _readOutput(outValues[j]);
        }
        return result;
      } finally {
        for (int j = 0; j < outputNames.length; j++) {
          _rt._release(_oReleaseValue, outValues[j]);
          if (outNames[j] != nullptr) malloc.free(outNames[j]);
        }
        calloc.free(outNames);
        calloc.free(outValues);
      }
    } finally {
      for (final OrtInput t in owned) {
        t._release();
      }
      for (int j = 0; j < inputs.length; j++) {
        if (inNames[j] != nullptr) malloc.free(inNames[j]);
      }
      calloc.free(inNames);
      calloc.free(inValues);
    }
  }

  OrtOutput _readOutput(Pointer<Void> value) {
    final Pointer<Pointer<Void>> infoOut = calloc<Pointer<Void>>();
    _rt._check(_rt._typeShapeFn(value, infoOut));
    final Pointer<Void> info = infoOut.value;
    try {
      final Pointer<Int32> typeOut = calloc<Int32>();
      _rt._check(_rt._elementTypeFn(info, typeOut));
      final int elementType = typeOut.value;

      final Pointer<IntPtr> countOut = calloc<IntPtr>();
      _rt._check(_rt._dimsCountFn(info, countOut));
      final int dimCount = countOut.value;
      calloc.free(typeOut);
      calloc.free(countOut);

      final Pointer<Int64> dims = calloc<Int64>(dimCount);
      _rt._check(_rt._dimsFn(info, dims, dimCount));
      final List<int> shape = <int>[for (int d = 0; d < dimCount; d++) dims[d]];
      calloc.free(dims);

      final Pointer<Pointer<Void>> dataOut = calloc<Pointer<Void>>();
      _rt._check(_rt._mutableDataFn(value, dataOut));
      final Pointer<Void> data = dataOut.value;
      calloc.free(dataOut);

      int count = 1;
      for (final int d in shape) {
        count *= d;
      }
      if (elementType == kOrtFloat) {
        return OrtOutput(
          shape,
          null,
          Float32List.fromList(data.cast<Float>().asTypedList(count)),
        );
      }
      if (elementType == kOrtInt64) {
        return OrtOutput(
          shape,
          Int64List.fromList(data.cast<Int64>().asTypedList(count)),
          null,
        );
      }
      throw StateError('Unsupported ONNX output type $elementType');
    } finally {
      _rt._release(_oReleaseTensorTypeAndShapeInfo, info);
    }
  }

  void dispose() {
    if (_closed) return;
    _closed = true;
    _rt._release(_oReleaseSession, _session);
    _rt._release(_oReleaseSessionOptions, _options);
  }
}

/// A graph input tensor backed by native memory.
final class OrtInput {
  OrtInput._(this._value, this._data);

  final Pointer<Void> _value;
  final Pointer<Uint8> _data;

  factory OrtInput.float32(Float32List values, List<int> shape) {
    final Pointer<Float> data = calloc<Float>(values.length);
    data.asTypedList(values.length).setAll(0, values);
    return OrtInput._(
      OnnxRuntime.load()._tensor(
          data.cast(), values.length * 4, shape, kOrtFloat),
      data.cast(),
    );
  }

  factory OrtInput.int64(Int64List values, List<int> shape) {
    final Pointer<Int64> data = calloc<Int64>(values.length);
    data.asTypedList(values.length).setAll(0, values);
    return OrtInput._(
      OnnxRuntime.load()._tensor(
          data.cast(), values.length * 8, shape, kOrtInt64),
      data.cast(),
    );
  }

  void _release() {
    calloc.free(_data);
  }
}

/// A graph output copied into Dart-side lists before the native value is freed.
final class OrtOutput {
  OrtOutput(this.shape, this.int64s, this.floats);

  final List<int> shape;
  final Int64List? int64s;
  final Float32List? floats;

  int get elementCount {
    int count = 1;
    for (final int d in shape) {
      count *= d;
    }
    return count;
  }
}