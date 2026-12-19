/// Semáforos de validación PPCL (RD 487/2022 y RD 3/2023).
/// Devuelve null si no hay regla para ese campo de esa tabla.
enum SemaforoEstado { ok, fueraDeRango }

SemaforoEstado? evaluarSemaforo(String slug, String key, num valor) {
  switch (slug) {
    case 'puntos-terminales':
      if (key == 'TFria') {
        return valor < 20 ? SemaforoEstado.ok : SemaforoEstado.fueraDeRango;
      }
      if (key == 'TCal') {
        return valor >= 60 ? SemaforoEstado.ok : SemaforoEstado.fueraDeRango;
      }
      if (key == 'Cloro') {
        return (valor >= 0.4 && valor <= 1.0)
            ? SemaforoEstado.ok
            : SemaforoEstado.fueraDeRango;
      }
      return null;
    case 'turbidez':
      if (key == 'TurbidezFria' || key == 'TurbidezCal') {
        return valor < 4 ? SemaforoEstado.ok : SemaforoEstado.fueraDeRango;
      }
      return null;
    case 'cloro-ph':
      if (key == 'Cloro') {
        return (valor >= 0.4 && valor <= 1.0)
            ? SemaforoEstado.ok
            : SemaforoEstado.fueraDeRango;
      }
      if (key == 'Ph') {
        return (valor >= 6.5 && valor <= 8.5)
            ? SemaforoEstado.ok
            : SemaforoEstado.fueraDeRango;
      }
      return null;
    case 'depositos-afch':
      if (key == 'Temperatura') {
        return valor >= 60 ? SemaforoEstado.ok : SemaforoEstado.fueraDeRango;
      }
      return null;
    case 'incendios':
      if (key == 'Cloro') {
        return (valor >= 0.5 && valor <= 1.0)
            ? SemaforoEstado.ok
            : SemaforoEstado.fueraDeRango;
      }
      if (key == 'Ph') {
        return (valor >= 6.5 && valor <= 9.0)
            ? SemaforoEstado.ok
            : SemaforoEstado.fueraDeRango;
      }
      return null;
    default:
      return null;
  }
}