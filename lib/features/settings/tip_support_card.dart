import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';
import '../../core/tip/alipay_tip.dart';
import '../../shared/widgets/app_feedback.dart';

/// 「我的 → 关于」轻量打赏区块
class TipSupportCard extends StatefulWidget {
  const TipSupportCard({super.key});

  @override
  State<TipSupportCard> createState() => _TipSupportCardState();
}

class _TipSupportCardState extends State<TipSupportCard> {
  String _amount = AlipayTip.presetAmounts.first;

  Future<void> _pickCustom() async {
    final colors = context.appColors;
    final controller = TextEditingController(
      text: AlipayTip.presetAmounts.contains(_amount) ? '' : _amount,
    );
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('自定义金额'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          ],
          decoration: const InputDecoration(
            labelText: '金额（元）',
            hintText: '请输入金额',
            prefixText: '¥ ',
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            style: FilledButton.styleFrom(
              backgroundColor: colors.accentClass,
            ),
            child: const Text('确定'),
          ),
        ],
      ),
    );
    if (raw == null) return;
    final normalized = AlipayTip.normalizeAmount(raw);
    if (normalized == null) {
      if (mounted) showAppSnack(context, '请输入 0～5000 之间的有效金额');
      return;
    }
    setState(() => _amount = normalized);
  }

  Future<void> _tip() async {
    await openAlipayTip(context, amount: _amount);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isCustom = !AlipayTip.presetAmounts.contains(_amount);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: colors.borderRule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.favorite_border, size: 18, color: colors.accentSeal),
              const SizedBox(width: 8),
              Text(
                '打赏支持',
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '如果喜欢这款 App，欢迎支持，感谢您的赞助。',
            style: TextStyle(
              color: colors.textMuted,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < AlipayTip.presetAmounts.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _AmountChip(
                    label: '¥${AlipayTip.presetAmounts[i]}',
                    selected: _amount == AlipayTip.presetAmounts[i],
                    onTap: () => setState(
                      () => _amount = AlipayTip.presetAmounts[i],
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 8),
              Expanded(
                child: _AmountChip(
                  label: isCustom ? '¥$_amount' : '自定义',
                  selected: isCustom,
                  onTap: _pickCustom,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _tip,
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.accentClass,
                side: BorderSide(color: colors.accentClass),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              child: Text(
                '支付宝打赏  ¥$_amount',
                style: GoogleFonts.ibmPlexMono(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountChip extends StatelessWidget {
  const _AmountChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Material(
      color: selected
          ? colors.accentClass.withValues(alpha: 0.14)
          : colors.surface,
      borderRadius: BorderRadius.circular(4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          width: double.infinity,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: selected ? colors.accentClass : colors.borderRule,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? colors.accentClass : colors.textPrimary,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
