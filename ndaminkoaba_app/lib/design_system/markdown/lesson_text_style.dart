import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../colors/app_colors.dart';
import '../typography/app_typography.dart';

/// One reading style for lesson text, on the lesson screen and in the admin
/// preview: serif headings, the literacy typeface for text, and calm tables.
MarkdownStyleSheet lessonTextStyle({bool wideTables = false}) {
  TextStyle heading(double size) =>
      AppTypography.h2.copyWith(color: AppColors.deep, fontSize: size);

  return MarkdownStyleSheet(
    p: AppTypography.lessonBody,
    strong: AppTypography.lessonBodyStrong,
    listBullet: AppTypography.lessonBody,
    h1: heading(24),
    h2: heading(21),
    h3: heading(18),
    blockSpacing: 14,
    tableHead: AppTypography.lessonBody.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: AppColors.deep,
    ),
    tableBody: AppTypography.lessonBody.copyWith(fontSize: 15, height: 1.4),
    tableHeadAlign: TextAlign.left,
    // A chart with many columns keeps its width and scrolls sideways inside
    // the page; a narrow table fills the line.
    tableColumnWidth: wideTables
        ? const IntrinsicColumnWidth()
        : const FlexColumnWidth(),
    blockquotePadding: const EdgeInsets.all(12),
    blockquoteDecoration: BoxDecoration(
      color: AppColors.cardAlt,
      borderRadius: BorderRadius.circular(12),
    ),
    horizontalRuleDecoration: const BoxDecoration(
      border: Border(top: BorderSide(color: AppColors.divider, width: 1.5)),
    ),
    tableCellsPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    tableBorder: TableBorder.all(
      color: AppColors.divider,
      borderRadius: BorderRadius.circular(10),
    ),
  );
}

/// Whether any table in [text] has more than four columns.
bool hasWideTable(String text) => text
    .split('\n')
    .map((line) => line.trim())
    .any(
      (line) =>
          line.startsWith('|') &&
          line.endsWith('|') &&
          '|'.allMatches(line).length > 5,
    );
