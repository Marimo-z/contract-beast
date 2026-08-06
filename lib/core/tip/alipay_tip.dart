import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../shared/widgets/app_feedback.dart';
import '../constants/app_constants.dart';

/// 轻量支付宝打赏：唤起个人收款页（无需商户收单 / 服务端签名）
abstract final class AlipayTip {
  static const presetAmounts = <String>['6.6', '16.6', '66'];

  /// 构造支付宝转账 scheme
  static Uri buildUri({required String amount}) {
    final biz = jsonEncode({
      's': 'money',
      'u': AppConstants.alipayPayeeUid,
      'a': amount,
      'm': AppConstants.alipayTipMemo,
    });
    return Uri.parse(
      'alipays://platformapi/startapp'
      '?appId=20000123'
      '&actionType=scan'
      '&biz_data=${Uri.encodeComponent(biz)}',
    );
  }

  /// 规范化金额字符串；非法返回 null
  static String? normalizeAmount(String raw) {
    final t = raw.trim().replaceAll('￥', '').replaceAll('¥', '');
    final n = double.tryParse(t);
    if (n == null || n <= 0 || n > 5000) return null;
    if (n == n.roundToDouble()) return n.toInt().toString();
    return n.toStringAsFixed(2);
  }

  static Future<bool> open({required String amount}) {
    final uri = buildUri(amount: amount);
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

Future<void> openAlipayTip(
  BuildContext context, {
  required String amount,
}) async {
  try {
    final ok = await AlipayTip.open(amount: amount);
    if (!ok && context.mounted) {
      showAppSnack(context, '打不开支付宝，请确认已安装');
    }
  } catch (_) {
    if (context.mounted) {
      showAppSnack(context, '打不开支付宝，请确认已安装');
    }
  }
}
