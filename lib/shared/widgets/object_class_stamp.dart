import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';
import '../../core/dicts/app_dicts.dart';

class ObjectClassStamp extends StatelessWidget {
  const ObjectClassStamp({
    super.key,
    required this.label,
    this.tone = StampTone.safe,
    this.expand = false,
  });

  final String label;
  final StampTone tone;
  /// 撑满父宽（头像框底部状态条）
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final color = switch (tone) {
      StampTone.safe => colors.stampSafe,
      StampTone.watch => colors.stampWatch,
      StampTone.archived => colors.stampArchived,
      StampTone.seal => colors.accentSeal,
    };

    return Container(
      width: expand ? double.infinity : null,
      alignment: expand ? Alignment.center : null,
      padding: EdgeInsets.symmetric(
        horizontal: expand ? 4 : 8,
        vertical: expand ? 5 : 4,
      ),
      decoration: BoxDecoration(
        border: expand
            ? Border(
                left: BorderSide(color: color, width: 1.5),
                right: BorderSide(color: color, width: 1.5),
                bottom: BorderSide(color: color, width: 1.5),
              )
            : Border.all(color: color, width: 1.5),
        borderRadius: expand
            ? const BorderRadius.vertical(bottom: Radius.circular(2))
            : BorderRadius.circular(2),
      ),
      child: Text(
        label.toUpperCase(),
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.ibmPlexMono(
          color: color,
          fontSize: expand ? 10 : 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

enum StampTone { safe, watch, archived, seal }

StampTone stampToneForPetStatus(String status) => switch (status) {
      PetStatusDict.dead => StampTone.seal,
      PetStatusDict.archived => StampTone.archived,
      _ => StampTone.safe,
    };
