import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/privacy/privacy_policy.dart';

/// 隐私政策正文区块（签署页 / 查阅页共用）
class PrivacyPolicyBody extends StatelessWidget {
  const PrivacyPolicyBody({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < PrivacyPolicy.sections.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          Text(
            PrivacyPolicy.sections[i].heading,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            PrivacyPolicy.sections[i].body,
            style: TextStyle(
              color: colors.textMuted,
              height: 1.5,
              fontSize: 13,
            ),
          ),
        ],
      ],
    );
  }
}
