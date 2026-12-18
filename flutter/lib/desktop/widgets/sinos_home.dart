// Tela inicial do sinosDesk: tudo centralizado, no visual do sistema da Sinos Service.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/formatter/id_formatter.dart';
import 'package:flutter_hbb/desktop/pages/connection_page.dart';
import 'package:flutter_hbb/desktop/widgets/sinos_history.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/server_model.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';

const _navy = Color(0xFF0B1F3C);
const _blue = Color(0xFF0A84FF);
const _blueDark = Color(0xFF0262C9);
const _page = Color(0xFFF4F7FC);
const _border = Color(0xFFCDD8E8);
const _width = 620.0;
const _muted = Color(0xFF5B6B86);

const _blueGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_blue, _blueDark]);

class SinosHome extends StatefulWidget {
  const SinosHome({Key? key, required this.helpCards}) : super(key: key);

  final Widget helpCards;

  @override
  State<SinosHome> createState() => _SinosHomeState();
}

class _SinosHomeState extends State<SinosHome> with WindowListener {
  final _idController = IDTextEditingController();

  @override
  void initState() {
    super.initState();
    Get.put<IDTextEditingController>(_idController);
    windowManager.addListener(this);
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    if (Get.isRegistered<IDTextEditingController>()) {
      Get.delete<IDTextEditingController>();
    }
    _idController.dispose();
    super.dispose();
  }

  @override
  void onWindowClose() {
    super.onWindowClose();
    bind.mainOnMainWindowClose();
  }

  void _connect() {
    SinosHistory.record(_idController.id);
    connect(context, _idController.id);
  }

  void _openHistory() => showSinosHistory(context, dark: _dark, onConnect: (id) {
        _idController.text = formatID(id);
        _connect();
      });

  bool get _dark => Theme.of(context).brightness == Brightness.dark;
  Color get _pageColor => _dark ? const Color(0xFF0E1521) : _page;
  Color get _surface => _dark ? const Color(0xFF172131) : Colors.white;
  Color get _titleTint => _dark ? const Color(0xFF1D3050) : const Color(0xFFE6F1FF);
  Color get _fieldColor => _dark ? const Color(0xFF0F1826) : const Color(0xFFF8FAFD);
  Color get _borderColor => _dark ? const Color(0xFF2C3A52) : _border;
  Color get _textColor => _dark ? const Color(0xFFE8EFFA) : _navy;
  Color get _mutedColor => _dark ? const Color(0xFF93A4C0) : _muted;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _dark ? MyTheme.darkTheme : MyTheme.lightTheme,
      child: Material(
        color: _pageColor,
        child: Column(
          children: [
            Expanded(
              child: _ScaleUp(
                child: SingleChildScrollView(
                  child: Stack(
                    children: [
                      const Positioned(
                          top: 0, left: 0, right: 0, child: _Header()),
                      SizedBox(
                        width: double.infinity,
                        child: Column(
                          children: [
                            const SizedBox(height: 10),
                            Image.asset('assets/logo_dark.png',
                                width: 230, height: 72, fit: BoxFit.contain),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _line(),
                                const SizedBox(width: 10),
                                const Text('SUPORTE REMOTO',
                                    style: TextStyle(
                                        color: Color(0xFFBFDCFF),
                                        fontSize: 11,
                                        letterSpacing: 4,
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(width: 6),
                                _line(),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ConstrainedBox(
                              constraints:
                                  const BoxConstraints(maxWidth: _width),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    _buildIdCard(),
                                    const SizedBox(height: 10),
                                    _buildConnectCard(),
                                    widget.helpCards,
                                    const SizedBox(height: 10),
                                    _buildSteps(),
                                    const SizedBox(height: 10),
                                    _buildBadges(),
                                    const SizedBox(height: 10),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Divider(height: 1, color: _borderColor),
            ColoredBox(
              color: _surface,
              child: const OnlineStatusWidget(hideServerTip: true),
            ),
          ],
        ),
      ),
    );
  }

  Widget _line() =>
      Container(width: 36, height: 1, color: const Color(0x66BFDCFF));

  Widget _buildIdCard() {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: _blueGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(
              color: Color(0x59034696), blurRadius: 24, offset: Offset(0, 10))
        ],
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
            child: SizedBox(
              width: double.infinity,
              child: Consumer<ServerModel>(
                builder: (context, model, child) => _buildIdContent(model),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIdContent(ServerModel model) {
    const white = TextStyle(color: Colors.white);
    // Vazio no modo padrão (aceitar por clique); aparece se escolherem senha.
    final showPassword = model.approveMode != 'click' &&
        model.verificationMethod != kUsePermanentPassword;
    void copy(String text) {
      Clipboard.setData(ClipboardData(text: text));
      showToast(translate("Copied"));
    }

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.badge_outlined, size: 17, color: Colors.white),
            const SizedBox(width: 6),
            Text('SEU ID',
                style: white.copyWith(
                    fontSize: 13,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w700)),
          ],
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: model.serverId,
          builder: (context, value, child) => FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value.text,
                style: white.copyWith(
                    fontSize: 46,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w800)),
          ),
        ),
        const SizedBox(height: 2),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => copy(model.serverId.text),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.copy, size: 14, color: _blueDark),
                  SizedBox(width: 6),
                  Text('Copiar ID',
                      style: TextStyle(
                          color: _blueDark,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.headset_mic_outlined,
                size: 16, color: Colors.white),
            const SizedBox(width: 8),
            Flexible(
              child: Text.rich(
                const TextSpan(
                  text: 'Informe essa numeração para o suporte da ',
                  children: [
                    TextSpan(
                        text: 'Sinos Service',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    TextSpan(text: '.'),
                  ],
                ),
                textAlign: TextAlign.center,
                style: white.copyWith(fontSize: 14),
              ),
            ),
          ],
        ),
        if (showPassword)
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: model.serverPasswd,
            builder: (context, value, child) => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SelectableText('Senha: ${value.text}',
                    style: white.copyWith(fontSize: 15)),
                IconButton(
                  tooltip: translate('Refresh Password'),
                  icon:
                      const Icon(Icons.refresh, size: 18, color: Colors.white),
                  onPressed: () => bind.mainUpdateTemporaryPassword(),
                ),
              ],
            ),
          ),
      ],
    );
  }

  BoxDecoration get _cardDecoration => BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
              color: Color(0x1A10203C), blurRadius: 14, offset: Offset(0, 4))
        ],
      );

  Widget _cardTitle(IconData icon, String title, {Widget? trailing}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [_titleTint, _surface]),
        border: Border(left: BorderSide(color: _blue, width: 4)),
      ),
      child: Row(
        children: [
          _iconBubble(icon, 28),
          const SizedBox(width: 10),
          Text(title,
              style: TextStyle(
                  color: _textColor, fontSize: 14, fontWeight: FontWeight.w700)),
          if (trailing != null) ...[const Spacer(), trailing],
        ],
      ),
    );
  }

  Widget _iconBubble(IconData icon, double size) {
    return Container(
      width: size,
      height: size,
      decoration:
          const BoxDecoration(gradient: _blueGradient, shape: BoxShape.circle),
      child: Icon(icon, size: size * 0.56, color: Colors.white),
    );
  }

  Widget _buildConnectCard() {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cardTitle(Icons.connected_tv_outlined, 'Acessar outro computador',
              trailing: Tooltip(
                message: 'Últimos atendimentos',
                child: Material(
                  color: _surface,
                  shape: CircleBorder(side: BorderSide(color: _borderColor)),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _openHistory,
                    child: SizedBox(
                        width: 28,
                        height: 28,
                        child: Icon(Icons.history, size: 17, color: _textColor)),
                  ),
                ),
              )),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _idController,
                    autocorrect: false,
                    enableSuggestions: false,
                    inputFormatters: [IDTextInputFormatter()],
                    style: TextStyle(fontSize: 17, color: _textColor),
                    decoration: InputDecoration(
                      hintText: translate('Enter Remote ID'),
                      prefixIcon: const Icon(Icons.tag, size: 19, color: _blue),
                      filled: true,
                      fillColor: _fieldColor,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 13),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(9),
                          borderSide: BorderSide(color: _borderColor)),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(9),
                          borderSide: const BorderSide(color: _blue, width: 2)),
                    ),
                    onSubmitted: (_) => _connect(),
                  ).workaroundFreezeLinuxMint(),
                ),
                const SizedBox(width: 10),
                // O Ink precisa de um Material acima do fundo branco, senão fica escondido.
                Material(
                  type: MaterialType.transparency,
                  child: Ink(
                    height: 44,
                    decoration: BoxDecoration(
                        gradient: _blueGradient,
                        borderRadius: BorderRadius.circular(9)),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(9),
                      onTap: _connect,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        child: Row(
                          children: [
                            Text(translate('Connect'),
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward,
                                size: 16, color: Colors.white),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSteps() {
    Widget step(String number, IconData icon, String title, String text) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Column(
            children: [
              _iconBubble(icon, 32),
              const SizedBox(height: 5),
              Text('$number. $title',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: _textColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(text,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _mutedColor, fontSize: 12)),
            ],
          ),
        ),
      );
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                step('1', Icons.phone_in_talk_outlined, 'Fale com a gente',
                    'Entre em contato com a Sinos Service.'),
                step('2', Icons.pin_outlined, 'Informe o ID',
                    'Passe ao técnico o número acima.'),
                step('3', Icons.task_alt, 'Aceite o acesso',
                    'Clique em Aceitar quando o pedido aparecer.'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadges() {
    Widget badge(IconData icon, String text) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: _blue),
            const SizedBox(width: 5),
            Text(text, style: TextStyle(color: _mutedColor, fontSize: 12)),
          ],
        );

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 22,
      runSpacing: 6,
      children: [
        badge(Icons.lock_outline, 'Conexão criptografada'),
        badge(Icons.verified_user_outlined, 'Você autoriza o acesso'),
        badge(Icons.bolt_outlined, 'Atendimento rápido'),
      ],
    );
  }
}

/// Amplia o conteúdo em janelas maiores que o tamanho padrão, sem distorcer.
class _ScaleUp extends StatelessWidget {
  const _ScaleUp({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final scale =
          math.min(box.maxWidth / 1033, box.maxHeight / 564).clamp(1.0, 1.8);
      return FittedBox(
        fit: BoxFit.fill,
        child: SizedBox(
            width: box.maxWidth / scale,
            height: box.maxHeight / scale,
            child: child),
      );
    });
  }
}
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    Widget mark(IconData icon, double size) =>
        Icon(icon, size: size, color: Colors.white.withOpacity(0.07));

    return Container(
      height: 196,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
          gradient: LinearGradient(
              colors: [_navy, Color(0xFF0B3A78), Color(0xFF0872E8)])),
      child: Stack(
        children: [
          Positioned(left: -40, top: -30, child: mark(Icons.settings, 170)),
          Positioned(left: 150, top: 108, child: mark(Icons.build, 58)),
          Positioned(left: 70, top: 20, child: mark(Icons.wifi, 40)),
          Positioned(right: -36, top: 40, child: mark(Icons.settings, 140)),
          Positioned(right: 130, top: 18, child: mark(Icons.laptop_mac, 74)),
          Positioned(right: 60, top: 128, child: mark(Icons.shield, 44)),
        ],
      ),
    );
  }
}
