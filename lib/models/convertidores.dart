import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore devuelve las fechas como [Timestamp]. Esta función las
/// convierte a [DateTime] y tolera valores nulos (por ejemplo, cuando
/// `serverTimestamp` todavía no ha sido confirmado por el servidor).
DateTime? fechaDesdeFirestore(dynamic valor) {
  if (valor is Timestamp) return valor.toDate();
  if (valor is DateTime) return valor;
  return null;
}
