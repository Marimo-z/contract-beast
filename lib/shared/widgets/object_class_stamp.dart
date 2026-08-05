import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';
import '../../core/dicts/app_dicts.dart';

class ObjectClassStamp extends StatelessWidget {
  const ObjectClassStamp({
    super.key,
    required this.label,
    this.tone = StampTone.safe,
  });

  final String label;
  final StampTone tone;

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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1.5),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(
        label.toUpperCase(),
        style: GoogleFonts.ibmPlexMono(
          color: color,
          fontSize: 11,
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
