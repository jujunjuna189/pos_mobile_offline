import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:pos_offline/core/app_colors.dart';
import 'package:pos_offline/core/database/database_service.dart';
import 'package:pos_offline/core/utils/currency_formatter.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  String selectedMenu = 'Overview';
  String? activeSubMenu;
  bool isProdukExpanded = true;
  bool isLaporanExpanded = true;
  bool isPenggunaExpanded = true;
  String qrMode = 'Data Meja'; // 'Data Meja', 'Batch', 'Nomor Meja'

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), // Light background for content
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Sidebar - Fixed width and background
            _AdminSidebar(
              selected: selectedMenu,
              activeSubMenu: activeSubMenu,
              isProdukExpanded: isProdukExpanded,
              isLaporanExpanded: isLaporanExpanded,
              isPenggunaExpanded: isPenggunaExpanded,
              onExpandProduk: () => setState(() => isProdukExpanded = !isProdukExpanded),
              onExpandLaporan: () => setState(() => isLaporanExpanded = !isLaporanExpanded),
              onExpandPengguna: () => setState(() => isPenggunaExpanded = !isPenggunaExpanded),
              onChanged: (menu, sub) {
                setState(() {
                  selectedMenu = menu;
                  activeSubMenu = sub;
                });
              },
            ),
            
            // Main Content
            Expanded(
              child: Container(
                alignment: Alignment.topLeft,
                color: const Color(0xFFF1F5F9),
                child: _buildMainContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainContent() {
    if (selectedMenu == 'Produk') {
      if (activeSubMenu == 'Daftar Produk') return const _ProductListView();
      if (activeSubMenu == 'Kategori') return const _CategoryListView();
      if (activeSubMenu == 'Satuan') return const _UnitListView();
    }
    
    if (selectedMenu == 'Generator QR') {
      return _QRGeneratorView(
        mode: qrMode,
        onModeChanged: (val) => setState(() => qrMode = val),
      );
    }
    
    if (selectedMenu == 'Laporan') {
       if (activeSubMenu == 'Laporan Produk') return const _ProductReportView();
       if (activeSubMenu == 'Laporan Transaksi') return const _TransactionReportView();
    }
    
    if (selectedMenu == 'Pengguna') {
      if (activeSubMenu == 'Daftar Pengguna') return const _UserListView();
    }
    
    // Default Overview
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _AdminHeader(title: 'Overview', subtitle: 'Ringkasan performa toko Anda'),
          const SizedBox(height: 16),
          const _StatsGrid(),
          const SizedBox(height: 20),
          const _TopProductsTable(),
        ],
      ),
    );
  }
}

class _AdminSidebar extends StatelessWidget {
  final String selected;
  final String? activeSubMenu;
  final bool isProdukExpanded;
  final bool isLaporanExpanded;
  final bool isPenggunaExpanded;
  final VoidCallback onExpandProduk;
  final VoidCallback onExpandLaporan;
  final VoidCallback onExpandPengguna;
  final Function(String, String?) onChanged;

  const _AdminSidebar({
    required this.selected,
    this.activeSubMenu,
    required this.isProdukExpanded,
    required this.isLaporanExpanded,
    required this.isPenggunaExpanded,
    required this.onExpandProduk,
    required this.onExpandLaporan,
    required this.onExpandPengguna,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Colors.grey.shade200, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header (Fixed)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: InkWell(
                  onTap: () => context.go('/dashboard'),
                  child: Row(
                    children: [
                      const Icon(LucideIcons.arrowLeft, size: 16, color: Colors.blueGrey),
                      const SizedBox(width: 8),
                      Text(
                        'Kembali ke Menu',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.blueGrey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DASHBOARD',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        color: Colors.grey.shade400,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      'SUCCESS POS',
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
            ],
          ),
          
          // Scrollable Menu Items
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  _SidebarItem(
                    icon: LucideIcons.layoutDashboard,
                    label: 'Overview',
                    isSelected: selected == 'Overview',
                    onTap: () => onChanged('Overview', null),
                  ),
                  _SidebarItem(
                    icon: LucideIcons.package,
                    label: 'Produk',
                    isSelected: selected == 'Produk',
                    hasSubmenu: true,
                    isExpanded: isProdukExpanded,
                    onTap: onExpandProduk,
                  ),
                  if (isProdukExpanded) ...[
                    _SubSidebarItem(
                      label: 'Daftar Produk',
                      isSelected: selected == 'Produk' && activeSubMenu == 'Daftar Produk',
                      onTap: () => onChanged('Produk', 'Daftar Produk'),
                    ),
                    _SubSidebarItem(
                      label: 'Kategori',
                      isSelected: selected == 'Produk' && activeSubMenu == 'Kategori',
                      onTap: () => onChanged('Produk', 'Kategori'),
                    ),
                    _SubSidebarItem(
                      label: 'Satuan',
                      isSelected: selected == 'Produk' && activeSubMenu == 'Satuan',
                      onTap: () => onChanged('Produk', 'Satuan'),
                    ),
                  ],
                  _SidebarItem(
                    icon: LucideIcons.qrCode,
                    label: 'Generator QR',
                    isSelected: selected == 'Generator QR',
                    onTap: () => onChanged('Generator QR', null),
                  ),
                  _SidebarItem(
                    icon: LucideIcons.fileText,
                    label: 'Laporan',
                    isSelected: selected == 'Laporan',
                    hasSubmenu: true,
                    isExpanded: isLaporanExpanded,
                    onTap: onExpandLaporan,
                  ),
                  if (isLaporanExpanded) ...[
                    _SubSidebarItem(
                      label: 'Laporan Produk',
                      isSelected: selected == 'Laporan' && activeSubMenu == 'Laporan Produk',
                      onTap: () => onChanged('Laporan', 'Laporan Produk'),
                    ),
                    _SubSidebarItem(
                      label: 'Laporan Transaksi',
                      isSelected: selected == 'Laporan' && activeSubMenu == 'Laporan Transaksi',
                      onTap: () => onChanged('Laporan', 'Laporan Transaksi'),
                    ),
                  ],
                  _SidebarItem(
                    icon: LucideIcons.users,
                    label: 'Pengguna',
                    isSelected: selected == 'Pengguna',
                    hasSubmenu: true,
                    isExpanded: isPenggunaExpanded,
                    onTap: onExpandPengguna,
                  ),
                  if (isPenggunaExpanded) ...[
                    _SubSidebarItem(
                      label: 'Daftar Pengguna',
                      isSelected: selected == 'Pengguna' && activeSubMenu == 'Daftar Pengguna',
                      onTap: () => onChanged('Pengguna', 'Daftar Pengguna'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          
          // Footer (Fixed)
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Text(
              'POS SYSTEM V1.0',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: Colors.grey.shade400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final bool hasSubmenu;
  final bool isExpanded;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    this.hasSubmenu = false,
    this.isExpanded = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected && !hasSubmenu ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected && !hasSubmenu ? Colors.white : Colors.blueGrey,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected && !hasSubmenu ? Colors.white : Colors.blueGrey,
                  ),
                ),
              ),
              if (hasSubmenu)
                Icon(
                  isExpanded ? LucideIcons.chevronDown : LucideIcons.chevronRight,
                  size: 14,
                  color: isSelected ? AppColors.primary : Colors.blueGrey,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubSidebarItem extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SubSidebarItem({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 40, right: 12, top: 1, bottom: 1),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            boxShadow: isSelected ? [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.3),
                blurRadius: 6,
                offset: const Offset(0, 2),
              )
            ] : [],
          ),
          child: Row(
            children: [
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? Colors.white : Colors.blueGrey.shade600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget>? actions;

  const _AdminHeader({required this.title, required this.subtitle, this.actions});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.outfit(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: Colors.blueGrey.shade400,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        if (actions != null) Row(children: actions!),
      ],
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _StatCard(icon: LucideIcons.package, label: 'TOTAL PRODUK', value: '0', color: Colors.purple)),
        const SizedBox(width: 20),
        Expanded(child: _StatCard(icon: LucideIcons.clipboardList, label: 'TRANSAKSI', value: '38', color: Colors.blue)),
        const SizedBox(width: 20),
        Expanded(child: _StatCard(icon: LucideIcons.dollarSign, label: 'TOTAL PENDAPATAN', value: CurrencyFormatter.format(198300), color: Colors.green)),
        const SizedBox(width: 20),
        Expanded(child: _StatCard(icon: LucideIcons.triangleAlert, label: 'STOK MENIPIS', value: '0', color: Colors.orange)),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    color: Colors.grey.shade400,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TopProductsTable extends StatelessWidget {
  const _TopProductsTable();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'PRODUK TERLARIS',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'TOP 5',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                      color: Colors.blueGrey,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          const _TableHeaderSimple(),
          _TableRowSimple(name: 'Ayam Bakar', category: 'MAKANAN', sold: '54 Pcs', price: CurrencyFormatter.format(213), soldColor: Colors.green),
          _TableRowSimple(name: 'Gula Pasir', category: '-', sold: '27', price: CurrencyFormatter.format(0), soldColor: Colors.blue),
          _TableRowSimple(name: 'Testing', category: 'BAJU', sold: '24 PCS', price: CurrencyFormatter.format(4000), soldColor: Colors.green),
          _TableRowSimple(name: 'Cheese Cake', category: 'MAKANAN', sold: '14 Pcs', price: CurrencyFormatter.format(4000), soldColor: Colors.green),
          _TableRowSimple(name: 'Kentang Goreng', category: 'MINUMAN', sold: '14 Pcs', price: CurrencyFormatter.format(234), soldColor: Colors.green),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _TableHeaderSimple extends StatelessWidget {
  const _TableHeaderSimple();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Expanded(flex: 3, child: _HeaderTitle('NAMA PRODUK')),
          Expanded(flex: 2, child: _HeaderTitle('KATEGORI')),
          Expanded(flex: 2, child: _HeaderTitle('TERJUAL')),
          Expanded(flex: 2, child: _HeaderTitle('HARGA ECER', align: TextAlign.right)),
        ],
      ),
    );
  }

  Widget _HeaderTitle(String title, {TextAlign align = TextAlign.left}) {
    return Text(
      title,
      textAlign: align,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 8,
        fontWeight: FontWeight.w800,
        color: Colors.grey.shade400,
        letterSpacing: 0.5,
      ),
    );
  }
}

class _TableRowSimple extends StatelessWidget {
  final String name;
  final String category;
  final String sold;
  final String price;
  final Color soldColor;

  const _TableRowSimple({
    required this.name,
    required this.category,
    required this.sold,
    required this.price,
    required this.soldColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              name,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: category == '-' 
              ? Container() 
              : Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.blueGrey.shade50,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        category,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          color: Colors.blueGrey,
                        ),
                      ),
                    ),
                  ],
                ),
          ),
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: soldColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    sold,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: soldColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              price,
              textAlign: TextAlign.right,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- Product List View ---

class _ProductListView extends StatefulWidget {
  const _ProductListView();

  @override
  State<_ProductListView> createState() => _ProductListViewState();
}

class _ProductListViewState extends State<_ProductListView> {
  final DatabaseService _dbService = DatabaseService();
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _products = [];
  String _searchQuery = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _filteredProducts {
    if (_searchQuery.isEmpty) return _products;
    return _products.where((p) =>
      (p['name'] ?? '').toString().toLowerCase().contains(_searchQuery.toLowerCase()) ||
      (p['category'] ?? '').toString().toLowerCase().contains(_searchQuery.toLowerCase())
    ).toList();
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    final data = await _dbService.getProducts();
    setState(() {
      _products = data;
      _isLoading = false;
    });
  }

  Future<void> _deleteProduct(int id) async {
    await _dbService.deleteProduct(id);
    _loadProducts();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AdminHeader(
            title: 'Daftar Produk',
            subtitle: '${_filteredProducts.length} dari ${_products.length} produk',
            actions: [
              SizedBox(
                height: 40,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final result = await showDialog(
                      context: context,
                      builder: (context) => const _ProductModal(),
                    );
                    if (result == true) _loadProducts();
                  },
                  icon: const Icon(LucideIcons.plus, size: 14),
                  label: Text('Tambah Produk', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 15,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 180,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade100),
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (val) => setState(() => _searchQuery = val),
                          style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.textPrimary),
                          decoration: InputDecoration(
                            hintText: 'Cari produk...',
                            hintStyle: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey),
                            prefixIcon: const Icon(LucideIcons.search, size: 14, color: Colors.grey),
                            prefixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    padding: EdgeInsets.zero,
                                    icon: Icon(LucideIcons.x, size: 13, color: Colors.grey.shade400),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                  )
                                : null,
                            isDense: true,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 9, horizontal: 0),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                const Divider(height: 1),
                const _ProductTableHeader(),
                
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.all(40.0),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_products.isEmpty)
                   Padding(
                    padding: const EdgeInsets.all(40.0),
                    child: Center(child: Text('Belum ada produk', style: GoogleFonts.plusJakartaSans(color: Colors.grey))),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _filteredProducts.length,
                    itemBuilder: (context, index) {
                      final product = _filteredProducts[index];
                      return _ProductTableRow(
                        id: product['id'],
                        index: index + 1,
                        image: product['imagePath'] ?? 'https://img.freepik.com/free-photo/grilled-chicken-legs-with-spices-herbs_2829-19816.jpg',
                        name: product['name'] ?? '',
                        category: product['category'] ?? '-',
                        unit: product['unit'] ?? 'Pcs',
                        retailPrice: CurrencyFormatter.format(product['price']),
                        wholesalePrice: (product['wholesale_price'] != null && product['wholesale_price'] != 0)
                            ? CurrencyFormatter.format(product['wholesale_price'])
                            : '-',
                        rawPrice: (product['price'] as num?)?.toDouble() ?? 0.0,
                        rawWholesalePrice: (product['wholesale_price'] as num?)?.toDouble() ?? 0.0,
                        stock: product['stock'] ?? 0,
                        minStock: product['min_qty_wholesale'] ?? 0,
                        status: (product['stock'] ?? 0) == 0 ? 'HABIS' : 'AMAN',
                        statusColor: (product['stock'] ?? 0) == 0 ? Colors.red : Colors.green,
                        onDelete: () => _deleteProduct(product['id']),
                        onEdit: () => _loadProducts(),
                      );
                    },
                  ),
                   const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductTableHeader extends StatelessWidget {
  const _ProductTableHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      color: Colors.grey.shade50.withOpacity(0.5),
      child: Row(
        children: [
          _HeaderCell('#', flex: 1),
          _HeaderCell('PRODUK', flex: 4),
          _HeaderCell('KATEGORI', flex: 2),
          _HeaderCell('SATUAN', flex: 2),
          _HeaderCell('HARGA ECER', flex: 2, align: TextAlign.right),
          _HeaderCell('HARGA GROSIR', flex: 2, align: TextAlign.right),
          _HeaderCell('STOK', flex: 1, align: TextAlign.center),
          _HeaderCell('STATUS', flex: 2, align: TextAlign.center),
          const SizedBox(width: 48), // Space for action menu
        ],
      ),
    );
  }

  Widget _HeaderCell(String title, {int flex = 1, TextAlign align = TextAlign.left}) {
    return Expanded(
      flex: flex,
      child: Text(
        title,
        textAlign: align,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: Colors.grey.shade400,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _ProductTableRow extends StatelessWidget {
  final int id;
  final int index;
  final String image;
  final String name;
  final String category;
  final String unit;
  final String retailPrice;
  final String wholesalePrice;
  final double rawPrice;
  final double rawWholesalePrice;
  final int stock;
  final int minStock;
  final String status;
  final Color statusColor;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;

  const _ProductTableRow({
    required this.id,
    required this.index,
    required this.image,
    required this.name,
    required this.category,
    required this.unit,
    required this.retailPrice,
    required this.wholesalePrice,
    required this.rawPrice,
    required this.rawWholesalePrice,
    required this.stock,
    required this.minStock,
    required this.status,
    required this.statusColor,
    this.onDelete,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade50)),
      ),
      child: Row(
        children: [
          Expanded(flex: 1, child: Text('$index', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.blueGrey))),
          Expanded(
            flex: 4,
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: image.startsWith('http')
                      ? Image.network(image, width: 28, height: 28, fit: BoxFit.cover)
                      : Image.file(File(image), width: 28, height: 28, fit: BoxFit.cover),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    name,
                    style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(color: Colors.blueGrey.shade50, borderRadius: BorderRadius.circular(4)),
                  child: Text(category, style: GoogleFonts.plusJakartaSans(fontSize: 8, fontWeight: FontWeight.w800, color: Colors.blueGrey)),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(unit, style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.blueGrey)),
          ),
          Expanded(
            flex: 2,
            child: Text(retailPrice, textAlign: TextAlign.right, style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          ),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(wholesalePrice, textAlign: TextAlign.right, style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.blueGrey)),
                if (wholesalePrice != '-')
                  Text('Min. $minStock $unit', style: GoogleFonts.plusJakartaSans(fontSize: 8, color: Colors.grey, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Expanded(
            flex: 1,
            child: Text('$stock', textAlign: TextAlign.center, style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          ),
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                  child: Text(status, style: GoogleFonts.plusJakartaSans(fontSize: 8, fontWeight: FontWeight.w800, color: statusColor)),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 48,
            child: PopupMenuButton<String>(
              icon: const Icon(LucideIcons.ellipsisVertical, size: 14, color: Colors.blueGrey),
              padding: EdgeInsets.zero,
              position: PopupMenuPosition.under,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onSelected: (value) async {
                if (value == 'edit') {
                  final result = await showDialog(
                    context: context,
                    builder: (context) => _ProductModal(
                      isEdit: true, 
                      initialName: name,
                      productId: id,
                      initialPrice: rawPrice,
                      initialWholesalePrice: rawWholesalePrice,
                      initialMinQtyWholesale: minStock,
                      initialStock: stock,
                      initialCategory: category,
                      initialUnit: unit,
                      imagePath: image,
                    ),
                  );
                  if (result == true) onEdit?.call();
                } else if (value == 'delete') {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      title: Text('Hapus Produk?', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
                      content: Text('Apakah Anda yakin ingin menghapus produk "$name"? Data yang dihapus tidak dapat dikembalikan.', style: GoogleFonts.plusJakartaSans(fontSize: 13)),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text('BATAL', style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontWeight: FontWeight.bold)),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                            onDelete?.call();
                          },
                          child: Text('HAPUS', style: GoogleFonts.plusJakartaSans(color: Colors.red, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  );
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      const Icon(LucideIcons.pencil, size: 14, color: Colors.blueGrey),
                      const SizedBox(width: 10),
                      Text('Edit', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      const Icon(LucideIcons.trash2, size: 14, color: Colors.red),
                      const SizedBox(width: 10),
                      Text('Hapus', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- Category View ---

class _CategoryListView extends StatefulWidget {
  const _CategoryListView();

  @override
  State<_CategoryListView> createState() => _CategoryListViewState();
}

class _CategoryListViewState extends State<_CategoryListView> {
  final DatabaseService _dbService = DatabaseService();
  final TextEditingController _categoryController = TextEditingController();
  List<Map<String, dynamic>> _categories = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoading = true);
    final data = await _dbService.getCategories();
    setState(() {
      _categories = data;
      _isLoading = false;
    });
  }

  Future<void> _addCategory() async {
    if (_categoryController.text.trim().isEmpty) return;
    await _dbService.insertCategory(_categoryController.text.trim());
    _categoryController.clear();
    _loadCategories();
  }

  Future<void> _deleteCategory(int id) async {
    await _dbService.deleteCategory(id);
    _loadCategories();
  }

  Future<void> _editCategory(int id, String currentName) async {
    final controller = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit Kategori', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Nama kategori'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('BATAL')),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isNotEmpty) {
                await _dbService.updateCategory(id, controller.text.trim());
                if (mounted) Navigator.pop(context);
                _loadCategories();
              }
            },
            child: const Text('SIMPAN'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AdminHeader(
            title: 'Kategori',
            subtitle: '${_categories.length} kategori terdaftar',
          ),
          const SizedBox(height: 20),
          
          // Form Tambah Kategori
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TAMBAH KATEGORI',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Colors.grey.shade400,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade100),
                        ),
                        child: TextField(
                          controller: _categoryController,
                          decoration: InputDecoration(
                            hintText: 'Nama kategori baru...',
                            hintStyle: GoogleFonts.plusJakartaSans(fontSize: 13, color: Colors.grey.shade300),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _addCategory,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(
                          'Tambah',
                          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 20),
          
          // List Kategori
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: _isLoading 
              ? const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
              : _categories.isEmpty 
                  ? const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('Belum ada kategori')))
                  : ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _categories.length,
                      separatorBuilder: (context, index) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final cat = _categories[index];
                        return _buildSimpleRow(
                          index + 1, 
                          LucideIcons.tag, 
                          cat['name'],
                          onDelete: () => _deleteCategory(cat['id']),
                          onEdit: () => _editCategory(cat['id'], cat['name']),
                        );
                      },
                    ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimpleRow(int index, IconData icon, String name, {VoidCallback? onDelete, VoidCallback? onEdit}) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          SizedBox(width: 32, child: Text('$index', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey))),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, size: 16, color: AppColors.primary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              name,
              style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
          ),
          IconButton(
            icon: const Icon(LucideIcons.pencil, size: 16, color: Colors.blueGrey),
            onPressed: onEdit,
          ),
          IconButton(
            icon: const Icon(LucideIcons.trash2, size: 16, color: Colors.redAccent),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Hapus Kategori?'),
                  content: Text('Anda yakin ingin menghapus kategori "$name"?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('BATAL')),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        if (onDelete != null) onDelete();
                      }, 
                      child: const Text('HAPUS', style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// --- Unit View ---

class _UnitListView extends StatefulWidget {
  const _UnitListView();

  @override
  State<_UnitListView> createState() => _UnitListViewState();
}

class _UnitListViewState extends State<_UnitListView> {
  final DatabaseService _dbService = DatabaseService();
  final TextEditingController _unitController = TextEditingController();
  List<Map<String, dynamic>> _units = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUnits();
  }

  Future<void> _loadUnits() async {
    setState(() => _isLoading = true);
    final data = await _dbService.getUnits();
    setState(() {
      _units = data;
      _isLoading = false;
    });
  }

  Future<void> _addUnit() async {
    if (_unitController.text.trim().isEmpty) return;
    await _dbService.insertUnit(_unitController.text.trim());
    _unitController.clear();
    _loadUnits();
  }

  Future<void> _deleteUnit(int id) async {
    await _dbService.deleteUnit(id);
    _loadUnits();
  }

  Future<void> _editUnit(int id, String currentName) async {
    final controller = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit Satuan', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Nama satuan'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('BATAL')),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isNotEmpty) {
                await _dbService.updateUnit(id, controller.text.trim());
                if (mounted) Navigator.pop(context);
                _loadUnits();
              }
            },
            child: const Text('SIMPAN'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AdminHeader(
            title: 'Satuan',
            subtitle: '${_units.length} satuan terdaftar',
          ),
          const SizedBox(height: 20),
          
          // Form Tambah Satuan
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TAMBAH SATUAN',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Colors.grey.shade400,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade100),
                        ),
                        child: TextField(
                          controller: _unitController,
                          decoration: InputDecoration(
                            hintText: 'Nama satuan baru (pcs, kg, liter...)',
                            hintStyle: GoogleFonts.plusJakartaSans(fontSize: 13, color: Colors.grey.shade300),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _addUnit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(
                          'Tambah',
                          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 20),
          
          // List Satuan
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: _isLoading 
              ? const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
              : _units.isEmpty 
                  ? const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('Belum ada satuan')))
                  : ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _units.length,
                      separatorBuilder: (context, index) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final u = _units[index];
                        return _buildSimpleRow(
                          index + 1, 
                          LucideIcons.scale, 
                          u['name'],
                          onDelete: () => _deleteUnit(u['id']),
                          onEdit: () => _editUnit(u['id'], u['name']),
                        );
                      },
                    ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimpleRow(int index, IconData icon, String name, {VoidCallback? onDelete, VoidCallback? onEdit}) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          SizedBox(width: 32, child: Text('$index', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey))),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, size: 16, color: const Color(0xFF10B981)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              name,
              style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
          ),
          IconButton(
            icon: const Icon(LucideIcons.pencil, size: 16, color: Colors.blueGrey),
            onPressed: onEdit,
          ),
          IconButton(
            icon: const Icon(LucideIcons.trash2, size: 16, color: Colors.redAccent),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Hapus Satuan?'),
                  content: Text('Anda yakin ingin menghapus satuan "$name"?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('BATAL')),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        if (onDelete != null) onDelete();
                      }, 
                      child: const Text('HAPUS', style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// --- Product Modal ---

class _ProductModal extends StatefulWidget {
  final bool isEdit;
  final String? initialName;
  final int? productId;
  final double? initialPrice;
  final double? initialWholesalePrice;
  final int? initialMinQtyWholesale;
  final int? initialStock;
  final String? initialCategory;
  final String? initialUnit;
  final String? imagePath;

  const _ProductModal({
    this.isEdit = false, 
    this.initialName,
    this.productId,
    this.initialPrice,
    this.initialWholesalePrice,
    this.initialMinQtyWholesale,
    this.initialStock,
    this.initialCategory,
    this.initialUnit,
    this.imagePath,
  });

  @override
  State<_ProductModal> createState() => _ProductModalState();
}

class _ProductModalState extends State<_ProductModal> {
  late TextEditingController nameController;
  late TextEditingController priceController;
  late TextEditingController wholesalePriceController;
  late TextEditingController stockController;
  late TextEditingController minStockController;
  String selectedCategory = '';
  String selectedUnit = '';
  List<String> categories = [];
  List<String> units = [];
  String? localImagePath;
  final DatabaseService _dbService = DatabaseService();
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.initialName);
    priceController = TextEditingController(text: widget.initialPrice?.toInt().toString() ?? '');
    wholesalePriceController = TextEditingController(text: widget.initialWholesalePrice?.toInt().toString() ?? ''); 
    stockController = TextEditingController(text: widget.initialStock?.toString() ?? '');
    minStockController = TextEditingController(text: widget.initialMinQtyWholesale?.toString() ?? '');
    localImagePath = widget.imagePath;
    _loadOptions();
  }

  Future<void> _loadOptions() async {
    final catData = await _dbService.getCategories();
    final unitData = await _dbService.getUnits();
    
    final catList = catData.map((e) => e['name'].toString()).toList();
    final unitList = unitData.map((e) => e['name'].toString()).toList();

    setState(() {
      categories = catList;
      units = unitList;

      if (widget.initialCategory != null && catList.contains(widget.initialCategory!.toUpperCase())) {
        selectedCategory = widget.initialCategory!.toUpperCase();
      } else if (catList.isNotEmpty) {
        selectedCategory = catList.first;
      }

      if (widget.initialUnit != null && unitList.contains(widget.initialUnit)) {
        selectedUnit = widget.initialUnit!;
      } else if (unitList.isNotEmpty) {
        selectedUnit = unitList.first;
      }
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? image = await _picker.pickImage(source: source);
    if (image != null) {
      setState(() {
        localImagePath = image.path;
      });
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    priceController.dispose();
    wholesalePriceController.dispose();
    stockController.dispose();
    minStockController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final name = nameController.text.trim();
    if (name.isEmpty) return;

    final priceStr = priceController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final wholesalePriceStr = wholesalePriceController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final stockStr = stockController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final minQtyStr = minStockController.text.replaceAll(RegExp(r'[^0-9]'), '');

    final Map<String, dynamic> product = {
      'name': name,
      'price': double.tryParse(priceStr) ?? 0.0,
      'wholesale_price': double.tryParse(wholesalePriceStr) ?? 0.0,
      'stock': int.tryParse(stockStr) ?? 0,
      'min_qty_wholesale': int.tryParse(minQtyStr) ?? 0,
      'category': selectedCategory,
      'unit': selectedUnit,
      'imagePath': localImagePath ?? 'https://img.freepik.com/free-photo/grilled-chicken-legs-with-spices-herbs_2829-19816.jpg',
    };

    if (widget.isEdit && widget.productId != null) {
      await _dbService.updateProduct(widget.productId!, product);
    } else {
      await _dbService.insertProduct(product);
    }

    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: 500,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.isEdit ? 'Edit Produk' : 'Tambah Produk',
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(color: const Color(0xFFF1F5F9), shape: BoxShape.circle),
                      child: const Icon(LucideIcons.x, size: 16, color: Colors.blueGrey),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            
            // Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFieldLabel('FOTO PRODUK'),
                    Center(
                      child: GestureDetector(
                        onTap: () {
                          showModalBottomSheet(
                            context: context,
                            builder: (context) => SafeArea(
                              child: Wrap(
                                children: [
                                  ListTile(
                                    leading: const Icon(LucideIcons.image),
                                    title: const Text('Galeri'),
                                    onTap: () {
                                      Navigator.pop(context);
                                      _pickImage(ImageSource.gallery);
                                    },
                                  ),
                                  ListTile(
                                    leading: const Icon(LucideIcons.camera),
                                    title: const Text('Kamera'),
                                    onTap: () {
                                      Navigator.pop(context);
                                      _pickImage(ImageSource.camera);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade100),
                          ),
                          child: localImagePath != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: localImagePath!.startsWith('http')
                                      ? Image.network(localImagePath!, fit: BoxFit.cover)
                                      : Image.file(File(localImagePath!), fit: BoxFit.cover),
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(LucideIcons.camera, color: Colors.grey.shade400, size: 32),
                                    const SizedBox(height: 8),
                                    Text('Upload', style: GoogleFonts.plusJakartaSans(fontSize: 10, color: Colors.grey.shade400)),
                                  ],
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _buildFieldLabel('NAMA PRODUK *'),
                    _ModalTextField(
                      hintText: 'Nama produk',
                      controller: nameController,
                    ),
                    const SizedBox(height: 20),
                    
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                _buildFieldLabel('KATEGORI *'),
                                _ModalDropdown(
                                  value: selectedCategory.isEmpty ? (categories.isNotEmpty ? categories.first : '') : selectedCategory,
                                  items: categories,
                                  onChanged: (val) => setState(() => selectedCategory = val!),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildFieldLabel('SATUAN *'),
                                _ModalDropdown(
                                  value: selectedUnit.isEmpty ? (units.isNotEmpty ? units.first : '') : selectedUnit,
                                  items: units,
                                  onChanged: (val) => setState(() => selectedUnit = val!),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildFieldLabel('HARGA ECER (RETAIL) *'),
                              _ModalTextField(hintText: '0', controller: priceController),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildFieldLabel('HARGA GROSIR (WHOLESALE)'),
                              _ModalTextField(hintText: '0', controller: wholesalePriceController),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildFieldLabel('STOK'),
                              _ModalTextField(hintText: '0', controller: stockController),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildFieldLabel('MIN. QTY GROSIR'),
                              _ModalTextField(hintText: '0 (min qty beli grosir)', controller: minStockController),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            const Divider(height: 1),
            
            // Footer
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xFFF1F5F9),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(
                          'BATAL',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Colors.blueGrey,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _handleSave,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(
                          widget.isEdit ? 'SIMPAN PERUBAHAN' : 'TAMBAH',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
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

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: Colors.grey.shade400,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _ModalTextField extends StatelessWidget {
  final String hintText;
  final double? width;
  final TextEditingController? controller;

  const _ModalTextField({required this.hintText, this.width, this.controller});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 48,
      child: TextField(
        controller: controller,
        style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: GoogleFonts.plusJakartaSans(fontSize: 13, color: Colors.grey.shade300),
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.grey.shade100),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.blue.withOpacity(0.3)),
          ),
        ),
      ),
    );
  }
}

class _ModalDropdown extends StatelessWidget {
  final String value;
  final List<String>? items;
  final Function(String?)? onChanged;

  const _ModalDropdown({required this.value, this.items, this.onChanged});

  @override
  Widget build(BuildContext context) {
    // If items is null, use current value + defaults. 
    // If items is empty list, just show current value or "-"
    List<String> displayItems = items ?? ['MAKANAN', 'MINUMAN', 'SNACK', 'DESERT'];
    if (value.isNotEmpty && !displayItems.contains(value)) {
      displayItems = [value, ...displayItems];
    }
    if (displayItems.isEmpty) {
      displayItems = [value.isEmpty ? '-' : value];
    }
    
    final uniqueItems = displayItems.toSet().toList();
    final currentValue = uniqueItems.contains(value) ? value : (uniqueItems.isNotEmpty ? uniqueItems.first : null);

    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: currentValue,
          isExpanded: true,
          icon: const Icon(LucideIcons.chevronDown, size: 16, color: Colors.blueGrey),
          items: uniqueItems.map((e) => DropdownMenuItem(
            value: e,
            child: Text(e, style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          )).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

// --- Generator QR Code View ---

class _QRGeneratorView extends StatelessWidget {
  final String mode;
  final Function(String) onModeChanged;

  const _QRGeneratorView({required this.mode, required this.onModeChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AdminHeader(
            title: 'Generator QR Code',
            subtitle: 'Alat Pemasaran & Operasional untuk bisnis Anda',
            actions: [
              SizedBox(
                height: 40,
                child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(LucideIcons.printer, size: 14),
                  label: Text('Cetak Batch', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E293B),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left Configuration Panel
                SizedBox(
                  width: 300,
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        _buildConfigCard(),
                        const SizedBox(height: 20),
                        _buildTipsCard(),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 24),
                // Right QR Grid
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: GridView.builder(
                      padding: const EdgeInsets.all(24),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 20,
                        crossAxisSpacing: 20,
                        childAspectRatio: 0.85,
                      ),
                      itemCount: 6,
                      itemBuilder: (context, index) {
                        final tableNum = [10, 11, 9, 8, 6, 7][index % 6];
                        return _QRCard(tableNum: tableNum);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfigCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (mode != 'Data Meja') ...[
            _buildFieldLabel('URL TUJUAN'),
            const _ModalTextField(hintText: 'https://menu-kita.com'),
            const SizedBox(height: 20),
          ],
          
          _buildFieldLabel('MODE GENERATE'),
          _buildModeToggle(),
          const SizedBox(height: 24),
          
          if (mode == 'Data Meja') ...[
             SizedBox(
               width: double.infinity,
               height: 48,
               child: ElevatedButton.icon(
                 onPressed: () {},
                 icon: const Icon(LucideIcons.refreshCw, size: 16),
                 label: Text('REFRESH DATA', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
                 style: ElevatedButton.styleFrom(
                   backgroundColor: AppColors.primary,
                   foregroundColor: Colors.white,
                   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                   elevation: 8,
                   shadowColor: AppColors.primary.withOpacity(0.5),
                 ),
               ),
             ),
          ] else if (mode == 'Batch') ...[
             _buildFieldLabel('JUMLAH CETAK'),
             const _ModalTextField(hintText: '1'),
             const SizedBox(height: 24),
             _buildGenerateButton(),
          ] else ...[
             Row(
               children: [
                 Expanded(
                   child: Column(
                     crossAxisAlignment: CrossAxisAlignment.start,
                     children: [
                       _buildFieldLabel('MEJA AWAL'),
                       const _ModalTextField(hintText: '1'),
                     ],
                   ),
                 ),
                 const SizedBox(width: 12),
                 Expanded(
                   child: Column(
                     crossAxisAlignment: CrossAxisAlignment.start,
                     children: [
                       _buildFieldLabel('MEJA AKHIR'),
                       const _ModalTextField(hintText: '10'),
                     ],
                   ),
                 ),
               ],
             ),
             const SizedBox(height: 24),
             _buildGenerateButton(),
          ],
        ],
      ),
    );
  }

  Widget _buildGenerateButton() {
    return SizedBox(
       width: double.infinity,
       height: 48,
       child: ElevatedButton.icon(
         onPressed: () {},
         icon: const Icon(LucideIcons.qrCode, size: 16),
         label: Text('SIMPAN & GENERATE', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
         style: ElevatedButton.styleFrom(
           backgroundColor: AppColors.primary,
           foregroundColor: Colors.white,
           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
           elevation: 8,
           shadowColor: AppColors.primary.withOpacity(0.5),
         ),
       ),
     );
  }

  Widget _buildModeToggle() {
    return Column(
      children: [
        _ModeButton(
          label: 'DARI DATA MEJA',
          isSelected: mode == 'Data Meja',
          onTap: () => onModeChanged('Data Meja'),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _ModeButton(
                label: 'SATU / BATCH',
                isSelected: mode == 'Batch',
                onTap: () => onModeChanged('Batch'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ModeButton(
                label: 'NOMOR MEJA',
                isSelected: mode == 'Nomor Meja',
                onTap: () => onModeChanged('Nomor Meja'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTipsCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF6366F1), // Indigo color
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'TIPS MENCETAK',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Gunakan kertas stiker untuk hasil terbaik. Tambahkan nomor meja untuk fitur pesanan otomatis.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              color: Colors.white.withOpacity(0.9),
              fontWeight: FontWeight.w500,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 8,
          fontWeight: FontWeight.w800,
          color: Colors.grey.shade400,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeButton({required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isSelected ? AppColors.primary : Colors.grey.shade100),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 9,
            fontWeight: FontWeight.w800,
            color: isSelected ? Colors.white : Colors.blueGrey,
          ),
        ),
      ),
    );
  }
}

class _QRCard extends StatelessWidget {
  final int tableNum;

  const _QRCard({required this.tableNum});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.all(12),
                child: Image.network(
                  'https://api.qrserver.com/v1/create-qr-code/?size=150x150&data=meja?table=$tableNum',
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          Text(
            'TABLE $tableNum',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'meja?table=$tableNum',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 8,
              fontWeight: FontWeight.w600,
              color: Colors.blueGrey.shade300,
            ),
          ),
        ],
      ),
    );
  }
}

// --- Product Report View ---

class _ProductReportView extends StatelessWidget {
  const _ProductReportView();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AdminHeader(
            title: 'Laporan Produk',
            subtitle: 'Analisis popularitas dan stok produk Anda',
            actions: [
              SizedBox(
                height: 40,
                child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(LucideIcons.fileDown, size: 14),
                  label: Text('Export PDF', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E293B),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Period Selector
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PERIODE',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: Colors.grey.shade400,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: 160,
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade100),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: 'Semua Waktu',
                            icon: const Icon(LucideIcons.chevronDown, size: 14, color: Colors.blueGrey),
                            items: const ['Semua Waktu', 'Hari Ini', 'Minggu Ini', 'Bulan Ini'].map((e) => DropdownMenuItem(
                              value: e,
                              child: Text(e, style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                            )).toList(),
                            onChanged: (_) {},
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                const Divider(height: 1),
                
                // Table Header
                const _ReportTableHeader(),
                
                // Content with Grouping
                const _ReportGroupHeader(title: 'TERLARIS (3)', color: Colors.green),
                _ReportTableRow(index: 1, name: 'AYAM BAKAR', category: 'MAKANAN', unit: 'PCS', price: CurrencyFormatter.format(213), sold: '54', status: 'TERLARIS', statusColor: Colors.green),
                _ReportTableRow(index: 2, name: 'KENTANG GORENG', category: 'MINUMAN', unit: 'PCS', price: CurrencyFormatter.format(234), sold: '14', status: 'TERLARIS', statusColor: Colors.green),
                _ReportTableRow(index: 3, name: 'CHEESE CAKE', category: 'MAKANAN', unit: 'PCS', price: CurrencyFormatter.format(4000), sold: '14', status: 'TERLARIS', statusColor: Colors.green),
                
                const _ReportGroupHeader(title: 'KURANG LARIS (1)', color: Colors.orange),
                _ReportTableRow(index: 1, name: 'EKSPRESSO KOPI', category: 'MINUMAN', unit: 'PCS', price: CurrencyFormatter.format(4000), sold: '8', status: 'KURANG LARIS', statusColor: Colors.orange),
                
                const Divider(height: 1),
                
                // Table Footer
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total 4 Baris Data',
                        style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(6), border: Border.all(color: Colors.grey.shade100)),
                        child: Text('1', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportTableHeader extends StatelessWidget {
  const _ReportTableHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      color: Colors.grey.shade50.withOpacity(0.5),
      child: Row(
        children: [
          _ReportHeaderCell('#', flex: 1),
          _ReportHeaderCell('PRODUK', flex: 4),
          _ReportHeaderCell('KATEGORI', flex: 3),
          _ReportHeaderCell('SATUAN', flex: 2),
          _ReportHeaderCell('HARGA', flex: 3, align: TextAlign.right),
          _ReportHeaderCell('TERJUAL', flex: 2, align: TextAlign.center),
          _ReportHeaderCell('STATUS', flex: 2, align: TextAlign.center),
        ],
      ),
    );
  }

  Widget _ReportHeaderCell(String title, {int flex = 1, TextAlign align = TextAlign.left}) {
    return Expanded(
      flex: flex,
      child: Text(
        title,
        textAlign: align,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: Colors.grey.shade400,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _ReportGroupHeader extends StatelessWidget {
  final String title;
  final Color color;

  const _ReportGroupHeader({required this.title, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      color: const Color(0xFFF8FAFC),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportTableRow extends StatelessWidget {
  final int index;
  final String name;
  final String category;
  final String unit;
  final String price;
  final String sold;
  final String status;
  final Color statusColor;

  const _ReportTableRow({
    required this.index,
    required this.name,
    required this.category,
    required this.unit,
    required this.price,
    required this.sold,
    required this.status,
    required this.statusColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey.shade50))),
      child: Row(
        children: [
          Expanded(flex: 1, child: Text('$index', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.blueGrey))),
          Expanded(
            flex: 4,
            child: Text(
              name,
              style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
          ),
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(6)),
                  child: Text(category, style: GoogleFonts.plusJakartaSans(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.blueGrey)),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(unit, style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.blueGrey)),
          ),
          Expanded(
            flex: 3,
            child: Text(price, textAlign: TextAlign.right, style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          ),
          Expanded(
            flex: 2,
            child: Text(sold, textAlign: TextAlign.center, style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          ),
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                  child: Text(status, style: GoogleFonts.plusJakartaSans(fontSize: 8, fontWeight: FontWeight.w800, color: statusColor)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- Transaction Report View ---

class _TransactionReportView extends StatelessWidget {
  const _TransactionReportView();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AdminHeader(
            title: 'Laporan Transaksi',
            subtitle: 'Riwayat transaksi operasional bisnis Anda',
            actions: [
              SizedBox(
                height: 40,
                child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(LucideIcons.fileDown, size: 14),
                  label: Text('Export PDF', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E293B),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('PERIODE', style: GoogleFonts.plusJakartaSans(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.grey.shade400, letterSpacing: 0.8)),
                      const SizedBox(height: 8),
                      Container(
                        width: 160,
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade100)),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: 'Semua Waktu',
                            icon: const Icon(LucideIcons.chevronDown, size: 14, color: Colors.blueGrey),
                            items: const ['Semua Waktu', 'Hari Ini', 'Minggu Ini', 'Bulan Ini'].map((e) => DropdownMenuItem(value: e, child: Text(e, style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary)))).toList(),
                            onChanged: (_) {},
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                const Divider(height: 1),
                
                // Table Header
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  color: Colors.grey.shade50.withOpacity(0.5),
                  child: Row(
                    children: [
                      _ReportHeaderCell('#', flex: 1),
                      _ReportHeaderCell('ID TRANSAKSI', flex: 4),
                      _ReportHeaderCell('WAKTU', flex: 4),
                      _ReportHeaderCell('METODE', flex: 3),
                      _ReportHeaderCell('TOTAL', flex: 2, align: TextAlign.right),
                      _ReportHeaderCell('STATUS', flex: 2, align: TextAlign.center),
                      _ReportHeaderCell('', flex: 1),
                    ],
                  ),
                ),
                
                ...List.generate(9, (index) {
                  final ids = [
                    'INV-20260314050349', 'INV-20260313134455', 'INV-20260313134154', 
                    'INV-20260313133931', 'INV-20260313133554', 'INV-20260313131707',
                    'INV-20260313131602', 'INV-20260313131227', 'INV-20260312172404'
                  ];
                  final times = [
                    '14 Maret 2026 pukul 12.03', '13 Maret 2026 pukul 20.44', '13 Maret 2026 pukul 20.41',
                    '13 Maret 2026 pukul 20.39', '13 Maret 2026 pukul 20.35', '13 Maret 2026 pukul 20.17',
                    '13 Maret 2026 pukul 20.16', '13 Maret 2026 pukul 20.12', '13 Maret 2026 pukul 00.24'
                  ];
                  final totals = [
                    CurrencyFormatter.format(4430),
                    CurrencyFormatter.format(4234),
                    CurrencyFormatter.format(4234),
                    CurrencyFormatter.format(4234),
                    CurrencyFormatter.format(4234),
                    CurrencyFormatter.format(4234),
                    CurrencyFormatter.format(8234),
                    CurrencyFormatter.format(8468),
                    CurrencyFormatter.format(426),
                  ];
                  
                  return _TransactionTableRow(
                    index: index + 1,
                    id: ids[index],
                    time: times[index],
                    method: 'CASH',
                    total: totals[index],
                  );
                }),
                
                const Divider(height: 1),
                
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(6), border: Border.all(color: Colors.grey.shade100)),
                        child: Text('1', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ReportHeaderCell(String title, {int flex = 1, TextAlign align = TextAlign.left}) {
    return Expanded(
      flex: flex,
      child: Text(title, textAlign: align, style: GoogleFonts.plusJakartaSans(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.grey.shade400, letterSpacing: 0.5)),
    );
  }
}

class _TransactionTableRow extends StatelessWidget {
  final int index;
  final String id;
  final String time;
  final String method;
  final String total;

  const _TransactionTableRow({required this.index, required this.id, required this.time, required this.method, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey.shade50))),
      child: Row(
        children: [
          Expanded(flex: 1, child: Text('$index', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.blueGrey))),
          Expanded(flex: 4, child: Text(id, style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary))),
          Expanded(flex: 4, child: Text(time, style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey.shade600))),
          Expanded(flex: 3, child: Text(method, style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textPrimary))),
          Expanded(flex: 2, child: Text(total, textAlign: TextAlign.right, style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textPrimary))),
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                  child: Text('PAID', style: GoogleFonts.plusJakartaSans(fontSize: 8, fontWeight: FontWeight.w800, color: Colors.blue)),
                ),
              ],
            ),
          ),
          const Expanded(flex: 1, child: Icon(LucideIcons.ellipsisVertical, size: 14, color: Colors.blueGrey)),
        ],
      ),
    );
  }
}

// --- User List View ---

class _UserListView extends StatelessWidget {
  const _UserListView();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AdminHeader(
            title: 'Daftar Pengguna',
            subtitle: '1 pengguna terdaftar',
            actions: [
              SizedBox(
                height: 40,
                child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(LucideIcons.plus, size: 14),
                  label: Text('Tambah Pengguna', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade100)),
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Cari nama, email, atau role...',
                        hintStyle: GoogleFonts.plusJakartaSans(fontSize: 13, color: Colors.grey.shade300),
                        prefixIcon: const Icon(LucideIcons.search, size: 16, color: Colors.blueGrey),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ),
                
                // Table Header
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  color: Colors.grey.shade50.withOpacity(0.5),
                  child: Row(
                    children: [
                      const Expanded(flex: 1, child: Text('#', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.grey))),
                      const Expanded(flex: 4, child: Text('NAMA & EMAIL', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.grey))),
                      const Expanded(flex: 2, child: Text('ROLE', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.grey))),
                      const Expanded(flex: 3, child: Text('TERDAFTAR PADA', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.grey))),
                      const Expanded(flex: 1, child: Text('AKSI', textAlign: TextAlign.right, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.grey))),
                    ],
                  ),
                ),
                
                // User Row
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Row(
                    children: [
                      Expanded(flex: 1, child: Text('1', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.blueGrey))),
                      Expanded(
                        flex: 4,
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: AppColors.primary.withOpacity(0.1),
                              child: Text('N', style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primary)),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('NAME', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                                Text('name@gmail.com', style: GoogleFonts.plusJakartaSans(fontSize: 10, color: Colors.grey.shade500)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(6)),
                          child: Text('ADMIN', style: GoogleFonts.plusJakartaSans(fontSize: 8, fontWeight: FontWeight.w800, color: Colors.blueGrey), textAlign: TextAlign.center),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text('24 Feb 2026', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade600)),
                      ),
                      const Expanded(flex: 1, child: Icon(LucideIcons.ellipsisVertical, size: 14, color: Colors.blueGrey)),
                    ],
                  ),
                ),
                
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text('Menampilkan 1 - 1 dari 1 data', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

