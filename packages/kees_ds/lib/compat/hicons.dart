import 'package:flutter/widgets.dart';
// import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

abstract final class HIcons {
  // Duotone icons
  static const calendar = PhosphorIconsDuotone.calendar;
  static const camera = PhosphorIconsDuotone.camera;
  static const cameraPlus = PhosphorIconsDuotone.cameraPlus;
  static const checkCircle = PhosphorIconsDuotone.checkCircle;
  static const checkFat = PhosphorIconsDuotone.checkFat;
  static const clipboardText = PhosphorIconsDuotone.clipboardText;
  static const cloudArrowUp = PhosphorIconsDuotone.cloudArrowUp;
  static const cloudCheck = PhosphorIconsDuotone.cloudCheck;
  static const cloudSlash = PhosphorIconsDuotone.cloudSlash;
  static const cloudWarning = PhosphorIconsDuotone.cloudWarning;
  static const exam = PhosphorIconsDuotone.exam;
  static const images = PhosphorIconsDuotone.images;
  static const magnifyingGlass = PhosphorIconsDuotone.magnifyingGlass;
  static const pencil = PhosphorIconsDuotone.pencil;
  static const pencilSimpleLine = PhosphorIconsDuotone.pencilSimpleLine;
  static const qrCode = PhosphorIconsDuotone.qrCode;
  static const radioButton = PhosphorIconsDuotone.radioButton;
  static const shootingStar = PhosphorIconsDuotone.shootingStar;
  static const squaresFour = PhosphorIconsDuotone.squaresFour;
  static const videoCamera = PhosphorIconsDuotone.videoCamera;
  static const warning = PhosphorIconsDuotone.warning;
  static const xCircle = PhosphorIconsDuotone.xCircle;
  static const house = PhosphorIconsDuotone.house;
  static const article = PhosphorIconsDuotone.article;
  static const gear = PhosphorIconsDuotone.gear;
  static const usersFour = PhosphorIconsDuotone.usersFour;
  static const userMinus = PhosphorIconsDuotone.userMinus;

  // Fill icons
  static const play = PhosphorIconsFill.play;

  // Regular icons
  static const caretRight = PhosphorIconsRegular.caretRight;
  static const userFocus = PhosphorIconsRegular.userFocus;
}

extension HIcon on PhosphorDuotoneIconData {
  Widget icon({
    Key? key,
    double? size,
    Color? color,
    double? fill,
    double? weight,
    double? grade,
    double? opticalSize,
    List<Shadow>? shadows,
    String? semanticLabel,
    TextDirection? textDirection,
  }) => PhosphorIcon(
    this,
    key: key,
    size: size,
    color: color,
    // fill: fill,
    // weight: weight,
    // grade: grade,
    // opticalSize: opticalSize,
    // shadows: shadows,
    semanticLabel: semanticLabel,
    textDirection: textDirection,
  );
}

extension HIconWidget on IconData {
  Widget icon({
    Key? key,
    double? size,
    Color? color,
    double? fill,
    // double? weight,
    // double? grade,
    // double? opticalSize,
    // List<Shadow>? shadows,
    String? semanticLabel,
    TextDirection? textDirection,
  }) => PhosphorIcon(
    this,
    key: key,
    size: size,
    color: color,
    // fill: fill,
    // weight: weight,
    // grade: grade,
    // opticalSize: opticalSize,
    // shadows: shadows,
    semanticLabel: semanticLabel,
    textDirection: textDirection,
  );
}
