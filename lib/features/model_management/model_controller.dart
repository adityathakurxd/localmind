import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/ai_config.dart';
import '../../core/errors/error_messages.dart';
import '../../services/ai/inference_service.dart';
import '../../services/storage/app_preferences.dart';

enum ModelStatus {
  checking,
  notInstalled,
  downloading,
  installed,
  loading,
  ready,
  error,
}

class ModelState {
  const ModelState({
    required this.status,
    this.isInstalled = false,
    this.downloadProgress = 0,
    this.backend,
    this.errorMessage,
  });

  final ModelStatus status;
  final bool isInstalled;
  final int downloadProgress;
  final PreferredBackend? backend;
  final String? errorMessage;

  bool get isBusy =>
      status == ModelStatus.checking ||
      status == ModelStatus.downloading ||
      status == ModelStatus.loading;
}

class ModelController extends Notifier<ModelState> {
  CancelToken? _cancelToken;

  InferenceService get _service => ref.read(inferenceServiceProvider);

  AppPreferences get _preferences => ref.read(appPreferencesProvider);

  @override
  ModelState build() {
    Future.microtask(refresh);
    return const ModelState(status: ModelStatus.checking);
  }

  /// Reconciles the saved installation status with the files on disk.
  Future<void> refresh() async {
    try {
      final installed = await _service.isModelInstalled();
      final recorded =
          _preferences.installedModel == AiConfig.chatModelFileName;
      String? message;
      if (installed && !recorded) {
        await _preferences.setInstalledModel(AiConfig.chatModelFileName);
      } else if (!installed && recorded) {
        await _preferences.clearInstalledModel();
        message = 'The model files are missing. Download the model again.';
      }
      if (!ref.mounted) return;
      state = ModelState(
        status: _service.isModelLoaded
            ? ModelStatus.ready
            : installed
            ? ModelStatus.installed
            : ModelStatus.notInstalled,
        isInstalled: installed,
        backend: _service.activeBackend,
        errorMessage: message,
      );
    } catch (error) {
      _fail(error, isInstalled: false);
    }
  }

  /// Downloads the model and loads it once the download completes.
  Future<void> install() async {
    if (state.isBusy) return;
    final cancelToken = _cancelToken = CancelToken();
    state = const ModelState(status: ModelStatus.downloading);
    try {
      await _service.installModel(
        cancelToken: cancelToken,
        onProgress: (percent) {
          if (!ref.mounted) return;
          state = ModelState(
            status: ModelStatus.downloading,
            downloadProgress: percent,
          );
        },
      );
    } catch (error) {
      if (cancelToken.isCancelled) {
        if (ref.mounted) {
          state = const ModelState(status: ModelStatus.notInstalled);
        }
        return;
      }
      _fail(error, isInstalled: false);
      return;
    } finally {
      _cancelToken = null;
    }
    await _preferences.setInstalledModel(AiConfig.chatModelFileName);
    await load();
  }

  void cancelDownload() => _cancelToken?.cancel('Cancelled by user');

  Future<void> load() async {
    if (state.status == ModelStatus.loading) return;
    state = const ModelState(status: ModelStatus.loading, isInstalled: true);
    try {
      await _service.loadModel();
      if (!ref.mounted) return;
      state = ModelState(
        status: ModelStatus.ready,
        isInstalled: true,
        backend: _service.activeBackend,
      );
    } catch (error) {
      _fail(error, isInstalled: true);
    }
  }

  Future<void> unload() async {
    await _service.unloadModel();
    if (!ref.mounted) return;
    state = const ModelState(status: ModelStatus.installed, isInstalled: true);
  }

  Future<void> uninstall() async {
    try {
      await _service.uninstallModel();
      await _preferences.clearInstalledModel();
      if (!ref.mounted) return;
      state = const ModelState(status: ModelStatus.notInstalled);
    } catch (error) {
      _fail(error, isInstalled: true);
    }
  }

  /// Retries whichever step failed last.
  Future<void> retry() => state.isInstalled ? load() : install();

  void _fail(Object error, {required bool isInstalled}) {
    if (!ref.mounted) return;
    state = ModelState(
      status: ModelStatus.error,
      isInstalled: isInstalled,
      errorMessage: describeError(error),
    );
  }
}

final modelControllerProvider = NotifierProvider<ModelController, ModelState>(
  ModelController.new,
);
