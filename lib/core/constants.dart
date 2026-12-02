import 'package:flutter/material.dart';

// ====================== COLORES (base_ui.md) ======================
// Paleta primaria azul
const Color kBrand     = Color(0xFF1E4A7A); // primary500 — CTA, iconos activos
const Color kBrandDark = Color(0xFF0E2A47); // primary700 — snackbar bg, contraste máximo
const Color kBrandMid  = Color(0xFF163A63); // primary600
const Color kBrandSoft = Color(0xFFDCE8F4); // primary100 — fondos suaves, chips activos

// Superficies
const Color kBg   = Color(0xFFF6F8FB); // background
const Color kCard = Color(0xFFFFFFFF); // surface

// Texto
const Color kTextStrong    = Color(0xFF102132); // textPrimary
const Color kTextSecondary = Color(0xFF5E6B78); // textSecondary

// Borde
const Color kBorder = Color(0xFFD7E0EA);

// Semánticos
const Color kSuccess = Color(0xFF2FB7A4); // tracking activo, confirmación
const Color kWarning = Color(0xFFE9A23B); // detenido, alerta
const Color kError   = Color(0xFFF05A67); // crítico, eliminar
const Color kInfo    = Color(0xFF4C8DCC); // informativo

// ====================== CONFIG FIJA (NO UI) ======================

// Backend donde se manda el GPS y donde vive el TMS
// 🔧 DEV LOCAL: apunta a tu PC en la red WiFi
// Para prod: "https://serviciosapi.llamagas.nubeprivada.biz"
const String kTrackingBackend = "http://192.168.221.3:3012";

// TMS auth/refresh (mismo host que tracking)
const String kTmsBase = kTrackingBackend;

// ====================== ESTADO GLOBAL DE TOKENS ======================
String kMsuiteToken = '';
String kTrackingToken = '';
int kTokenExpSec = 0;

// ====================== HELPERS ======================
String str(dynamic v) => (v ?? '').toString().trim();
String normalizeEmail(String s) => s.trim().toLowerCase();

int toIntLoose(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is num) return v.toInt();
  final s = str(v);
  return int.tryParse(s) ?? 0;
}

String trimTrailingSlash(String s) {
  final t = s.trim();
  if (t.endsWith("/")) return t.substring(0, t.length - 1);
  return t;
}

String niceType(String raw) {
  final t = raw.trim();
  if (t.isEmpty) return '';
  if (t == '-') return '';
  return t;
}
