import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/desktop/widgets/update_progress.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/state_model.dart';
import 'package:get/get.dart';
import 'package:window_manager/window_manager.dart';

// sinosDesk: mandatory "new version" modal.
//
// The app asks the server for the latest version every
// [kSinosUpdatePollInterval] while it is open (also when it is hidden in the
// tray), so a client that leaves sinosDesk running still gets the warning and
// does not end up connecting with a different version.

const _kSinosUpdateTag = 'sinos-update-required';
const kSinosUpdatePollInterval = Duration(minutes: 10);
// After the user presses "Atualizar agora" do not show the modal again for
// this long, so a running download is not interrupted.
const _kSinosUpdateBusyFor = Duration(minutes: 5);

Timer? _sinosUpdatePollTimer;
bool _sinosUpdateModalVisible = false;
DateTime? _sinosUpdateBusyUntil;

/// Starts the periodic check and shows the modal when a new version exists.
void sinosStartUpdateWatcher() {
  if (!isDesktop) return;
  ever(stateGlobal.updateUrl, (String url) {
    if (url.isNotEmpty) sinosShowUpdateModal(url);
  });
  _sinosUpdatePollTimer?.cancel();
  _sinosUpdatePollTimer = Timer.periodic(kSinosUpdatePollInterval, (_) {
    // Re-asks the server; the result arrives through the
    // `check_software_update_finish` event (see checkUpdate in common.dart).
    bind.mainGetSoftwareUpdateUrl();
    final url = stateGlobal.updateUrl.value;
    if (url.isNotEmpty) sinosShowUpdateModal(url);
  });
}

Future<void> sinosShowUpdateModal(String updateUrl) async {
  // Portable (not installed) copies cannot self-update.
  if (!bind.mainIsInstalled()) return;
  if (_sinosUpdateModalVisible) return;
  final busyUntil = _sinosUpdateBusyUntil;
  if (busyUntil != null && DateTime.now().isBefore(busyUntil)) return;
  _sinosUpdateModalVisible = true;

  // Bring the window up even if it is minimized or hidden in the tray.
  try {
    await windowManager.show();
    await windowManager.restore();
    await windowManager.focus();
  } catch (_) {}

  final newVersion = bind.mainGetNewVersion();
  try {
    await gFFI.dialogManager.show<void>(
      (setState, close, context) => CustomAlertDialog(
        title: Row(children: [
          const Icon(Icons.system_update_alt, color: Colors.orange),
          const SizedBox(width: 10),
          const Text('Atualização disponível'),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              newVersion.isEmpty
                  ? 'Há uma nova versão do ${bind.mainGetAppNameSync()}.'
                  : 'Há uma nova versão do ${bind.mainGetAppNameSync()} ($newVersion).',
            ),
            const SizedBox(height: 10),
            const Text(
              'Atualize agora para continuar conectando normalmente. '
              'Versões diferentes entre os dois computadores podem causar erro na conexão.',
            ),
          ],
        ).paddingOnly(top: 8),
        actions: [
          dialogButton('Atualizar agora', onPressed: () {
            _sinosUpdateBusyUntil = DateTime.now().add(_kSinosUpdateBusyFor);
            close();
            handleUpdate(updateUrl);
          }),
        ],
        // No cancel: the modal can only be closed by updating.
        onSubmit: () {
          _sinosUpdateBusyUntil = DateTime.now().add(_kSinosUpdateBusyFor);
          close();
          handleUpdate(updateUrl);
        },
      ),
      tag: _kSinosUpdateTag,
      clickMaskDismiss: false,
      backDismiss: false,
      forceGlobal: true,
    );
  } catch (e) {
    debugPrint('sinosShowUpdateModal failed: $e');
  } finally {
    _sinosUpdateModalVisible = false;
  }
}
