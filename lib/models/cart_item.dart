import 'produk.dart';

class CartItem {
  final Produk produk;
  int kuantiti;

  CartItem({
    required this.produk,
    this.kuantiti = 1,
  });

  double get subtotal => produk.hargaJual * kuantiti;

  bool tambahKuantiti() {
    if (kuantiti < produk.stok) {
      kuantiti++;
      return true;
    }
    return false;
  }

  bool kurangiKuantiti() {
    if (kuantiti > 1) {
      kuantiti--;
      return true;
    }
    return false;
  }
}