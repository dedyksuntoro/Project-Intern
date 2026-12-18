import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../kendaraan/view/halaman_riwayat_kendaraan.dart';
import '../tamu/view/halaman_riwayat_tamu.dart';
import '../truk/view/halaman_riwayat_truk.dart';
import '../dokumen/view/halaman_riwayat_serah_terima.dart';
import '../sim/view/halaman_riwayat_sim.dart';
import '../tugas_umum/view/halaman_riwayat_tugas_umum.dart';
import '../tugas_ob/view/halaman_riwayat_tugas_ob.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();

  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 7, vsync: this);

    _tabController.addListener(() {
      if (_tabController.indexIsChanging && _searchFocusNode.hasFocus) {
        FocusScope.of(context).unfocus();
      }
    });

    _searchController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_searchFocusNode.hasFocus,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _searchFocusNode.hasFocus) {
          _searchFocusNode.unfocus();
        }
      },
      child: GestureDetector(
        onTap: () => _searchFocusNode.unfocus(),
        child: Scaffold(
          backgroundColor: AppTheme.scaffoldBg,
          appBar: AppBar(
            title: const Text('Riwayat Aktivitas'),
            backgroundColor: Colors.transparent,
            automaticallyImplyLeading: false,
            flexibleSpace: Container(
              decoration: const BoxDecoration(
                gradient: AppTheme.headerGradient,
              ),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(108),
              child: Column(
                children: [
                  _buildSearchBar(),
                  TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    dividerColor: Colors.transparent,
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white.withValues(alpha: 0.72),
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 13.5,
                    ),
                    indicatorColor: Colors.white,
                    indicatorWeight: 3,
                    indicatorSize: TabBarIndicatorSize.label,
                    tabs: const [
                      Tab(text: 'Inventaris'),
                      Tab(text: 'Truk'),
                      Tab(text: 'Tamu'),
                      Tab(text: 'Dokumen'),
                      Tab(text: 'SIM'),
                      Tab(text: 'Tugas Umum'),
                      Tab(text: 'Tugas OB'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              HalamanRiwayatKendaraan(
                searchController: _searchController,
                selectedDate: _selectedDate,
              ),
              HalamanRiwayatTruk(
                searchController: _searchController,
                selectedDate: _selectedDate,
              ),
              HalamanRiwayatTamu(
                searchController: _searchController,
                selectedDate: _selectedDate,
              ),
              HalamanRiwayatSerahTerima(
                searchController: _searchController,
                selectedDate: _selectedDate,
              ),
              HalamanRiwayatSim(
                searchController: _searchController,
                selectedDate: _selectedDate,
              ),
              HalamanRiwayatTugasUmum(
                searchController: _searchController,
                selectedDate: _selectedDate,
              ),
              HalamanRiwayatTugasOb(
                searchController: _searchController,
                selectedDate: _selectedDate,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 44,
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                cursorColor: Colors.white,
                decoration: InputDecoration(
                  hintText: 'Cari NOPOL, Nama, Dokumen, SIM...',
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.68),
                    fontSize: 13.5,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: Colors.white.withValues(alpha: 0.85),
                    size: 20,
                  ),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.16),
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 0,
                    horizontal: 16,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(
                      color: Colors.white.withValues(alpha: 0.45),
                      width: 1.2,
                    ),
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white70,
                            size: 18,
                          ),
                          onPressed: _searchController.clear,
                        )
                      : null,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _buildDateFilterButton(),
        ],
      ),
    );
  }

  Widget _buildDateFilterButton() {
    final bool hasFilter = _selectedDate != null;

    return SizedBox(
      height: 44,
      width: 44,
      child: Material(
        color: hasFilter
            ? Colors.amber.withValues(alpha: 0.25)
            : Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () async {
            _searchFocusNode.unfocus();

            if (hasFilter) {
              setState(() => _selectedDate = null);
            } else {
              final DateTime? picked = await showDatePicker(
                context: context,
                initialDate: _selectedDate ?? DateTime.now(),
                firstDate: DateTime(2020),
                lastDate: DateTime.now(),
              );

              if (picked != null && mounted) {
                setState(() => _selectedDate = picked);
              }
            }
          },
          child: Tooltip(
            message: hasFilter ? 'Hapus filter tanggal' : 'Filter tanggal',
            child: Icon(
              hasFilter
                  ? Icons.event_busy_rounded
                  : Icons.calendar_month_rounded,
              color: hasFilter ? Colors.amber : Colors.white,
              size: 21,
            ),
          ),
        ),
      ),
    );
  }
}
