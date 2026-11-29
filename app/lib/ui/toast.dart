import 'package:flutter/material.dart';

import 'theme/design_tokens.dart';

/// 完了を短く知らせるトースト。
///
/// **`SnackBar` を使わない理由**（2026-08-23・岡田さん判断）。
///
/// `SnackBar` は画面下端に出るため、**下部ナビと重なって導線を塞ぐ**。
/// 「保存しました」を読んでいる間、タブが押せない。
/// 完了の通知は読ませるものではなく、**目に入れば足りる**。
///
/// | | `SnackBar` | ここ |
/// |---|---|---|
/// | 位置 | 下端（ナビに重なる） | **中央** |
/// | 表示時間 | 4秒 | **1秒** |
/// | 操作 | 押せる（再試行など） | 押せない |
///
/// **失敗の通知には使わない。** あちらは読ませる必要があり、再試行の
/// ボタンも要る。`error_snack_bar.dart` の `SnackBar` のままにする。
///
/// 画面が消えても残るよう、**ルートの `Overlay`** に挿す。SCR-05 は保存後に
/// ホームへ戻るので、自分の `Overlay` に挿すと出た瞬間に消える。
void showToast(BuildContext context, String message) {
  final overlay = Overlay.of(context, rootOverlay: true);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Toast(
      message: message,
      // 消え終わったら自分で外す。残すと次のトーストが上に重なる。
      onFinished: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  overlay.insert(entry);
}

class _Toast extends StatefulWidget {
  const _Toast({required this.message, required this.onFinished});

  final String message;

  /// 消え終わったときに呼ぶ。`OverlayEntry` を外すのは呼び出し側。
  final VoidCallback onFinished;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  /// 出る → 1秒とどまる → 消える。合計 1.35 秒。
  static const _fadeIn = Duration(milliseconds: 150);
  static const _hold = Duration(milliseconds: 1000);
  static const _fadeOut = Duration(milliseconds: 200);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _fadeIn,
    reverseDuration: _fadeOut,
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
    _scheduleRemoval();
  }

  Future<void> _scheduleRemoval() async {
    await Future<void>.delayed(_fadeIn + _hold);
    if (!mounted) return;
    await _controller.reverse();
    if (!mounted) return;
    widget.onFinished();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return IgnorePointer(
      child: Center(
        child: FadeTransition(
          opacity: _controller,
          child: Material(
            color: Colors.transparent,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 260),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                // 半透明の `surface` だと地色が透けて読めない。ナビと同じ濃さ。
                color: t.navBg,
                borderRadius: BorderRadius.circular(Dimens.radiusInput),
                border: Border.all(color: t.hairline),
                boxShadow: const [
                  BoxShadow(
                    color: Color.fromRGBO(0, 0, 0, 0.35),
                    blurRadius: 20,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 10,
                children: [
                  // デザインのトーストの `✓`（`SCR-05 設定.dc.html`）。
                  Container(
                    width: 19,
                    height: 19,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: t.fill,
                      borderRadius: BorderRadius.circular(Dimens.radiusChip),
                    ),
                    child: Text(
                      '✓',
                      style: TextStyle(
                        color: t.ctaFg,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      widget.message,
                      style: TextStyle(
                        color: t.textColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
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
