import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/helpers.dart';

class MyRequestsScreen extends StatefulWidget {
  const MyRequestsScreen({Key? key}) : super(key: key);

  @override
  State<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends State<MyRequestsScreen> {
  int _selectedFilter = 0;
  bool _isLoading = true;
  bool _hasError = false;
  List<Map<String, dynamic>> _allRequests = [];
  int _requestSeq = 0;

  int _currentPage = 1;
  int _lastPage = 1;
  bool _isLoadingMore = false;
  bool _loadMoreFailed = false;

  @override
  void initState() {
    super.initState();
    _fetchRequests();
  }

  String? get _groupParam => _selectedFilter == 1 ? 'active' : _selectedFilter == 2 ? 'completed' : null;

  Map<String, dynamic> _mapItem(dynamic item) {
    final department = item['department'] is Map ? item['department'] as Map : const {};
    final departmentName = localized(department['name'], fallback: 'القسم');
    final createdAt = item['created_at']?.toString() ?? '';
    return {
      'id': item['id'],
      'title': item['title']?.toString() ?? '',
      'department': departmentName,
      'status': item['status']?.toString() ?? '',
      'date': _formatDate(createdAt),
    };
  }

  Future<void> _fetchRequests() async {
    if (!mounted) return;
    final seq = ++_requestSeq;
    setState(() {
      _isLoading = true;
      _hasError = false;
      _isLoadingMore = false;
      _loadMoreFailed = false;
    });

    try {
      final response = await Api.get('/requests', query: {
        'page': '1',
        if (_groupParam != null) 'group': _groupParam!,
      }).timeout(const Duration(seconds: 10));

      if (!mounted) return;
      if (seq != _requestSeq) return;
      if (await Api.handleUnauthorized(context, response)) return;

      if (response.statusCode == 200) {
        final data = Api.decode(response);
        final items = (data['data'] as List?) ?? const [];
        final meta = data['meta'] is Map ? data['meta'] as Map : const {};

        if (mounted) {
          setState(() {
            _allRequests = items.map((i) => _mapItem(i)).toList();
            _currentPage = meta['current_page'] is int ? meta['current_page'] : 1;
            _lastPage = meta['last_page'] is int ? meta['last_page'] : 1;
            _loadMoreFailed = false;
            _isLoading = false;
          });
        }
        return;
      }

      if (mounted) {
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      }
    } on SessionExpired {
      if (mounted) await Api.expireSession(context);
    } on SocketException {
      if (seq != _requestSeq) return;
      if (mounted) {
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      }
    } on TimeoutException {
      if (seq != _requestSeq) return;
      if (mounted) {
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (seq != _requestSeq) return;
      if (mounted) {
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (!mounted) return;
    if (_isLoadingMore || _currentPage >= _lastPage || _isLoading) return;

    final seq = _requestSeq;
    setState(() {
      _isLoadingMore = true;
      _loadMoreFailed = false;
    });

    try {
      final response = await Api.get('/requests', query: {
        'page': '${_currentPage + 1}',
        if (_groupParam != null) 'group': _groupParam!,
      }).timeout(const Duration(seconds: 10));

      if (!mounted) return;
      if (seq != _requestSeq) {
        if (mounted) setState(() => _isLoadingMore = false);
        return;
      }
      if (await Api.handleUnauthorized(context, response)) {
        setState(() => _isLoadingMore = false);
        return;
      }

      if (response.statusCode == 200) {
        final data = Api.decode(response);
        final items = (data['data'] as List?) ?? const [];
        final meta = data['meta'] is Map ? data['meta'] as Map : const {};

        if (mounted) {
          setState(() {
            _allRequests.addAll(items.map((i) => _mapItem(i)));
            _currentPage = meta['current_page'] is int ? meta['current_page'] : _currentPage + 1;
            _lastPage = meta['last_page'] is int ? meta['last_page'] : _lastPage;
            _isLoadingMore = false;
          });
        }
        return;
      }

      if (mounted) {
        setState(() {
          _loadMoreFailed = true;
          _isLoadingMore = false;
        });
      }
    } on SessionExpired {
      if (mounted) await Api.expireSession(context);
    } on SocketException {
      if (seq != _requestSeq) return;
      if (mounted) {
        setState(() {
          _loadMoreFailed = true;
          _isLoadingMore = false;
        });
      }
    } on TimeoutException {
      if (seq != _requestSeq) return;
      if (mounted) {
        setState(() {
          _loadMoreFailed = true;
          _isLoadingMore = false;
        });
      }
    } catch (_) {
      if (seq != _requestSeq) return;
      if (mounted) {
        setState(() {
          _loadMoreFailed = true;
          _isLoadingMore = false;
        });
      }
    }
  }

  String _formatDate(String iso) {
    if (iso.isEmpty) return '';
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFFFFBF7),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: const Text(
            'طلباتي',
            style: TextStyle(
              fontFamily: 'IBM Plex Sans Arabic',
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1C1917),
            ),
          ),
          centerTitle: true,
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(color: Color(0xFFF1E7DD), height: 1, thickness: 1),
          ),
        ),
        body: Column(
          children: [
            // Filter Tabs
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                children: [
                  _buildFilterTab('الكل', 0),
                  const SizedBox(width: 12),
                  _buildFilterTab('نشط', 1),
                  const SizedBox(width: 12),
                  _buildFilterTab('مكتمل', 2),
                ],
              ),
            ),

            // Content Area
            Expanded(
              child: RefreshIndicator(
                onRefresh: _fetchRequests,
                color: const Color(0xFFF97316),
                child: _isLoading
                    ? _buildSkeletonList()
                    : _hasError
                        ? _buildErrorState()
                        : _allRequests.isEmpty
                            ? _buildEmptyState()
                            : _buildRequestList(),
              ),
            ),
          ],
        ),
        bottomNavigationBar: const _CustomBottomNavBar(activeTabIndex: 1),
      ),
    );
  }

  Widget _buildFilterTab(String label, int index) {
    final isSelected = _selectedFilter == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (isSelected) return;
          setState(() {
            _selectedFilter = index;
          });
          _fetchRequests();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFFFEDD5) : Colors.white, // orange-100 vs white
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isSelected ? Colors.transparent : const Color(0xFFF1E7DD),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'IBM Plex Sans Arabic',
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected ? const Color(0xFF9A3412) : const Color(0xFF57534E), // orange-800 vs ink-secondary
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRequestList() {
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (!_loadMoreFailed && n.metrics.pixels >= n.metrics.maxScrollExtent - 200) {
          _loadMore();
        }
        return false;
      },
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _allRequests.length + (_currentPage < _lastPage ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _allRequests.length) {
            if (_loadMoreFailed) {
              return Center(
                child: TextButton(
                  onPressed: _loadMore,
                  child: const Text(
                    'إعادة المحاولة',
                    style: TextStyle(
                      fontFamily: 'IBM Plex Sans Arabic',
                      color: Color(0xFFC2410C),
                    ),
                  ),
                ),
              );
            }
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: CircularProgressIndicator(
                  color: Color(0xFFF97316),
                  strokeWidth: 2,
                ),
              ),
            );
          }
          final request = _allRequests[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 16.0),
            child: _buildRequestCard(request),
          );
        },
      ),
    );
  }

  Widget _buildRequestCard(Map<String, dynamic> request) {
    return InkWell(
      onTap: () {
        Navigator.pushNamed(context, '/request_details', arguments: request['id'].toString());
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF1E7DD)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F7C2D12),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Request ID and Status Badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '#${request['id']}',
                  style: const TextStyle(
                    fontFamily: 'IBM Plex Sans Arabic',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFFC2410C), // orange-700
                  ),
                ),
                _buildStatusBadge(request['status']),
              ],
            ),
            const SizedBox(height: 12),

            // Title
            Text(
              request['title'],
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'IBM Plex Sans Arabic',
                fontSize: 18,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1C1917), // ink
              ),
            ),
            const SizedBox(height: 16),

            // Bottom Row: Department Chip and Date
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Department Chip
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED), // orange-50
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: const Color(0xFFFED7AA)), // orange-200
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.business_outlined,
                        size: 14,
                        color: Color(0xFFC2410C), // orange-700
                      ),
                      const SizedBox(width: 4),
                      Text(
                        request['department'],
                        style: const TextStyle(
                          fontFamily: 'IBM Plex Sans Arabic',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFFC2410C),
                        ),
                      ),
                    ],
                  ),
                ),
                // Date
                Text(
                  request['date'],
                  style: const TextStyle(
                    fontFamily: 'IBM Plex Sans Arabic',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF78716C), // ink-muted
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bgColor;
    Color textColor;
    Color? borderColor;
    IconData icon;
    String label;

    switch (status) {
      case 'new':
        bgColor = Colors.white;
        textColor = const Color(0xFFC2410C); // orange-700
        borderColor = const Color(0xFFFDBA74); // orange-300
        icon = Icons.fiber_new;
        label = 'جديد';
        break;
      case 'in_progress':
        bgColor = Colors.transparent; // Handled by gradient
        textColor = Colors.white;
        borderColor = Colors.transparent;
        icon = Icons.autorenew;
        label = 'قيد التنفيذ';
        break;
      case 'resolved':
        bgColor = const Color(0xFFF0FDF4); // success tint
        textColor = const Color(0xFF166534); // success text
        borderColor = Colors.transparent;
        icon = Icons.check_circle;
        label = 'تم الحل';
        break;
      case 'closed':
        bgColor = const Color(0xFFF5F0EA); // disabled-bg
        textColor = const Color(0xFF57534E); // ink-secondary
        borderColor = Colors.transparent;
        icon = Icons.lock;
        label = 'مغلق';
        break;
      default:
        bgColor = Colors.white;
        textColor = const Color(0xFF78716C); // ink-muted
        borderColor = const Color(0xFFE7DDD2);
        icon = Icons.help_outline;
        label = 'غير معروف';
        break;
    }

    Widget badgeContent = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: textColor),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'IBM Plex Sans Arabic',
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: textColor,
          ),
        ),
      ],
    );

    if (status == 'in_progress') {
      return Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF26B0F), Color(0xFFD9480F)],
          ),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Center(child: badgeContent),
      );
    }

    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor ?? Colors.transparent, width: 1),
      ),
      child: Center(child: badgeContent),
    );
  }

  Widget _buildSkeletonList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16.0),
          child: Container(
            height: 152,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED), // orange-50
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(width: 40, height: 16, color: Colors.white),
                    Container(width: 80, height: 28, color: Colors.white),
                  ],
                ),
                const SizedBox(height: 16),
                Container(width: double.infinity, height: 20, color: Colors.white),
                const SizedBox(height: 8),
                Container(width: 200, height: 20, color: Colors.white),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(width: 100, height: 24, color: Colors.white),
                    Container(width: 60, height: 16, color: Colors.white),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.15),
        Center(
          child: Column(
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF7ED),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.folder_open_rounded,
                  size: 48,
                  color: Color(0xFFFDBA74), // orange-300
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'لا توجد طلبات',
                style: TextStyle(
                  fontFamily: 'IBM Plex Sans Arabic',
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1C1917),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'لم تقم بإنشاء أي طلبات في هذه الفئة بعد.',
                style: TextStyle(
                  fontFamily: 'IBM Plex Sans Arabic',
                  fontSize: 14,
                  color: Color(0xFF57534E),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 200,
                height: 52,
                child: ElevatedButton(
                  onPressed: () => Navigator.pushNamed(context, '/new_request'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF26B0F),
                    shape: const StadiumBorder(),
                    elevation: 0,
                  ),
                  child: const Text(
                    'إنشاء طلب جديد',
                    style: TextStyle(
                      fontFamily: 'IBM Plex Sans Arabic',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.15),
        Center(
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: Color(0xFFFEF2F2), // error tint
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline,
                  size: 36,
                  color: Color(0xFFDC2626), // error solid
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'فشل تحميل الطلبات',
                style: TextStyle(
                  fontFamily: 'IBM Plex Sans Arabic',
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1C1917),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'حدث خطأ في الاتصال بالخادم. يرجى المحاولة مرة أخرى.',
                style: TextStyle(
                  fontFamily: 'IBM Plex Sans Arabic',
                  fontSize: 14,
                  color: Color(0xFF57534E),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 160,
                height: 52,
                child: OutlinedButton(
                  onPressed: _fetchRequests,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFC2410C), width: 1.5),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text(
                    'إعادة المحاولة',
                    style: TextStyle(
                      fontFamily: 'IBM Plex Sans Arabic',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFC2410C),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CustomBottomNavBar extends StatelessWidget {
  final int activeTabIndex;
  const _CustomBottomNavBar({Key? key, this.activeTabIndex = 0}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72 + MediaQuery.of(context).padding.bottom,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFF1E7DD), width: 1)),
        boxShadow: [
          BoxShadow(
            color: Color(0x1AC2410C),
            blurRadius: 24,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildNavItem(
              context: context,
              icon: Icons.home,
              label: 'الرئيسية',
              isActive: activeTabIndex == 0,
              onTap: () {
                if (activeTabIndex != 0) {
                  Navigator.pushReplacementNamed(context, '/home');
                }
              },
            ),
            _buildNavItem(
              context: context,
              icon: Icons.receipt_long,
              label: 'طلباتي',
              isActive: activeTabIndex == 1,
              onTap: () {
                if (activeTabIndex != 1) {
                  Navigator.pushReplacementNamed(context, '/my_requests');
                }
              },
            ),
            _buildNavItem(
              context: context,
              icon: Icons.add_circle_outline_rounded,
              label: 'إضافة طلب',
              isActive: false,
              isAction: true,
              onTap: () {
                Navigator.pushNamed(context, '/new_request');
              },
            ),
            _buildNavItem(
              context: context,
              icon: Icons.person,
              label: 'الملف الشخصي',
              isActive: activeTabIndex == 2,
              onTap: () {
                if (activeTabIndex != 2) {
                  Navigator.pushReplacementNamed(context, '/profile');
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required bool isActive,
    bool isAction = false,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: isAction
                    ? const Color(0xFFFFEDD5)
                    : (isActive ? const Color(0xFFFFEDD5) : Colors.transparent),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Icon(
                icon,
                size: 24,
                color: isAction
                    ? const Color(0xFFF97316)
                    : (isActive ? const Color(0xFFC2410C) : const Color(0xFF78716C)),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'IBM Plex Sans Arabic',
                fontSize: 11,
                fontWeight: isActive || isAction ? FontWeight.w700 : FontWeight.w500,
                color: isAction
                    ? const Color(0xFFC2410C)
                    : (isActive ? const Color(0xFFC2410C) : const Color(0xFF78716C)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
