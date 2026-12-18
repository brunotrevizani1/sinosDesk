// Histórico de atendimentos do sinosDesk: guarda os últimos computadores acessados
// neste PC e mostra a lista num modal centralizado.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart' hide Dialog;
import 'package:flutter_hbb/common/formatter/id_formatter.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/models/peer_model.dart';
import 'package:flutter_hbb/models/platform_model.dart';

const _historyKey = 'sinos-history';
const _historyMax = 200;
const _collapsedCount = 5;

const _blue = Color(0xFF0A84FF);
const _blueDark = Color(0xFF0262C9);
const _blueGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_blue, _blueDark]);

class SinosHistoryEntry {
  SinosHistoryEntry(this.id, this.time);

  final String id;
  final DateTime time;
}

/// Lista guardada só neste computador (opção local do app), do mais recente ao mais antigo.
/// Cada computador aparece uma vez, com o horário do último acesso.
class SinosHistory {
  static List<SinosHistoryEntry> load() {
    try {
      final raw = bind.mainGetLocalOption(key: _historyKey);
      if (raw.isEmpty) return [];
      final list = json.decode(raw) as List<dynamic>;
      return list
          .map((e) => SinosHistoryEntry(e['id'] as String,
              DateTime.fromMillisecondsSinceEpoch(e['t'] as int)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static void record(String id) {
    final clean = id.replaceAll(' ', '');
    if (clean.isEmpty) return;
    final list = load()..removeWhere((e) => e.id == clean);
    list.insert(0, SinosHistoryEntry(clean, DateTime.now()));
    if (list.length > _historyMax) {
      list.removeRange(_historyMax, list.length);
    }
    bind.mainSetLocalOption(
        key: _historyKey,
        value: json.encode(list
            .map((e) => {'id': e.id, 't': e.time.millisecondsSinceEpoch})
            .toList()));
  }

  static void clear() => bind.mainSetLocalOption(key: _historyKey, value: '');
}

/// Abre o modal. O fundo escurecido bloqueia cliques e rolagem da tela de trás;
/// fecha com o X, clicando fora ou com Esc.
Future<void> showSinosHistory(
  BuildContext context, {
  required bool dark,
  required void Function(String id) onConnect,
}) {
  bind.mainLoadRecentPeers();
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0xC7030814),
    builder: (dialogContext) => _HistoryDialog(
      dark: dark,
      onConnect: (id) {
        Navigator.of(dialogContext).pop();
        onConnect(id);
      },
    ),
  );
}

String _two(int n) => n < 10 ? '0$n' : '$n';

int _daysAgo(DateTime t) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day)
      .difference(DateTime(t.year, t.month, t.day))
      .inDays;
}

String _whenLabel(DateTime t) {
  final hm = '${_two(t.hour)}:${_two(t.minute)}';
  final days = _daysAgo(t);
  if (days <= 0) return 'Hoje, $hm';
  if (days == 1) return 'Ontem, $hm';
  return '${_two(t.day)}/${_two(t.month)}, $hm';
}

String _groupLabel(DateTime t) {
  final days = _daysAgo(t);
  if (days <= 0) return 'Hoje';
  if (days == 1) return 'Ontem';
  if (days < 7) return 'Esta semana';
  return 'Mais antigos';
}

const _accentFrom = 'áàâãäéèêëíìîïóòôõöúùûüç';
const _accentTo = 'aaaaaeeeeiiiiooooouuuuc';

String _norm(String s) {
  final lower = s.toLowerCase();
  final out = StringBuffer();
  for (final rune in lower.runes) {
    final ch = String.fromCharCode(rune);
    final i = _accentFrom.indexOf(ch);
    out.write(i >= 0 ? _accentTo[i] : ch);
  }
  return out.toString();
}

class _HistoryDialog extends StatefulWidget {
  const _HistoryDialog({required this.dark, required this.onConnect});

  final bool dark;
  final void Function(String id) onConnect;

  @override
  State<_HistoryDialog> createState() => _HistoryDialogState();
}

class _HistoryDialogState extends State<_HistoryDialog> {
  late List<SinosHistoryEntry> _entries;
  final _search = TextEditingController();
  bool _expanded = false;

  bool get _dark => widget.dark;
  Color get _surface => _dark ? const Color(0xFF172131) : Colors.white;
  Color get _tint => _dark ? const Color(0xFF1D3050) : const Color(0xFFE6F1FF);
  Color get _field => _dark ? const Color(0xFF0F1826) : const Color(0xFFF8FAFD);
  Color get _line => _dark ? const Color(0xFF2C3A52) : const Color(0xFFCDD8E8);
  Color get _text => _dark ? const Color(0xFFE8EFFA) : const Color(0xFF0B1F3C);
  Color get _muted => _dark ? const Color(0xFF93A4C0) : const Color(0xFF5B6B86);

  @override
  void initState() {
    super.initState();
    _entries = SinosHistory.load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Peer? _peerOf(String id) {
    for (final p in gFFI.recentPeersModel.peers) {
      if (p.id == id) return p;
    }
    return null;
  }

  String _nameOf(Peer? p) {
    if (p == null) return '';
    if (p.alias.isNotEmpty) return p.alias;
    return p.hostname;
  }

  List<SinosHistoryEntry> get _visible {
    if (!_expanded) return _entries.take(_collapsedCount).toList();
    final term = _norm(_search.text.trim());
    if (term.isEmpty) return _entries;
    final digits = term.replaceAll(RegExp(r'\D'), '');
    return _entries.where((e) {
      if (_norm(_nameOf(_peerOf(e.id))).contains(term)) return true;
      return digits.isNotEmpty && e.id.contains(digits);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: _surface,
      insetPadding: const EdgeInsets.all(24),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 660),
        child: AnimatedBuilder(
          animation: gFFI.recentPeersModel,
          builder: (context, _) => _content(),
        ),
      ),
    );
  }

  Widget _content() {
    final items = _visible;
    final rows = <Widget>[];
    var lastGroup = '';
    for (final e in items) {
      if (_expanded) {
        final g = _groupLabel(e.time);
        if (g != lastGroup) {
          rows.add(_groupHeader(g));
          lastGroup = g;
        }
      }
      rows.add(_row(e));
    }
    final searching = _expanded && _search.text.trim().isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(),
        if (_expanded) _searchField(),
        if (_entries.isEmpty)
          _message('Nenhum atendimento ainda. Quando você acessar um computador, ele aparece aqui.')
        else if (items.isEmpty)
          _message('Nenhum atendimento encontrado para essa busca.')
        else
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: rows,
            ),
          ),
        _footer(searching, items.length),
      ],
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [_tint, _surface]),
        border: const Border(left: BorderSide(color: _blue, width: 4)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
                gradient: _blueGradient, shape: BoxShape.circle),
            child: const Icon(Icons.history, size: 19, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text('Últimos atendimentos',
                style: TextStyle(
                    color: _text, fontSize: 16, fontWeight: FontWeight.w700)),
          ),
          if (_entries.length > _collapsedCount)
            TextButton(
              onPressed: () => setState(() {
                _expanded = !_expanded;
                _search.clear();
              }),
              child: Text(_expanded ? 'Mostrar menos ↑' : 'Ver todos →',
                  style: const TextStyle(
                      color: _blue, fontWeight: FontWeight.w700)),
            ),
          IconButton(
            tooltip: 'Fechar',
            icon: Icon(Icons.close, size: 20, color: _muted),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _searchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: TextField(
        controller: _search,
        autofocus: true,
        autocorrect: false,
        enableSuggestions: false,
        style: TextStyle(fontSize: 14, color: _text),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'Buscar por nome ou ID',
          hintStyle: TextStyle(color: _muted),
          prefixIcon: Icon(Icons.search, size: 18, color: _muted),
          filled: true,
          fillColor: _field,
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: BorderSide(color: _line)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: const BorderSide(color: _blue, width: 2)),
        ),
      ),
    );
  }

  Widget _groupHeader(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
          color: _tint, border: Border(top: BorderSide(color: _line))),
      child: Text(text.toUpperCase(),
          style: TextStyle(
              color: _muted,
              fontSize: 11.5,
              letterSpacing: 1,
              fontWeight: FontWeight.w800)),
    );
  }

  Widget _row(SinosHistoryEntry e) {
    final peer = _peerOf(e.id);
    final name = _nameOf(peer);
    final isMac = peer?.platform == kPeerPlatformMacOS;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: _line))),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: isMac
                  ? const LinearGradient(
                      colors: [Color(0xFF6B7A92), Color(0xFFA3B0C6)])
                  : _blueGradient,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(isMac ? Icons.laptop_mac : Icons.desktop_windows_outlined,
                size: 21, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name.isNotEmpty ? name : formatID(e.id),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: _text, fontSize: 14.5, fontWeight: FontWeight.w700)),
                if (name.isNotEmpty)
                  Text(formatID(e.id),
                      style: TextStyle(
                          color: _muted, fontSize: 12.5, letterSpacing: 0.5)),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(_whenLabel(e.time),
                style: TextStyle(
                    color: _text, fontSize: 13.5, fontWeight: FontWeight.w600)),
          ),
          OutlinedButton.icon(
            onPressed: () => widget.onConnect(e.id),
            icon: const Icon(Icons.replay, size: 15),
            label: const Text('Conectar de novo',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            style: OutlinedButton.styleFrom(
              foregroundColor: _blue,
              side: const BorderSide(color: _blue, width: 1.5),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _message(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: _line))),
      child: Text(text,
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 14)),
    );
  }

  Widget _footer(bool searching, int shown) {
    final String label;
    if (!_expanded) {
      label = _entries.length > _collapsedCount
          ? 'Mostrando os $_collapsedCount mais recentes'
          : '${_entries.length} atendimento(s)';
    } else if (searching) {
      label = '$shown de ${_entries.length} atendimentos';
    } else {
      label = '${_entries.length} atendimentos · guardamos os últimos $_historyMax';
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: _line))),
      child: Row(
        children: [
          Expanded(
            child:
                Text(label, style: TextStyle(color: _muted, fontSize: 12.5)),
          ),
          if (_entries.isNotEmpty)
            TextButton(
              onPressed: _confirmClear,
              child: const Text('Limpar histórico',
                  style: TextStyle(
                      color: Color(0xFFE5484D),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmClear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Limpar histórico?'),
        content: const Text(
            'A lista de últimos atendimentos deste computador será apagada.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar')),
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Limpar')),
        ],
      ),
    );
    if (ok == true && mounted) {
      SinosHistory.clear();
      setState(() {
        _entries = [];
        _expanded = false;
        _search.clear();
      });
    }
  }
}
