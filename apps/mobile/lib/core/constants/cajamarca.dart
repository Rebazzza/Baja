import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

const LatLng kCajamarcaCenter = LatLng(-7.1617, -78.5128);
const double kDefaultZoom = 14.0;

Color parseHexColor(String hex, {Color fallback = const Color(0xFF2563EB)}) {
  final cleaned = hex.replaceAll('#', '').trim();
  if (cleaned.length == 6) {
    final value = int.tryParse('FF$cleaned', radix: 16);
    if (value != null) return Color(value);
  }
  return fallback;
}
