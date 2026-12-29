import 'package:flutter/material.dart';

/// 中文例句、拼音用：文字固定由左到右排（句尾的「。」「！」才不會在阿拉伯文
/// 介面跑到左邊），但靠邊方向仍跟著介面語言。
class LtrText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  const LtrText(this.text, {super.key, this.style, this.maxLines, this.overflow});

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Text(
      text,
      style: style,
      maxLines: maxLines,
      overflow: overflow,
      textDirection: rtl ? TextDirection.ltr : null,
      textAlign: rtl ? TextAlign.right : null,
    );
  }
}
