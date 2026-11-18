import '../../features/cart/cart_controller.dart';
import '../../features/home/data/models/product.dart';

class CartAdapter {
  static void add(CartController cart, Product product, int qty) => cart.addQuantity(product, qty);
  static double total(CartController cart) => cart.totalPrice;
  static int count(CartController cart) => cart.items.length;
}