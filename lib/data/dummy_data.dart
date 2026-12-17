import 'package:flutter/material.dart';

/// ====== DATA DUMMY PRODUK ======
class Product {
  final String id;
  final String name;
  final String category;
  final String description;
  final int price;
  final double rating;
  final IconData icon;
  final Color color;

  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.price,
    required this.rating,
    required this.icon,
    required this.color,
  });
}

const List<String> productCategories = [
  'Semua',
  'Smartphone',
  'Laptop',
  'Audio',
  'Aksesoris',
];

const List<Product> dummyProducts = [
  Product(
    id: 'P01',
    name: 'Smartphone Nova X',
    category: 'Smartphone',
    description: 'Layar AMOLED 6,5", RAM 8 GB, memori 256 GB, baterai 5000 mAh.',
    price: 4299000,
    rating: 4.7,
    icon: Icons.smartphone,
    color: Color(0xFF0B5FFF),
  ),
  Product(
    id: 'P02',
    name: 'Smartphone Lite A',
    category: 'Smartphone',
    description: 'Ponsel entry-level, RAM 4 GB, memori 64 GB, kamera ganda 50 MP.',
    price: 1799000,
    rating: 4.3,
    icon: Icons.phone_android,
    color: Color(0xFF00A3A3),
  ),
  Product(
    id: 'P03',
    name: 'Laptop Pro 14',
    category: 'Laptop',
    description: 'Prosesor 8 core, RAM 16 GB, SSD 512 GB, layar 14" IPS.',
    price: 11499000,
    rating: 4.8,
    icon: Icons.laptop_mac,
    color: Color(0xFF6C3BFF),
  ),
  Product(
    id: 'P04',
    name: 'Laptop Study 15',
    category: 'Laptop',
    description: 'Laptop kuliah ringan, RAM 8 GB, SSD 256 GB, baterai tahan 9 jam.',
    price: 6799000,
    rating: 4.4,
    icon: Icons.laptop_chromebook,
    color: Color(0xFFFF7A00),
  ),
  Product(
    id: 'P05',
    name: 'Headphone Bass+',
    category: 'Audio',
    description: 'Headphone nirkabel, noise cancelling, baterai 30 jam.',
    price: 899000,
    rating: 4.5,
    icon: Icons.headphones,
    color: Color(0xFFE5365C),
  ),
  Product(
    id: 'P06',
    name: 'Speaker Mini Boom',
    category: 'Audio',
    description: 'Speaker Bluetooth portabel tahan air IPX6, suara 360 derajat.',
    price: 549000,
    rating: 4.2,
    icon: Icons.speaker,
    color: Color(0xFF2E9E4F),
  ),
  Product(
    id: 'P07',
    name: 'Smartwatch Fit S',
    category: 'Aksesoris',
    description: 'Pemantau detak jantung, tidur, dan 20 mode olahraga.',
    price: 749000,
    rating: 4.1,
    icon: Icons.watch,
    color: Color(0xFF8E44AD),
  ),
  Product(
    id: 'P08',
    name: 'Powerbank 20.000 mAh',
    category: 'Aksesoris',
    description: 'Fast charging 22,5 W, dua port USB dan satu USB-C.',
    price: 329000,
    rating: 4.6,
    icon: Icons.battery_charging_full,
    color: Color(0xFFF2A900),
  ),
];

/// ====== DATA DUMMY AKUN (disimpan di memori, hilang saat aplikasi ditutup) ======
class UserAccount {
  final String name;
  final String email;
  final String phone;
  final String password;

  const UserAccount({
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
  });
}

class AuthService {
  AuthService._();

  static final List<UserAccount> _users = [
    const UserAccount(
      name: 'Junior',
      email: 'junior@email.com',
      phone: '081234567890',
      password: '123456',
    ),
  ];

  static UserAccount? currentUser;

  /// Mengembalikan false jika email sudah terdaftar.
  static bool register(UserAccount user) {
    final exists =
        _users.any((u) => u.email.toLowerCase() == user.email.toLowerCase());
    if (exists) return false;
    _users.add(user);
    return true;
  }

  /// Login memakai email ATAU nama pengguna.
  static bool login(String identity, String password) {
    final id = identity.trim().toLowerCase();
    for (final u in _users) {
      final match = u.email.toLowerCase() == id || u.name.toLowerCase() == id;
      if (match && u.password == password) {
        currentUser = u;
        return true;
      }
    }
    return false;
  }

  static void logout() => currentUser = null;
}

String formatRupiah(int value) {
  final s = value.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return 'Rp $buf';
}
