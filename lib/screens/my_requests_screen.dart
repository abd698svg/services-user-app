import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/helpers.dart';
import '../core/app_theme.dart';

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

  String? get _groupParam => _selectedFilter == 1
      ? 'active'
      : _selectedFilter == 2
      ? 'completed'
      : null;

  Map<String, dynamic> _mapItem(dynamic item) {
    final department = item['department'] is Map
        ? item['department'] as Map
        : const {};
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
      final response = await Api.get(
        '/requests',
        query: {'page': '1', if (_groupParam != null) 'group': _groupParam!},
      ).timeout(const Duration(seconds: 10));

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
            _currentPage = meta['current_page'] is int
                ? meta['current_page']
                : 1;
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
      final response = await Api.get(
        '/requests',
        query: {
          'page': '${_currentPage + 1}',
          if (_groupParam != null) 'group': _groupParam!,
        },
      ).timeout(const Duration(seconds: 10));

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
            _currentPage = meta['current_page'] is int
                ? meta['current_page']
                : _currentPage + 1;
            _lastPage = meta['last_page'] is int
                ? meta['last_page']
                : _lastPage;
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
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          title: const Text(
            'طلباتي',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          centerTitle: true,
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
                color: AppColors.primary,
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
            color: isSelected
                ? AppColors.primarySoft
                : Colors.white, // orange-100 vs white
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: isSelected
                  ? Colors.transparent
                  : AppColors.taupe.withValues(alpha: 0.35),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected
                    ? AppColors.primaryDark
                    : AppColors.inkMuted, // orange-800 vs ink-secondary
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
        if (!_loadMoreFailed &&
            n.metrics.pixels >= n.metrics.maxScrollExtent - 200) {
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
                    style: TextStyle(color: AppColors.statusNew),
                  ),
                ),
              );
            }
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: CircularProgressIndicator(
                  color: AppColors.primary,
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
        Navigator.pushNamed(
          context,
          '/request_details',
          arguments: request['id'].toString(),
        );
      },
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.taupe.withValues(alpha: 0.35)),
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
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.statusNew, // orange-700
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
                fontSize: 18,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: AppColors.ink, // ink
              ),
            ),
            const SizedBox(height: 16),

            // Bottom Row: Department Chip and Date
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Department Chip
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft, // orange-50
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: AppColors.priorityHigh,
                    ), // orange-200
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.business_outlined,
                        size: 14,
                        color: AppColors.statusNew, // orange-700
                      ),
                      const SizedBox(width: 4),
                      Text(
                        request['department'],
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.statusNew,
                        ),
                      ),
                    ],
                  ),
                ),
                // Date
                Text(
                  request['date'],
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.statusUnknown, // ink-muted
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
    Color borderColor;
    IconData icon;
    String label;

    switch (status) {
      case 'new':
        bgColor = Colors.white;
        textColor = AppColors.statusNew; // orange-700
        borderColor = AppColors.priorityHigh; // orange-300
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
        bgColor = AppColors.success.withValues(alpha: 0.08); // success tint
        textColor = AppColors.statusResolved; // success text
        borderColor = Colors.transparent;
        icon = Icons.check_circle;
        label = 'تم الحل';
        break;
      case 'closed':
        bgColor = AppColors.taupe.withValues(alpha: 0.18); // disabled-bg
        textColor = AppColors.inkMuted; // ink-secondary
        borderColor = Colors.transparent;
        icon = Icons.lock;
        label = 'مغلق';
        break;
      default:
        bgColor = Colors.white;
        textColor = AppColors.statusUnknown; // ink-muted
        borderColor = AppColors.taupe.withValues(alpha: 0.35);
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
          color: AppColors.statusInProgress,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Center(child: badgeContent),
      );
    }

    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: borderColor, width: 1),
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
              color: AppColors.primarySoft, // orange-50
              borderRadius: BorderRadius.circular(AppRadius.card),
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
                Container(
                  width: double.infinity,
                  height: 20,
                  color: Colors.white,
                ),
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
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.folder_open_rounded,
                  size: 48,
                  color: AppColors.priorityHigh, // orange-300
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'لا توجد طلبات',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'لم تقم بإنشاء أي طلبات في هذه الفئة بعد.',
                style: TextStyle(fontSize: 14, color: AppColors.inkMuted),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 200,
                height: 52,
                child: ElevatedButton(
                  onPressed: () => Navigator.pushNamed(context, '/new_request'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.statusInProgress,
                    shape: const StadiumBorder(),
                    elevation: 0,
                  ),
                  child: const Text(
                    'إنشاء طلب جديد',
                    style: TextStyle(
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
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08), // error tint
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline,
                  size: 36,
                  color: AppColors.error, // error solid
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'فشل تحميل الطلبات',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'حدث خطأ في الاتصال بالخادم. يرجى المحاولة مرة أخرى.',
                style: TextStyle(fontSize: 14, color: AppColors.inkMuted),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 160,
                height: 52,
                child: OutlinedButton(
                  onPressed: _fetchRequests,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(
                      color: AppColors.statusNew,
                      width: 1.5,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text(
                    'إعادة المحاولة',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.statusNew,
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
  const _CustomBottomNavBar({Key? key, this.activeTabIndex = 0})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72 + MediaQuery.of(context).padding.bottom,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: AppBorders.outline),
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
        splashColor: AppColors.primarySoft,
        highlightColor: AppColors.primarySoft.withValues(alpha: 0.5),
        child: SizedBox(
          height: 72,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 36,
                constraints: const BoxConstraints(minWidth: 48),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: isActive ? AppColors.primarySoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Icon(
                  icon,
                  size: 24,
                  color: isActive ? AppColors.ink : AppColors.taupe,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontSize: 11,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  color: isActive ? AppColors.ink : AppColors.taupe,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
