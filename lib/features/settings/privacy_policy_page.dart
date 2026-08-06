import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/privacy/privacy_policy.dart';
import '../../shared/widgets/file_header_bar.dart';
import 'privacy_policy_body.dart';

/// 「我的」中查阅隐私政策（无需再次签署）
class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Scaffold(
      body: Column(
        children: [
          const FileHeaderBar(
            itemCode: 'PRIVACY',
            title: PrivacyPolicy.title,
            subtitle: '不收集用户数据 · 本地存档',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  decoration: BoxDecoration(
                    color: colors.accentClass.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: colors.accentClass.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    PrivacyPolicy.summary,
                    style: TextStyle(
                      color: colors.textPrimary,
                      height: 1.45,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const PrivacyPolicyBody(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
