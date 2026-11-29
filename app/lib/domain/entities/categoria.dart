/// Tipo de objeto (Electrónicos, Llaves, ...).
class Categoria {
  const Categoria({
    required this.id,
    required this.nombre,
    required this.icono,
    this.abiertos = 0,
  });

  final int id;
  final String nombre;

  /// Nombre corto que la app traduce a un ícono (ver IconosCategoria).
  final String icono;

  /// Reportes abiertos en esta categoría.
  final int abiertos;

  @override
  bool operator ==(Object other) => other is Categoria && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
