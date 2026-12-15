import 'package:flutter/material.dart';

class SinosPermission {
  const SinosPermission(this.label, this.icon, this.value, this.onChanged);

  final String label;
  final IconData icon;
  final bool value;
  final ValueChanged<bool>? onChanged;
}

class SinosCmRequestView extends StatelessWidget {
  const SinosCmRequestView({
    Key? key,
    required this.name,
    required this.peerId,
    required this.permissions,
    required this.permissionsOpen,
    required this.onTogglePermissions,
    required this.onAccept,
    required this.onRefuse,
  }) : super(key: key);

  final String name;
  final String peerId;
  final List<SinosPermission> permissions;
  final bool permissionsOpen;
  final VoidCallback onTogglePermissions;
  final VoidCallback onAccept;
  final VoidCallback onRefuse;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final surface = dark ? const Color(0xFF172131) : Colors.white;
    final page = dark ? const Color(0xFF0E1521) : const Color(0xFFF4F7FC);
    final text = dark ? Colors.white : const Color(0xFF0B1F3C);
    final muted = dark ? Colors.white70 : const Color(0xFF5B6B86);
    final line = dark ? const Color(0xFF26364F) : const Color(0xFFCDD8E8);
    final tint = dark ? const Color(0xFF1D3050) : const Color(0xFFE6F1FF);
    const blue = Color(0xFF0A84FF);
    return Container(
      color: page,
      padding: const EdgeInsets.all(14),
      child: Container(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF0B1F3C), Color(0xFF0A3A7A)]),
              ),
              child: Image.asset('assets/logo_dark.png',
                  height: 56,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Text('SINOS DESK',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 22,
                          letterSpacing: 2))),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                child: Column(
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF0A84FF), Color(0xFF0000D0)]),
                        boxShadow: [
                          BoxShadow(
                              color: blue.withOpacity(0.35),
                              blurRadius: 14,
                              offset: const Offset(0, 6))
                        ],
                      ),
                      child: const Icon(Icons.headset_mic_outlined,
                          color: Colors.white, size: 46),
                    ),
                    const SizedBox(height: 14),
                    Text(
                        'Um atendente da Sinos quer conectar ao seu computador',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: text,
                            fontSize: 19,
                            height: 1.25,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Text(
                        'Ele poder\u00e1 ver a sua tela e controlar o computador para ajudar voc\u00ea.',
                        textAlign: TextAlign.center,
                        style:
                            TextStyle(color: muted, fontSize: 13, height: 1.35)),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                          color: tint, borderRadius: BorderRadius.circular(10)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.person_rounded,
                              size: 18, color: blue),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text('$name  \u2022  ID $peerId',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: text, fontSize: 13)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: onTogglePermissions,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                            border: Border.all(color: line),
                            borderRadius: BorderRadius.circular(10)),
                        child: Row(
                          children: [
                            const Icon(Icons.shield_outlined,
                                size: 18, color: blue),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text('Permiss\u00f5es',
                                  style: TextStyle(
                                      color: text,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600)),
                            ),
                            Icon(
                                permissionsOpen
                                    ? Icons.expand_less_rounded
                                    : Icons.expand_more_rounded,
                                color: muted),
                          ],
                        ),
                      ),
                    ),
                    if (permissionsOpen)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Column(
                          children: [
                            for (final p in permissions)
                              SwitchListTile(
                                dense: true,
                                contentPadding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                secondary: Icon(p.icon, size: 20, color: muted),
                                title: Text(p.label,
                                    style:
                                        TextStyle(color: text, fontSize: 13)),
                                value: p.value,
                                activeColor: blue,
                                onChanged: p.onChanged,
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onRefuse,
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text('Recusar'),
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          foregroundColor: text,
                          side: BorderSide(color: muted.withOpacity(0.5)),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10))),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onAccept,
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Aceitar',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          backgroundColor: blue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10))),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
