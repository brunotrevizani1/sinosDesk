import 'package:flutter/material.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/desktop/widgets/sinos_cm_request_view.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/server_model.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';

const _closedSize = Size(460, 560);
const _openSize = Size(460, 740);

Client? sinosPendingRequest(List<Client> clients) {
  for (final c in clients) {
    if (!c.authorized && !c.disconnected && !c.isFileTransfer) return c;
  }
  return null;
}

class SinosCmRequest extends StatefulWidget {
  const SinosCmRequest({Key? key, required this.client}) : super(key: key);

  final Client client;

  @override
  State<SinosCmRequest> createState() => _SinosCmRequestState();
}

class _SinosCmRequestState extends State<SinosCmRequest> {
  bool _open = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      windowManager.setSizeAlignment(_closedSize, Alignment.center);
    });
  }

  @override
  void dispose() {
    windowManager.setSizeAlignment(
        kConnectionManagerWindowSizeClosedChat, Alignment.topRight);
    super.dispose();
  }

  void _toggle() {
    setState(() => _open = !_open);
    windowManager.setSizeAlignment(
        _open ? _openSize : _closedSize, Alignment.center);
  }

  void _accept() {
    Provider.of<ServerModel>(context, listen: false)
        .sendLoginResponse(widget.client, true);
    windowManager.minimize();
  }

  SinosPermission _perm(
      String label, IconData icon, String name, bool value, void Function(bool) set) {
    final canModify =
        bind.mainGetBuildinOption(key: kOptionEnablePermChangeInAcceptWindow) !=
            'N';
    return SinosPermission(label, icon, value, !canModify
        ? null
        : (v) {
            bind.cmSwitchPermission(
                connId: widget.client.id, name: name, enabled: v);
            setState(() => set(v));
          });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.client;
    return SinosCmRequestView(
      name: c.name.isEmpty ? c.peerId : c.name,
      peerId: c.peerId,
      permissionsOpen: _open,
      onTogglePermissions: _toggle,
      onAccept: _accept,
      onRefuse: () => bind.cmCloseConnection(connId: c.id),
      permissions: [
        _perm('Teclado e mouse', Icons.keyboard_rounded, 'keyboard',
            c.keyboard, (v) => c.keyboard = v),
        _perm('\u00c1rea de transfer\u00eancia', Icons.content_paste_rounded,
            'clipboard', c.clipboard, (v) => c.clipboard = v),
        _perm('\u00c1udio', Icons.volume_up_rounded, 'audio', c.audio,
            (v) => c.audio = v),
        _perm('Transfer\u00eancia de arquivos', Icons.folder_open_rounded,
            'file', c.file, (v) => c.file = v),
        _perm('Reiniciar o computador', Icons.restart_alt_rounded, 'restart',
            c.restart, (v) => c.restart = v),
        _perm('Gravar a sess\u00e3o', Icons.videocam_rounded, 'recording',
            c.recording, (v) => c.recording = v),
      ],
    );
  }
}
