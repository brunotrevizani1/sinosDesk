import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
      (setState, close, context) {
        void update() {
          _sinosUpdateBusyUntil = DateTime.now().add(_kSinosUpdateBusyFor);
          close();
          handleUpdate(updateUrl);
        }

        // No cancel: the modal can only be closed by updating.
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.enter): update,
            const SingleActivator(LogicalKeyboardKey.numpadEnter): update,
          },
          child: Focus(
            autofocus: true,
            child: _SinosUpdateDialog(
              appName: bind.mainGetAppNameSync(),
              newVersion: newVersion,
              onUpdate: update,
            ),
          ),
        );
      },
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

class _SinosUpdateDialog extends StatelessWidget {
  const _SinosUpdateDialog(
      {required this.appName, required this.newVersion, required this.onUpdate});

  final String appName;
  final String newVersion;
  final VoidCallback onUpdate;

  static const _blue = Color(0xFF0A84FF);
  static const _blueDark = Color(0xFF0262C9);

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final surface = dark ? const Color(0xFF172131) : Colors.white;
    final text = dark ? const Color(0xFFE8EFFA) : const Color(0xFF0B1F3C);
    final muted = dark ? const Color(0xFF93A4C0) : const Color(0xFF5B6B86);
    final warnBg = dark ? const Color(0xFF3A2A10) : const Color(0xFFFFF4E5);
    final warnText = dark ? const Color(0xFFFFD9A0) : const Color(0xFF5A3500);

    // Not `Dialog`: common.dart defines its own `Dialog` class (ambiguous import).
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Material(
      color: surface,
      elevation: 24,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 470),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 40),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF0B1F3C),
                        Color(0xFF0B3A78),
                        Color(0xFF0872E8)
                      ]),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: Color(0x44000000), blurRadius: 18),
                          BoxShadow(color: Color(0x33FFFFFF), spreadRadius: 6),
                        ],
                      ),
                      child: const Icon(Icons.system_update_alt,
                          size: 40, color: _blue),
                    ),
                    const SizedBox(height: 12),
                    const Text('Atualização disponível',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0x26FFFFFF),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0x55FFFFFF)),
                      ),
                      child: Text(
                          newVersion.isEmpty ? appName : '$appName $newVersion',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -22),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: warnBg,
                          borderRadius: BorderRadius.circular(12),
                          border: const Border(
                              left: BorderSide(
                                  color: Color(0xFFFF9800), width: 5)),
                          boxShadow: const [
                            BoxShadow(
                                color: Color(0x2EFF9800),
                                blurRadius: 16,
                                offset: Offset(0, 6))
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.warning_amber_rounded,
                                size: 28, color: Color(0xFFF57C00)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      'Atenção: sem atualizar, a conexão pode falhar',
                                      style: TextStyle(
                                          color: warnText,
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 3),
                                  Text(
                                      'Se os dois computadores estiverem com versões diferentes, '
                                      'o acesso remoto fica incompatível e o atendimento não funciona.',
                                      style: TextStyle(
                                          color: warnText,
                                          fontSize: 13,
                                          height: 1.4)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text('A atualização é rápida e o programa reabre sozinho.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: muted, fontSize: 13.5)),
                      const SizedBox(height: 16),
                      InkWell(
                        borderRadius: BorderRadius.circular(11),
                        onTap: onUpdate,
                        child: Ink(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                                colors: [_blue, _blueDark]),
                            borderRadius: BorderRadius.circular(11),
                            boxShadow: const [
                              BoxShadow(
                                  color: Color(0x590A84FF),
                                  blurRadius: 16,
                                  offset: Offset(0, 6))
                            ],
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.download_rounded,
                                  color: Colors.white, size: 20),
                              SizedBox(width: 9),
                              Text('Atualizar agora',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
        ),
      ),
    );
  }
}
