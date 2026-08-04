import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';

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
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        16,
        14 + MediaQuery.paddingOf(context).top,
        16,
        14,
      ),
      decoration: BoxDecoration(
        color: colors.header,
        border: Border(bottom: BorderSide(color: colors.accentSeal, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppConstants.siteName,
            style: GoogleFonts.ibmPlexMono(
              color: colors.textOnHeader.withValues(alpha: 0.7),
              fontSize: 10,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      itemCode,
                      style: GoogleFonts.ibmPlexMono(
                        color: colors.textOnHeader,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style: GoogleFonts.libreBaskerville(
                        color: colors.textOnHeader,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          color: colors.textOnHeader.withValues(alpha: 0.75),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (stamp != null) stamp!,
            ],
          ),
        ],
      ),
    );
  }
}
