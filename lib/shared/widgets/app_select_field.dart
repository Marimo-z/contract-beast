import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';

/// 底部选择器的单个选项。
class AppSelectOption<T> {
  const AppSelectOption({
    required this.value,
    required this.label,
    this.leading,
    this.subtitle,
  });

  final T value;
  final String label;
  final Widget? leading;
  final String? subtitle;
}

/// 用户点选结果（可与「滑掉取消」区分；[value] 本身允许为 null，如「全部」）。
class AppSelectPick<T> {
  const AppSelectPick(this.value);
  final T value;
}

/// 底部抽屉选择列表（微信式）。取消返回 `null`；选中返回 [AppSelectPick]。
Future<AppSelectPick<T>?> showAppSelectSheet<T>({
  required BuildContext context,
  required String title,
  required List<AppSelectOption<T>> options,
  T? value,
  bool Function(T a, T b)? equals,
}) {
  bool same(T a, T b) => equals != null ? equals(a, b) : a == b;

  return showModalBottomSheet<AppSelectPick<T>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final colors = ctx.appColors;
      final maxH = MediaQuery.sizeOf(ctx).height * 0.72;
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          child: Material(
            color: colors.surface,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: colors.borderRule),
            ),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxH),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 8),
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.borderRule,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: GoogleFonts.libreBaskerville(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: '关闭',
                          onPressed: () => Navigator.pop(ctx),
                          icon: Icon(
                            Icons.close,
                            color: colors.textMuted,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: colors.borderRule),
                  Flexible(
                    child: options.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              '暂无可选项',
                              style: TextStyle(color: colors.textMuted),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            itemCount: options.length,
                            separatorBuilder: (_, _) => Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color: colors.borderRule.withValues(alpha: 0.55),
                            ),
                            itemBuilder: (context, index) {
                              final opt = options[index];
                              final isOn = value == null
                                  ? opt.value == null
                                  : same(opt.value, value as T);
                              return ListTile(
                                leading: opt.leading,
                                title: Text(
                                  opt.label,
                                  style: TextStyle(
                                    color: colors.textPrimary,
                                    fontWeight: isOn
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                  ),
                                ),
                                subtitle: opt.subtitle == null
                                    ? null
                                    : Text(
                                        opt.subtitle!,
                                        style: GoogleFonts.ibmPlexMono(
                                          fontSize: 11,
                                          color: colors.textMuted,
                                        ),
                                      ),
                                trailing: isOn
                                    ? Icon(
                                        Icons.check,
                                        color: colors.accentClass,
                                        size: 20,
                                      )
                                    : null,
                                onTap: () => Navigator.pop(
                                  ctx,
                                  AppSelectPick<T>(opt.value),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// 表单触发器：外观接近 InputDecoration，点击打开底部选择器。
class AppSelectField<T> extends StatelessWidget {
  const AppSelectField({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onSelected,
    this.enabled = true,
    this.dense = false,
    this.hintText,
    this.displayLabel,
    this.equals,
  });

  final String label;
  final List<AppSelectOption<T>> options;
  final T? value;
  final ValueChanged<T> onSelected;
  final bool enabled;
  final bool dense;
  final String? hintText;
  final String Function(T value)? displayLabel;
  final bool Function(T a, T b)? equals;

  String get _shown {
    if (value == null) {
      // 选项里可能有 null（全部）
      for (final o in options) {
        if (o.value == null) return o.label;
      }
      return hintText ?? '请选择';
    }
    if (displayLabel != null) return displayLabel!(value as T);
    for (final o in options) {
      if (equals != null) {
        if (equals!(o.value, value as T)) return o.label;
      } else if (o.value == value) {
        return o.label;
      }
    }
    return hintText ?? '$value';
  }

  Future<void> _open(BuildContext context) async {
    if (!enabled || options.isEmpty) return;
    final pick = await showAppSelectSheet<T>(
      context: context,
      title: label,
      options: options,
      value: value,
      equals: equals,
    );
    if (pick == null) return;
    onSelected(pick.value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: enabled ? () => _open(context) : null,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        isEmpty: value == null &&
            !options.any((o) => o.value == null),
        decoration: InputDecoration(
          labelText: label,
          hintText: hintText,
          isDense: dense,
          contentPadding: dense
              ? const EdgeInsets.symmetric(horizontal: 10, vertical: 8)
              : null,
          suffixIcon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: enabled ? colors.textMuted : colors.borderRule,
          ),
          enabled: enabled,
        ),
        child: Text(
          _shown,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.bodyMedium?.copyWith(
            fontSize: dense ? 14 : null,
            height: dense ? 1.2 : null,
            color: enabled
                ? colors.textPrimary
                : colors.textMuted,
          ),
        ),
      ),
    );
  }
}
