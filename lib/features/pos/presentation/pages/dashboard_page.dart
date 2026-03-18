import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_thermal_printer/flutter_thermal_printer.dart';
import 'package:flutter_thermal_printer/utils/printer.dart';
import 'package:intl/intl.dart';
import 'package:pos_offline/core/app_colors.dart';
import 'package:pos_offline/core/database/database_service.dart';
import 'package:pos_offline/core/services/printer_service.dart';
import 'package:pos_offline/core/utils/currency_formatter.dart';

class CartItem {
  final Map<String, dynamic> product;
  int quantity;
  double? customPrice;

  CartItem({required this.product, this.quantity = 1, this.customPrice});

  double get unitPrice {
    if (customPrice != null) return customPrice!;
    
    double price = (product['price'] as num?)?.toDouble() ?? 0.0;
    double wholesalePrice = (product['wholesale_price'] as num?)?.toDouble() ?? 0.0;
    int minQty = (product['min_qty_wholesale'] as num?)?.toInt() ?? 0;

    if (wholesalePrice > 0 && minQty > 0 && quantity >= minQty) {
      return wholesalePrice;
    }
    return price;
  }

  bool get isWholesaleActive {
    double wholesalePrice = (product['wholesale_price'] as num?)?.toDouble() ?? 0.0;
    int minQty = (product['min_qty_wholesale'] as num?)?.toInt() ?? 0;
    
    // Aktif jika harga grosir ada, min qty diset, dan qty di keranjang cukup
    return wholesalePrice > 0 && minQty > 0 && quantity >= minQty;
  }

  double get totalPrice {
    return unitPrice * quantity;
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  String selectedCategory = 'Semua';
  String searchQuery = '';
  List<CartItem> cart = [];
  String paymentMethod = 'Tunai';
  final DatabaseService _dbService = DatabaseService();
  List<Map<String, dynamic>> _allProducts = [];
  List<String> _categories = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    final data = await _dbService.getProducts();
    final catData = await _dbService.getCategories();
    setState(() {
      _allProducts = data;
      _categories = ['Semua', ...catData.map((c) => c['name'].toString())];
      _isLoading = false;
    });
  }

  List<Map<String, dynamic>> get filteredProducts {
    List<Map<String, dynamic>> filtered = _allProducts;
    
    if (selectedCategory != 'Semua') {
      filtered = filtered.where((p) => p['category'] == selectedCategory.toUpperCase()).toList();
    }
    
    if (searchQuery.isNotEmpty) {
      filtered = filtered.where((p) => 
        (p['name'] ?? '').toString().toLowerCase().contains(searchQuery.toLowerCase())
      ).toList();
    }
    
    return filtered;
  }

  void addToCart(Map<String, dynamic> product) {
    if (product['stock'] == 0) return;
    setState(() {
      int index = cart.indexWhere((item) => item.product['id'] == product['id']);
      if (index != -1) {
        cart[index].quantity++;
      } else {
        cart.add(CartItem(product: product));
      }
    });
  }

  void updateQuantity(int index, bool increase) {
    setState(() {
      if (increase) {
        cart[index].quantity++;
      } else {
        if (cart[index].quantity > 1) {
          cart[index].quantity--;
        } else {
          cart.removeAt(index);
        }
      }
    });
  }

  void removeFromCart(int index) {
    setState(() {
      cart.removeAt(index);
    });
  }

  void updateItemPrice(int index, double newPrice) {
    setState(() {
      cart[index].customPrice = newPrice;
    });
  }

  void clearCart() {
    setState(() {
      cart.clear();
    });
  }

  double get subtotal => cart.fold(0, (sum, item) => sum + item.totalPrice);
  double get total => subtotal; // Simplified tax for now

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const _TopBar(),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SearchBar(
                            onChanged: (val) => setState(() => searchQuery = val),
                          ),
                          const SizedBox(height: 16),
                          _CategoryFilters(
                            selected: selectedCategory,
                            categories: _categories,
                            onChanged: (val) => setState(() => selectedCategory = val),
                          ),
                          const SizedBox(height: 16),
                          Expanded(
                            child: _isLoading 
                              ? const Center(child: CircularProgressIndicator())
                              : filteredProducts.isEmpty
                                ? Center(child: Text('Produk tidak ditemukan', style: GoogleFonts.plusJakartaSans(color: Colors.grey)))
                                : GridView.builder(
                                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                                      maxCrossAxisExtent: 220,
                                      mainAxisSpacing: 16,
                                      crossAxisSpacing: 16,
                                      childAspectRatio: 0.72,
                                    ),
                                    itemCount: filteredProducts.length,
                                    itemBuilder: (context, index) {
                                      final product = filteredProducts[index];
                                      final isInCart = cart.any((item) => item.product['id'] == product['id']);
                                      return _ProductCard(
                                        product: product,
                                        isInCart: isInCart,
                                        onAdd: () => addToCart(product),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _CartSidebar(
                    cart: cart,
                    paymentMethod: paymentMethod,
                    onUpdateQuantity: updateQuantity,
                    onRemove: removeFromCart,
              onClear: () => setState(() => cart.clear()),
              onUpdatePrice: updateItemPrice,
              onPaymentMethodChanged: (val) => setState(() => paymentMethod = val),
                    subtotal: subtotal,
                    total: total,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.zap, color: AppColors.primary, size: 24),
          const SizedBox(width: 8),
          Text(
            'SUCCESS POS',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 24),
          OutlinedButton.icon(
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => const _MenuModal(),
              );
            },
            icon: const Icon(LucideIcons.menu, size: 18),
            label: const Text('MENU'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textPrimary,
              side: BorderSide(color: Colors.grey.shade200),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
          const SizedBox(width: 48),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Kasir',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(
                'Minggu, 15 Maret 2026 • 18:55',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(LucideIcons.bell, size: 20, color: AppColors.textPrimary),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Kasir Bertugas',
                style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppColors.textSecondary),
              ),
              Text(
                'name',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(width: 12),
          const CircleAvatar(
            backgroundColor: Color(0xFF6366F1),
            child: Text('KU', style: TextStyle(color: Colors.white, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatefulWidget {
  final Function(String)? onChanged;
  const _SearchBar({this.onChanged});

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        hintText: 'Cari produk...',
        prefixIcon: const Icon(LucideIcons.search, size: 20),
        suffixIcon: _controller.text.isNotEmpty
            ? IconButton(
                icon: Icon(LucideIcons.x, size: 16, color: Colors.grey.shade400),
                onPressed: () {
                  _controller.clear();
                  if (widget.onChanged != null) widget.onChanged!('');
                },
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.primary.withOpacity(0.5)),
        ),
      ),
    );
  }
}

class _CategoryFilters extends StatelessWidget {
  final String selected;
  final List<String> categories;
  final Function(String) onChanged;

  const _CategoryFilters({
    required this.selected, 
    required this.categories,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: categories.map((cat) => Padding(
                padding: const EdgeInsets.only(right: 12),
                child: _buildChip(cat),
              )).toList(),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: const Icon(LucideIcons.listFilter, size: 16),
        ),
      ],
    );
  }

  Widget _buildChip(String label) {
    final isSelected = selected == label;
    return GestureDetector(
      onTap: () => onChanged(label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? AppColors.primary : Colors.grey.shade300),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final bool isInCart;
  final VoidCallback onAdd;

  const _ProductCard({
    required this.product,
    required this.isInCart,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final bool outOfStock = product['stock'] == 0;

    return InkWell(
      onTap: outOfStock ? null : onAdd,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isInCart ? AppColors.primary : Colors.grey.shade100, width: isInCart ? 1.5 : 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: product['imagePath'] != null && !product['imagePath'].startsWith('http')
                  ? Image.file(
                      File(product['imagePath']),
                      width: double.infinity,
                      fit: BoxFit.cover,
                    )
                  : Image.network(
                      product['imagePath'] ?? 'https://img.freepik.com/free-photo/grilled-chicken-legs-with-spices-herbs_2829-19816.jpg',
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product['name'],
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  Text(
                    product['category'],
                    style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: CurrencyFormatter.format(product['price']),
                                  style: GoogleFonts.plusJakartaSans(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                                TextSpan(
                                  text: '/${(product['unit'] ?? 'Pcs').toUpperCase()}',
                                  style: const TextStyle(color: Colors.grey, fontSize: 9),
                                ),
                              ],
                            ),
                          ),
                          if ((product['wholesale_price'] as num?) != null && (product['wholesale_price'] as num)! > 0)
                            Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade50,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'GROSIR MIN. ${product['min_qty_wholesale'] ?? 0}',
                                  style: GoogleFonts.plusJakartaSans(fontSize: 7, fontWeight: FontWeight.bold, color: Colors.orange.shade800),
                                ),
                              ),
                            ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: outOfStock ? Colors.red.shade50 : Colors.green.shade50,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '${product['stock']} STOK',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: outOfStock ? Colors.red : Colors.green,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 32,
                    child: ElevatedButton(
                      onPressed: outOfStock ? null : onAdd,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isInCart ? AppColors.primary : Colors.white,
                        foregroundColor: isInCart ? Colors.white : Colors.blueGrey,
                        elevation: 0,
                        side: BorderSide(color: isInCart ? AppColors.primary : Colors.grey.shade100),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        padding: EdgeInsets.zero,
                      ),
                      child: Text(
                        '+ KERANJANG',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartSidebar extends StatelessWidget {
  final List<CartItem> cart;
  final String paymentMethod;
  final Function(int, bool) onUpdateQuantity;
  final Function(int) onRemove;
  final Function(int, double) onUpdatePrice;
  final VoidCallback onClear;
  final Function(String) onPaymentMethodChanged;
  final double subtotal;
  final double total;

  const _CartSidebar({
    required this.cart,
    required this.paymentMethod,
    required this.onUpdateQuantity,
    required this.onRemove,
    required this.onUpdatePrice,
    required this.onClear,
    required this.onPaymentMethodChanged,
    required this.subtotal,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 360,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(left: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                   Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Keranjang',
                              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 18),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${cart.fold(0, (sum, item) => sum + item.quantity)} Item',
                                style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        if (cart.isNotEmpty)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                              onPressed: onClear,
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(0, 30),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                'Kosongkan Keranjang',
                                style: GoogleFonts.plusJakartaSans(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  if (cart.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(LucideIcons.shoppingCart, size: 64, color: Colors.grey.shade300),
                          const SizedBox(height: 16),
                          Text(
                            'Keranjang kosong',
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade400,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Pilih produk untuk ditambahkan',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              color: Colors.grey.shade400,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: cart.length,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      separatorBuilder: (context, index) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = cart[index];
                        return _CartItemRow(
                          item: item,
                          onIncrease: () => onUpdateQuantity(index, true),
                          onDecrease: () => onUpdateQuantity(index, false),
                          onRemove: () => onRemove(index),
                          onEditPrice: (price) => onUpdatePrice(index, price),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
          if (cart.isNotEmpty)
            _CartFooter(
              subtotal: subtotal,
              total: total,
              paymentMethod: paymentMethod,
              cart: cart,
              onPaymentMethodChanged: onPaymentMethodChanged,
              onCheckoutComplete: onClear,
            ),
        ],
      ),
    );
  }
}

class _CartItemRow extends StatelessWidget {
  final CartItem item;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;
  final VoidCallback onRemove;
  final Function(double) onEditPrice;

  const _CartItemRow({
    required this.item,
    required this.onIncrease,
    required this.onDecrease,
    required this.onRemove,
    required this.onEditPrice,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: item.product['imagePath'] != null && !item.product['imagePath'].startsWith('http')
                ? Image.file(File(item.product['imagePath']), width: 44, height: 44, fit: BoxFit.cover)
                : Image.network(item.product['imagePath'] ?? 'https://img.freepik.com/free-photo/grilled-chicken-legs-with-spices-herbs_2829-19816.jpg', width: 44, height: 44, fit: BoxFit.cover),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Baris 1: Nama, Harga Satuan, Delete
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.product['name'].toUpperCase(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 11, height: 1.2),
                          ),
                          const SizedBox(height: 2),
                          InkWell(
                            onTap: () async {
                              final controller = TextEditingController(text: item.unitPrice.toInt().toString());
                              final result = await showDialog<String>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: Text('Edit Harga Unit', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 16)),
                                  content: TextField(
                                    controller: controller,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      prefixText: 'Rp ',
                                      hintText: 'Masukkan harga baru',
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                  ),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('BATAL')),
                                    ElevatedButton(
                                      onPressed: () => Navigator.pop(context, controller.text),
                                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                                      child: const Text('SIMPAN'),
                                    ),
                                  ],
                                ),
                              );
                              if (result != null && result.isNotEmpty) {
                                final newPrice = double.tryParse(result);
                                if (newPrice != null) {
                                  onEditPrice(newPrice);
                                }
                              }
                            },
                            child: Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  '${CurrencyFormatter.format(item.unitPrice)} /${(item.product['unit'] ?? 'PCS').toUpperCase()}',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 9, 
                                    color: (item.customPrice != null) 
                                        ? Colors.blue 
                                        : (item.isWholesaleActive ? Colors.green : AppColors.primary), 
                                    fontWeight: FontWeight.bold,
                                    decoration: TextDecoration.underline,
                                    decorationStyle: TextDecorationStyle.dashed,
                                  ),
                                ),
                                if (item.customPrice != null)
                                  Container(
                                    margin: const EdgeInsets.only(left: 6),
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEFF6FF), // Blue-50
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      'MANUAL', 
                                      style: GoogleFonts.plusJakartaSans(
                                        color: const Color(0xFF1D4ED8), // Blue-700
                                        fontSize: 7, 
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.5,
                                      )
                                    ),
                                  ),
                                const SizedBox(width: 6),
                                if (item.isWholesaleActive && item.customPrice == null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDCFCE7),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      'GROSIR', 
                                      style: GoogleFonts.plusJakartaSans(
                                        color: const Color(0xFF15803D),
                                        fontSize: 7, 
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.5,
                                      )
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: onRemove,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        child: Icon(LucideIcons.trash2, size: 14, color: Colors.grey.shade300),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Baris 2: Qty & Harga Total (Didekatkan ke kanan)
                Row(
                  children: [
                    const Spacer(),
                    // Total Price for this item
                    Text(
                      CurrencyFormatter.format(item.totalPrice),
                      style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w900, fontSize: 14, color: AppColors.textPrimary),
                    ),
                    const SizedBox(width: 16),
                    // Qty Selector
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _QtyBtn(icon: LucideIcons.minus, onTap: onDecrease),
                        const SizedBox(width: 8),
                        Text('${item.quantity}', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 13)),
                        const SizedBox(width: 8),
                        _QtyBtn(icon: LucideIcons.plus, onTap: onIncrease),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuModal extends StatelessWidget {
  const _MenuModal();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 900),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 30,
              offset: const Offset(0, 15),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(context),
            const Divider(height: 1),
            Flexible(
              child: Container(
                color: const Color(0xFFF8FAFC),
                child: GridView.count(
                  shrinkWrap: true,
                  crossAxisCount: 5,
                  padding: EdgeInsets.zero,
                  children: [
                    _MenuGridItem(
                      icon: LucideIcons.layoutGrid,
                      label: 'Katalog Produk',
                      color: const Color(0xFFF43F5E),
                      onTap: () => Navigator.pop(context),
                    ),
                    _MenuGridItem(
                      icon: LucideIcons.settings2,
                      label: 'Antrean Dapur',
                      color: const Color(0xFFF59E0B),
                      onTap: () {},
                    ),
                    _MenuGridItem(
                      icon: LucideIcons.clock,
                      label: 'Riwayat Transaksi',
                      color: const Color(0xFF10B981),
                      onTap: () {
                        Navigator.pop(context);
                        showDialog(
                          context: context,
                          builder: (context) => const _RiwayatTransaksiModal(),
                        );
                      },
                    ),
                    _MenuGridItem(
                      icon: LucideIcons.layoutDashboard,
                      label: 'Dashboard',
                      color: const Color(0xFF3B82F6),
                      onTap: () {
                        Navigator.pop(context);
                        context.go('/admin');
                      },
                    ),
                    _MenuGridItem(
                      icon: LucideIcons.settings,
                      label: 'Pengaturan Sistem',
                      color: const Color(0xFF64748B),
                      onTap: () {},
                    ),
                    _MenuGridItem(
                      icon: LucideIcons.lifeBuoy,
                      label: 'Pusat Bantuan',
                      color: const Color(0xFF8B5CF6),
                      onTap: () {},
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            _buildFooter(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MENU UTAMA',
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF166534), // Dark Green
                  letterSpacing: 1.5,
                ),
              ),
              Text(
                'AKSES KONFIGURASI & MANAJEMEN SISTEM',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade400,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade100),
            ),
            child: const Icon(LucideIcons.listFilter, size: 16, color: Colors.grey),
          ),
          const SizedBox(width: 16),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                shape: BoxShape.circle,
              ),
              child: const Icon(LucideIcons.x, size: 20, color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: InkWell(
        onTap: () => context.go('/login'),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade100),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(LucideIcons.logOut, size: 20, color: Color(0xFF64748B)),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Keluar Aplikasi',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  Text(
                    'SELESAIKAN SESI BERTUGAS',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade400,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Icon(LucideIcons.chevronRight, size: 20, color: Colors.grey.shade300),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuGridItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _MenuGridItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.grey.shade50, width: 0.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF334155),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'BUKA FITUR',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 8,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade300,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartFooter extends StatelessWidget {
  final double subtotal;
  final double total;
  final String paymentMethod;
  final List<CartItem> cart;
  final Function(String) onPaymentMethodChanged;
  final VoidCallback onCheckoutComplete;

  const _CartFooter({
    required this.subtotal,
    required this.total,
    required this.paymentMethod,
    required this.cart,
    required this.onPaymentMethodChanged,
    required this.onCheckoutComplete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Column(
        children: [
          _PriceRow(label: 'Subtotal', value: subtotal),
          const SizedBox(height: 8),
          const _PriceRow(label: 'Pajak (10%)', value: 0),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 16)),
              Text(CurrencyFormatter.format(total), style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 18, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _PayMethodBtn(label: 'Tunai', isSelected: paymentMethod == 'Tunai', onTap: () => onPaymentMethodChanged('Tunai')),
              const SizedBox(width: 8),
              _PayMethodBtn(label: 'Kartu', isSelected: paymentMethod == 'Kartu', onTap: () => onPaymentMethodChanged('Kartu')),
              const SizedBox(width: 8),
              _PayMethodBtn(label: 'QRIS', isSelected: paymentMethod == 'QRIS', onTap: () => onPaymentMethodChanged('QRIS')),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => _PaymentModal(
                    total: total, 
                    items: cart,
                    onComplete: onCheckoutComplete,
                  ),
                );
              },
              icon: const Icon(LucideIcons.box),
              label: const Text('Bayar Sekarang'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label;
  final double value;
  const _PriceRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 13)),
        Text(CurrencyFormatter.format(value), style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }
}

class _PayMethodBtn extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  const _PayMethodBtn({required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isSelected ? Colors.blue : Colors.transparent),
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.blue : Colors.blueGrey,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _QtyBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, size: 12, color: Colors.white),
      ),
    );
  }
}

class _PaymentModal extends StatefulWidget {
  final double total;
  final List<CartItem> items;
  final VoidCallback onComplete;
  const _PaymentModal({required this.total, required this.items, required this.onComplete});

  @override
  State<_PaymentModal> createState() => _PaymentModalState();
}

class _PaymentModalState extends State<_PaymentModal> {
  String selectedMethod = 'TUNAI';
  double receivedAmount = 0;
  final TextEditingController _customerController = TextEditingController(text: 'Pelanggan Umum');
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    receivedAmount = widget.total;
  }

  @override
  Widget build(BuildContext context) {
    double change = receivedAmount - widget.total;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: 800,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(LucideIcons.wallet, color: AppColors.primary, size: 20),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    'Konfirmasi Pembayaran',
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left Panel
                    Container(
                      width: 200,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border(right: BorderSide(color: Colors.grey.shade100)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'METODE BAYAR',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade400,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _PayMethodTile(
                            icon: LucideIcons.banknote,
                            label: 'TUNAI / CASH',
                            isSelected: selectedMethod == 'TUNAI',
                            onTap: () => setState(() => selectedMethod = 'TUNAI'),
                          ),
                          const SizedBox(height: 12),
                          _PayMethodTile(
                            icon: LucideIcons.creditCard,
                            label: 'KARTU DEBIT/KREDIT',
                            isSelected: selectedMethod == 'KARTU',
                            onTap: () => setState(() => selectedMethod = 'KARTU'),
                          ),
                          const SizedBox(height: 12),
                          _PayMethodTile(
                            icon: LucideIcons.qrCode,
                            label: 'QRIS / E-WALLET',
                            isSelected: selectedMethod == 'QRIS',
                            onTap: () => setState(() => selectedMethod = 'QRIS'),
                          ),
                        ],
                      ),
                    ),
                    // Right Panel
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _PaymentLabel('NAMA PELANGGAN / MEJA'),
                            SizedBox(
                              height: 48,
                              child: TextField(
                                controller: _customerController,
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: const Color(0xFFF8FAFC),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(color: Colors.grey.shade100),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(color: Colors.grey.shade100),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            _PaymentLabel('TOTAL TAGIHAN'),
                            Text(
                              CurrencyFormatter.format(widget.total),
                              style: GoogleFonts.outfit(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _PaymentLabel('INPUT UANG DITERIMA'),
                            Row(
                              children: [
                                Text(
                                  CurrencyFormatter.format(receivedAmount),
                                  style: GoogleFonts.outfit(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 16),
                            Row(
                              children: [
                                _QuickAmount(
                                  label: 'UANG PAS',
                                  isSelected: receivedAmount == widget.total,
                                  onTap: () => setState(() => receivedAmount = widget.total),
                                ),
                                const SizedBox(width: 8),
                                _QuickAmount(
                                  label: '50.000',
                                  isSelected: receivedAmount == 50000,
                                  onTap: () => setState(() => receivedAmount = 50000),
                                ),
                                const SizedBox(width: 8),
                                _QuickAmount(
                                  label: '100.000',
                                  isSelected: receivedAmount == 100000,
                                  onTap: () => setState(() => receivedAmount = 100000),
                                ),
                              ],
                            ),
                            const SizedBox(height: 32),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'KEMBALIAN',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      CurrencyFormatter.format(change < 0 ? 0 : change),
                                      style: GoogleFonts.outfit(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                if (change >= 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade50,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(LucideIcons.check, size: 14, color: Colors.green),
                                        const SizedBox(width: 8),
                                        Text(
                                          'SIAP DIPROSES',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.green,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            // Bottom Buttons
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'BATAL',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 320,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: (change < 0 || _isSaving) ? null : () async {
                        setState(() => _isSaving = true);
                        try {
                          await DatabaseService().insertTransaction({
                            'total_amount': widget.total,
                            'payment_status': 'PAID',
                            'payment_method': selectedMethod,
                            'received_amount': receivedAmount,
                            'change_amount': change,
                            'customer_name': _customerController.text,
                          }, widget.items.map((item) => {
                            'product_id': item.product['id'],
                            'quantity': item.quantity,
                            'price': item.unitPrice,
                            'product_name': item.product['name'],
                          }).toList());

                          if (context.mounted) {
                            Navigator.pop(context);
                            showDialog(
                              context: context,
                              builder: (context) => _SuccessPaymentModal(
                                total: widget.total,
                                received: receivedAmount,
                                change: change,
                                method: selectedMethod,
                                items: widget.items,
                                onComplete: widget.onComplete,
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Gagal menyimpan transaksi: $e')),
                            );
                          }
                        } finally {
                          if (mounted) setState(() => _isSaving = false);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: _isSaving 
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text(
                            'KONFIRMASI PEMBAYARAN',
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuccessPaymentModal extends StatefulWidget {
  final double total;
  final double received;
  final double change;
  final String method;
  final List<CartItem> items;
  final VoidCallback onComplete;

  const _SuccessPaymentModal({
    required this.total,
    required this.received,
    required this.change,
    required this.method,
    required this.items,
    required this.onComplete,
  });

  @override
  State<_SuccessPaymentModal> createState() => _SuccessPaymentModalState();
}

class _SuccessPaymentModalState extends State<_SuccessPaymentModal> {
  final PrinterService _printerService = PrinterService();
  bool _isPrinting = false;

  Future<void> _handlePrint() async {
    setState(() => _isPrinting = true);
    try {
      bool connected = await _printerService.isConnected();
      if (!connected) {
        final Printer? device = await showDialog<Printer>(
          context: context,
          builder: (context) => const _PrinterSelectionDialog(),
        );

        if (device != null) {
          await _printerService.connect(device);
          connected = await _printerService.isConnected();
        }
      }

      if (connected) {
        final itemsToPrint = widget.items.map((item) => {
          'name': item.product['name'],
          'price': (item.product['price'] as num).toDouble(),
          'quantity': item.quantity,
        }).toList();

        await _printerService.printReceipt(
          items: itemsToPrint,
          total: widget.total,
          received: widget.received,
          change: widget.change,
          method: widget.method,
        );
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Struk berhasil dicetak'), backgroundColor: Color(0xFF10B981)),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mencetak: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isPrinting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: 650,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(LucideIcons.wallet, size: 14, color: Colors.orange),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Konfirmasi Pembayaran',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Column(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(
                              color: Color(0xFF10B981),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(LucideIcons.check, color: Colors.white, size: 32),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Pembayaran Sukses',
                            style: GoogleFonts.outfit(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'TRANSAKSI ANDA TELAH TERSIMPAN',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.blueGrey.withOpacity(0.5),
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, indent: 40, endIndent: 40),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(40, 24, 40, 0),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _DetailCol(label: 'ID TRANSAKSI', value: 'INV-${DateFormat('yyyyMMddHHmmss').format(DateTime.now())}'),
                              _DetailCol(label: 'TANGGAL', value: DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now()), align: CrossAxisAlignment.end),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _DetailCol(label: 'KASIR', value: 'Administrator'),
                              _DetailCol(label: 'STATUS', value: 'LUNAS', valueColor: const Color(0xFF10B981), align: CrossAxisAlignment.end),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _DetailCol(label: 'METODE', value: widget.method),
                              _DetailCol(label: 'NO. ANTRIAN', value: '${100 + (DateTime.now().millisecond % 900)}', valueColor: const Color(0xFF10B981), align: CrossAxisAlignment.end),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40),
                      child: Column(
                        children: [
                          _AmountRow(label: 'TOTAL BELANJA', value: CurrencyFormatter.format(widget.total), isBold: true),
                          const SizedBox(height: 12),
                          _AmountRow(label: 'UANG DITERIMA', value: CurrencyFormatter.format(widget.received)),
                          const SizedBox(height: 12),
                          _AmountRow(label: 'KEMBALIAN', value: CurrencyFormatter.format(widget.change), valueColor: const Color(0xFF10B981), isBold: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    Text(
                      'TERIMA KASIH',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Colors.grey.shade300,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  _SuccessBtn(
                    label: 'SIMPAN PDF',
                    icon: LucideIcons.fileDown,
                    onTap: () {},
                  ),
                  const SizedBox(width: 12),
                  _SuccessBtn(
                    label: _isPrinting ? 'MENCETAK...' : 'CETAK STRUK',
                    icon: LucideIcons.printer,
                    onTap: _isPrinting ? null : _handlePrint,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          widget.onComplete();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F172A),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        child: Text(
                          'SELESAI',
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _DetailCol extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final CrossAxisAlignment align;

  const _DetailCol({
    required this.label,
    required this.value,
    this.valueColor,
    this.align = CrossAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 9,
            fontWeight: FontWeight.bold,
            color: Colors.grey.shade400,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _AmountRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool isBold;

  const _AmountRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            color: isBold ? AppColors.textPrimary : Colors.grey.shade500,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _SuccessBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  const _SuccessBtn({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: SizedBox(
        height: 52,
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: 16),
          label: Text(label),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: BorderSide(color: Colors.grey.shade100),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            textStyle: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

class _PayMethodTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PayMethodTile({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? AppColors.primary : Colors.grey.shade100),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? Colors.white : Colors.grey, size: 20),
            const SizedBox(height: 12),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 8,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAmount extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _QuickAmount({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : Colors.blueGrey,
          ),
        ),
      ),
    );
  }
}

class _PaymentLabel extends StatelessWidget {
  final String text;
  const _PaymentLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: Colors.grey.shade400,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _PrinterSelectionDialog extends StatefulWidget {
  const _PrinterSelectionDialog();

  @override
  _PrinterSelectionDialogState createState() => _PrinterSelectionDialogState();
}

class _PrinterSelectionDialogState extends State<_PrinterSelectionDialog> {
  final PrinterService _printerService = PrinterService();
  List<Printer> _devices = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDevices();
  }

  Future<void> _loadDevices() async {
    setState(() => _isLoading = true);
    try {
      await _printerService.startScan();
      _printerService.devicesStream.listen((devices) {
        if (mounted) {
          setState(() {
            _devices = devices.where((d) => d.name != null && d.name!.isNotEmpty).toList();
            _isLoading = false;
          });
        }
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('Pilih Printer Bluetooth', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
      content: _isLoading
          ? const SizedBox(height: 100, child: Center(child: CircularProgressIndicator()))
          : _devices.isEmpty
              ? const Text('Tidak ada perangkat yang terpairing.')
              : SizedBox(
                  width: double.maxFinite,
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _devices.length,
                    itemBuilder: (context, index) {
                      final device = _devices[index];
                      return ListTile(
                        leading: const Icon(LucideIcons.printer),
                        title: Text(device.name ?? 'Unknown Device'),
                        subtitle: Text(device.address ?? ''),
                        onTap: () {
                          _printerService.stopScan();
                          Navigator.pop(context, device);
                        },
                      );
                    },
                  ),
                ),
      actions: [
        TextButton(onPressed: () {
          _printerService.stopScan();
          Navigator.pop(context);
        }, child: const Text('BATAL')),
        TextButton(onPressed: _loadDevices, child: const Text('REFRESH')),
      ],
    );
  }
}
class _RiwayatTransaksiModal extends StatefulWidget {
  const _RiwayatTransaksiModal();

  @override
  State<_RiwayatTransaksiModal> createState() => _RiwayatTransaksiModalState();
}

class _RiwayatTransaksiModalState extends State<_RiwayatTransaksiModal> {
  List<Map<String, dynamic>> _transactions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    setState(() => _isLoading = true);
    final txs = await DatabaseService().getTransactions();
    setState(() {
      _transactions = txs;
      _isLoading = false;
    });
  }

  double get totalOmzet => _transactions.fold(0, (sum, tx) => sum + (tx['total_amount'] as num).toDouble());

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Container(
        width: 1000,
        height: 700,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 40,
              offset: const Offset(0, 20),
            ),
          ],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(LucideIcons.chevronLeft, size: 18, color: Colors.blueGrey),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Text(
                            'RIWAYAT TRANSAKSI',
                            style: GoogleFonts.outfit(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF1E293B),
                            ),
                          ),
                          const SizedBox(width: 12),
                          IconButton(
                            onPressed: _loadTransactions,
                            icon: const Icon(LucideIcons.refreshCcw, size: 16, color: Colors.blueGrey),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                      Text(
                        'ARSIP PENJUALAN SUCCESS',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10, 
                          fontWeight: FontWeight.w800, 
                          color: Colors.grey.shade400, 
                          letterSpacing: 1
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF059669),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'TOTAL TRANSAKSI', 
                              style: GoogleFonts.plusJakartaSans(
                                color: Colors.white.withOpacity(0.7), 
                                fontSize: 8, 
                                fontWeight: FontWeight.bold
                              )
                            ),
                            Text(
                              '${_transactions.length}', 
                              style: GoogleFonts.outfit(
                                color: Colors.white, 
                                fontSize: 18, 
                                fontWeight: FontWeight.w900
                              )
                            ),
                          ],
                        ),
                        Container(
                          width: 1, 
                          height: 24, 
                          color: Colors.white.withOpacity(0.2), 
                          margin: const EdgeInsets.symmetric(horizontal: 12)
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'TOTAL OMZET', 
                              style: GoogleFonts.plusJakartaSans(
                                color: Colors.white.withOpacity(0.7), 
                                fontSize: 8, 
                                fontWeight: FontWeight.bold
                              )
                            ),
                            Text(
                              CurrencyFormatter.format(totalOmzet), 
                              style: GoogleFonts.outfit(
                                color: Colors.white, 
                                fontSize: 18, 
                                fontWeight: FontWeight.w900
                              )
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        const Icon(LucideIcons.wallet, color: Colors.white, size: 20),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _transactions.isEmpty
                      ? Center(child: Text('Belum ada transaksi', style: GoogleFonts.plusJakartaSans(color: Colors.grey)))
                      : ListView.separated(
                          padding: const EdgeInsets.all(20),
                          itemCount: _transactions.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final tx = _transactions[index];
                            return _TransactionCard(tx: tx);
                          },
                        ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'LIVE SYNC ACTIVE', 
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10, 
                      fontWeight: FontWeight.bold, 
                      color: Colors.grey
                    )
                  ),
                  const Spacer(),
                  Text(
                    '${_transactions.length < 10 ? _transactions.length : 10} DARI ${_transactions.length} TRANSAKSI', 
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10, 
                      fontWeight: FontWeight.bold, 
                      color: Colors.grey
                    )
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  final Map<String, dynamic> tx;
  const _TransactionCard({required this.tx});

  @override
  Widget build(BuildContext context) {
    final List items = tx['items'] ?? [];
    final String dateStr = DateFormat('dd MMM yyyy, HH.mm').format(DateTime.parse(tx['created_at']));
    final String invNo = 'INV-${DateFormat('yyyyMMdd').format(DateTime.parse(tx['created_at']))}${tx['id'].toString().padLeft(4, '0')}';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC), 
                  borderRadius: BorderRadius.circular(12)
                ),
                child: const Icon(LucideIcons.fileText, size: 20, color: Colors.blueGrey),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(invNo, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 14)),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF), 
                            borderRadius: BorderRadius.circular(4)
                          ),
                          child: Text(
                            'PAID', 
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 8, 
                              fontWeight: FontWeight.w900, 
                              color: const Color(0xFF3B82F6)
                            )
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$dateStr \u2022 ${tx['customer_name'] ?? 'Pelanggan'}', 
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10, 
                        color: Colors.grey.shade400, 
                        fontWeight: FontWeight.bold
                      )
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'TOTAL', 
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 8, 
                      color: Colors.grey.shade400, 
                      fontWeight: FontWeight.bold
                    )
                  ),
                  Text(
                    CurrencyFormatter.format(tx['total_amount']), 
                    style: GoogleFonts.outfit(
                      fontSize: 18, 
                      fontWeight: FontWeight.w900, 
                      color: const Color(0xFF1E293B)
                    )
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ITEM DETAIL', 
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 8, 
                        color: Colors.grey.shade400, 
                        fontWeight: FontWeight.bold, 
                        letterSpacing: 1
                      )
                    ),
                    const SizedBox(height: 12),
                    ...items.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Text(
                            '${item['quantity']}x \u2022 ', 
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11, 
                              fontWeight: FontWeight.bold, 
                              color: Colors.blueGrey
                            )
                          ),
                          Text(
                            item['product_name'] ?? 'Produk', 
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11, 
                              fontWeight: FontWeight.bold
                            )
                          ),
                          const Spacer(),
                          Text(
                            CurrencyFormatter.format(item['price'] * item['quantity']), 
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11, 
                              fontWeight: FontWeight.bold
                            )
                          ),
                        ],
                      ),
                    )),
                  ],
                ),
              ),
              const SizedBox(width: 40),
              Expanded(
                flex: 2,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC), 
                    borderRadius: BorderRadius.circular(16)
                  ),
                  child: Column(
                    children: [
                      _CompactDetailRow(label: 'METODE', value: tx['payment_method'] ?? 'CASH', isTag: true),
                      const Divider(height: 16),
                      _CompactDetailRow(label: 'DITERIMA', value: CurrencyFormatter.format(tx['received_amount'] ?? 0)),
                      const SizedBox(height: 8),
                      _CompactDetailRow(label: 'KEMBALI', value: CurrencyFormatter.format(tx['change_amount'] ?? 0), valueColor: const Color(0xFF10B981)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompactDetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool isTag;

  const _CompactDetailRow({
    required this.label, 
    required this.value, 
    this.valueColor, 
    this.isTag = false
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label, 
          style: GoogleFonts.plusJakartaSans(
            fontSize: 9, 
            color: Colors.grey.shade400, 
            fontWeight: FontWeight.bold
          )
        ),
        isTag
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Text(
                value.toUpperCase(), 
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 8, 
                  fontWeight: FontWeight.w900, 
                  color: Colors.blueGrey
                )
              ),
            )
          : Text(
              value, 
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11, 
                fontWeight: FontWeight.w800, 
                color: valueColor ?? const Color(0xFF1E293B)
              )
            ),
      ],
    );
  }
}
