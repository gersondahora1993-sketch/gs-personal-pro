double calcIMC(double pesoKg, double alturaM) {
  if (alturaM <= 0) return 0;
  return pesoKg / (alturaM * alturaM);
}

String classificarIMC(double imc) {
  if (imc == 0) return '-';
  if (imc < 18.5) return 'Abaixo do peso';
  if (imc < 25) return 'Normal';
  if (imc < 30) return 'Sobrepeso';
  if (imc < 35) return 'Obesidade I';
  if (imc < 40) return 'Obesidade II';
  return 'Obesidade III';
}

int calcIdade(DateTime nasc) {
  final hoje = DateTime.now();
  var idade = hoje.year - nasc.year;
  if (hoje.month < nasc.month || (hoje.month == nasc.month && hoje.day < nasc.day)) idade--;
  return idade;
}

String iniciais(String nome) {
  final limpo = nome.trim();
  if (limpo.isEmpty) return '?';
  final p = limpo.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
  if (p.isEmpty) return '?';
  if (p.length == 1) return p.first.substring(0, 1).toUpperCase();
  return (p.first.substring(0, 1) + p.last.substring(0, 1)).toUpperCase();
}
