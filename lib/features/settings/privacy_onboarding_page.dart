import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/privacy/privacy_policy.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/file_header_bar.dart';
import 'privacy_policy_body.dart';

/// 首次进入：阅读并同意隐私政策
class PrivacyOnboardingPage extends ConsumerStatefulWidget {
  const PrivacyOnboardingPage({super.key});

  @override
  ConsumerState<PrivacyOnboardingPage> createState() =>
      _PrivacyOnboardingPageState();
}

class _PrivacyOnboardingPageState extends ConsumerState<PrivacyOnboardingPage> {
  bool _saving = false;

  Future<void> _agree() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(settingsRepositoryProvider)
          .set(AppConstants.settingPrivacyAccepted, '1');
      if (!mounted) return;
      final speciesDone = await ref
          .read(settingsRepositoryProvider)
          .get(AppConstants.settingSpeciesOnboardingDone, fallback: '0');
      if (!mounted) return;
      if (speciesDone == '1') {
        context.go('/home');
      } else {
        context.go('/onboarding/species');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('保存失败：$e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Column(
          children: [
            const FileHeaderBar(
              itemCode: 'PRIVACY',
              title: PrivacyPolicy.title,
              subtitle: '使用前请先阅读并同意',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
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
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '点击下方按钮即表示你已阅读并同意本隐私政策。',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.ibmPlexMono(
                        fontSize: 11,
                        color: colors.textMuted,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton(
                      onPressed: _saving ? null : _agree,
                      child: Text(_saving ? '保存中…' : '同意并继续'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
