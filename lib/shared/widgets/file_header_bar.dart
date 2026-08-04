import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';

class FileHeaderBar extends StatelessWidget {
  const FileHeaderBar({
    super.key,
    required this.itemCode,
    required this.title,
    this.stamp,
    this.subtitle,
  });

  final String itemCode;
  final String title;
  final Widget? stamp;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16, 8 + top, 16, 10),
      decoration: BoxDecoration(
        color: colors.header,
        border: Border(bottom: BorderSide(color: colors.accentSeal, width: 2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  itemCode,
                  style: GoogleFonts.ibmPlexMono(
                    color: colors.textOnHeader.withValues(alpha: 0.75),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                  ),
                ),
                Text(
                  title,
                  style: GoogleFonts.libreBaskerville(
                    color: colors.textOnHeader,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: colors.textOnHeader.withValues(alpha: 0.7),
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
          ?stamp,
        ],
      ),
    );
  }
}
