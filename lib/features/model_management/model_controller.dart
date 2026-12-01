import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/ai_config.dart';
import '../../core/errors/error_messages.dart';
import '../../services/ai/inference_service.dart';
import '../../services/ai/local_model_service.dart';
import '../../services/embeddings/embedding_service.dart';
import '../../services/storage/app_preferences.dart';

export '../../services/ai/local_model_service.dart' show ModelKind;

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

/// The service behind each [ModelKind].
final localModelServiceProvider = Provider.family<LocalModelService, ModelKind>(
  (ref, kind) => switch (kind) {
    ModelKind.chat => ref.watch(inferenceServiceProvider),
    ModelKind.embedding => ref.watch(embeddingServiceProvider),
  },
);

/// Install, load, unload and remove lifecycle of one on-device model.
class ModelController extends Notifier<ModelState> {
  ModelController(this.kind);

  final ModelKind kind;
  CancelToken? _cancelToken;

  LocalModelService get _service => ref.read(localModelServiceProvider(kind));

  AppPreferences get _preferences => ref.read(appPreferencesProvider);

  @override
  ModelState build() {
    Future.microtask(_startUp);
    return const ModelState(status: ModelStatus.checking);
  }

  Future<void> _startUp() async {
    await refresh();
    final loadNow = kind == ModelKind.chat && AiConfig.loadChatModelOnStartup;
    if (loadNow && ref.mounted && state.status == ModelStatus.installed) {
      await load();
    }
  }

  /// Reconciles the saved installation status with the files on disk.
  Future<void> refresh() async {
    try {
      final installed = await _service.isInstalled();
      final recorded = _preferences.installedModel(kind) == _service.fileName;
      String? message;
      if (installed && !recorded) {
        await _preferences.setInstalledModel(kind, _service.fileName);
      } else if (!installed && recorded) {
        await _preferences.clearInstalledModel(kind);
        message = 'The model files are missing. Download the model again.';
      }
      if (!ref.mounted) return;
      state = ModelState(
        status: _service.isLoaded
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
    if (state.status == ModelStatus.downloading) return;
    final cancelToken = _cancelToken = CancelToken();
    state = const ModelState(status: ModelStatus.downloading);
    try {
      await _service.install(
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
    await _preferences.setInstalledModel(kind, _service.fileName);
    await load();
  }

  void cancelDownload() => _cancelToken?.cancel('Cancelled by user');

  Future<void> load() async {
    if (state.status == ModelStatus.loading) return;
    state = const ModelState(status: ModelStatus.loading, isInstalled: true);
    try {
      await _service.load();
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
    await _service.unload();
    if (!ref.mounted) return;
    state = const ModelState(status: ModelStatus.installed, isInstalled: true);
  }

  Future<void> uninstall() async {
    try {
      await _service.uninstall();
      await _preferences.clearInstalledModel(kind);
      if (!ref.mounted) return;
      state = const ModelState(status: ModelStatus.notInstalled);
    } catch (error) {
      _fail(error, isInstalled: true);
    }
  }

  /// Installs the model if needed, otherwise loads it. Returns whether the
  /// model ended up ready.
  Future<bool> ensureReady() async {
    if (state.status == ModelStatus.checking) await refresh();
    if (state.status != ModelStatus.ready) {
      await (state.isInstalled ? load() : install());
    }
    return ref.mounted && state.status == ModelStatus.ready;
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

final modelControllerProvider =
    NotifierProvider.family<ModelController, ModelState, ModelKind>(
      ModelController.new,
    );
