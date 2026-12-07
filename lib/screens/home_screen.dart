import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/helpers.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _studentName = '';
  List<Map<String, dynamic>> _departments = [];
  bool _isLoadingDepartments = true;
  String? _departmentsError;

  @override
  void initState() {
    super.initState();
    _loadUser();
    _loadDepartments();
  }

  IconData _iconForSlug(String slug) {
    switch (slug) {
      case 'it_support':
        return Icons.computer_rounded;
      case 'maintenance_facilities':
        return Icons.build_rounded;
      case 'student_affairs':
        return Icons.school_rounded;
      default:
        return Icons.business_rounded;
    }
  }

  String _fallbackDescriptionForSlug(String slug) {
    switch (slug) {
      case 'it_support':
        return 'الدعم الفني، مشاكل الشبكة، والصيانة التقنية.';
      case 'maintenance_facilities':
        return 'صيانة المرافق، الأعطال الكهربائية، والنظافة.';
      case 'student_affairs':
        return 'الاستفسارات الأكاديمية، وثائق التخرج، وشؤون الطلاب.';
      default:
        return '';
    }
  }

  Future<void> _loadUser() async {
    if (!mounted) return;
    try {
      final response = await Api.get('/user').timeout(const Duration(seconds: 10));
      if (!mounted) return;
      if (await Api.handleUnauthorized(context, response)) return;

      if (response.statusCode == 200) {
        final data = Api.decode(response);
        setState(() {
          _studentName = data['user']?['full_name']?.toString() ?? '';
        });
      }
    } on SessionExpired {
      if (mounted) await Api.expireSession(context);
    } catch (_) {
      // Keep name empty on error per task instructions; silent failure
    }
  }

  Future<void> _loadDepartments() async {
    if (!mounted) return;
    setState(() {
      if (_departments.isEmpty) _isLoadingDepartments = true;
      _departmentsError = null;
    });

    try {
      final response = await Api.get('/departments').timeout(const Duration(seconds: 10));
      if (!mounted) return;
      if (await Api.handleUnauthorized(context, response)) return;

      if (response.statusCode == 200) {
        final data = Api.decode(response);
        final list = data['data'];
        if (list is List) {
          setState(() {
            _departments = list.map((item) {
              final slug = item['slug']?.toString() ?? '';
              final serverDesc = item['description']?.toString();
              return {
                'slug': slug,
                'name': localized(item['name'], fallback: 'قسم'),
                'description': (serverDesc != null && serverDesc.isNotEmpty)
                    ? serverDesc
                    : _fallbackDescriptionForSlug(slug),
                'icon': _iconForSlug(slug),
              };
            }).toList();
            _isLoadingDepartments = false;
          });
        } else {
          setState(() => _isLoadingDepartments = false);
        }
      } else {
        final code = Api.errorCode(response);
        String message;
        if (response.statusCode == 429) {
          final seconds = Api.retryAfterSeconds(response);
          message = seconds != null
              ? 'محاولات كثيرة، يرجى الانتظار $seconds ثانية.'
              : messageForCode(code);
        } else {
          final data = Api.decode(response);
          message = messageForCode(code, fallback: data['message']?.toString());
        }
        setState(() {
          _isLoadingDepartments = false;
          _departmentsError = message;
        });
      }
    } on SessionExpired {
      if (mounted) await Api.expireSession(context);
    } on SocketException {
      if (mounted) {
        setState(() {
          _isLoadingDepartments = false;
          _departmentsError = 'تعذر تحميل قائمة الخدمات.';
        });
      }
    } on TimeoutException {
      if (mounted) {
        setState(() {
          _isLoadingDepartments = false;
          _departmentsError = 'تعذر تحميل قائمة الخدمات.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingDepartments = false;
          _departmentsError = 'تعذر تحميل قائمة الخدمات.';
        });
      }
    }
  }

  Future<void> _refresh() async {
    await Future.wait([_loadUser(), _loadDepartments()]);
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
          title: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFF26B0F), Color(0xFFD9480F)],
                  ),
                ),
                child: const Icon(
                  Icons.assignment_turned_in_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Smart Service Request',
                style: TextStyle(
                  fontFamily: 'IBM Plex Sans Arabic',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1C1917),
                ),
              ),
            ],
          ),
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(color: Color(0xFFF1E7DD), height: 1, thickness: 1),
          ),
        ),
        body: RefreshIndicator(
          color: const Color(0xFFF97316),
          onRefresh: _refresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 100.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Greeting Section
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFF7ED),
                          Color(0xFFFFEDD5),
                          Color(0xFFFED7AA),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: const Color(0xFFF97316),
                              child: _studentName.isNotEmpty
                                  ? Text(
                                      _studentName.substring(0, 1),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontFamily: 'IBM Plex Sans Arabic',
                                        fontWeight: FontWeight.bold,
                                      ),
                                    )
                                  : const Icon(Icons.person, color: Colors.white, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _studentName.isNotEmpty ? 'مرحباً، $_studentName' : 'مرحباً',
                                style: const TextStyle(
                                  fontFamily: 'IBM Plex Sans Arabic',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1C1917),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'قدم مشكلتك أو استفسارك واحصل على مساعدة أولية وتابع الطلب من مكان واحد.',
                          style: TextStyle(
                            fontFamily: 'IBM Plex Sans Arabic',
                            fontSize: 14,
                            height: 1.5,
                            color: Color(0xFF57534E),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Our Services Section
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.0),
                  child: Text(
                    'خدماتنا',
                    style: TextStyle(
                      fontFamily: 'IBM Plex Sans Arabic',
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1C1917),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: _isLoadingDepartments
                      ? const Center(
                          child: CircularProgressIndicator(color: Color(0xFFF97316)),
                        )
                      : _departmentsError != null
                          ? Center(
                              child: Column(
                                children: [
                                  Text(
                                    _departmentsError!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontFamily: 'IBM Plex Sans Arabic',
                                      color: Color(0xFF57534E),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _loadDepartments,
                                    child: const Text(
                                      'إعادة المحاولة',
                                      style: TextStyle(
                                        fontFamily: 'IBM Plex Sans Arabic',
                                        color: Color(0xFFC2410C),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : Column(
                              children: _departments.map((dept) {
                                final String name = dept['name'] as String;
                                final String description = dept['description'] as String;
                                final IconData icon = dept['icon'] as IconData;

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12.0),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: const Color(0xFFF1E7DD)),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 48,
                                        height: 48,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Color(0xFFFFEDD5),
                                        ),
                                        child: Icon(
                                          icon,
                                          color: const Color(0xFFC2410C),
                                          size: 24,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              name,
                                              style: const TextStyle(
                                                fontFamily: 'IBM Plex Sans Arabic',
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF1C1917),
                                              ),
                                            ),
                                            if (description.isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text(
                                                description,
                                                style: const TextStyle(
                                                  fontFamily: 'IBM Plex Sans Arabic',
                                                  fontSize: 14,
                                                  color: Color(0xFF78716C),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                ),
                const SizedBox(height: 24),

                // How It Works Section
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.0),
                  child: Text(
                    'كيف يعمل؟',
                    style: TextStyle(
                      fontFamily: 'IBM Plex Sans Arabic',
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1C1917),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFF1E7DD)),
                    ),
                    child: Column(
                      children: [
                        _buildStepItem(1, 'صف طلبك', 'اشرح مشكلتك أو استفسارك بوضوح.'),
                        _buildStepDivider(),
                        _buildStepItem(2, 'اختر القسم', 'حدد القسم المسؤول عن طلبك.'),
                        _buildStepDivider(),
                        _buildStepItem(3, 'تابع طلبك', 'ابقَ على اطلاع بحالة طلبك في أي وقت.'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
        bottomNavigationBar: const _CustomBottomNavBar(activeTabIndex: 0),
      ),
    );
  }

  Widget _buildStepItem(int number, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: Color(0xFFFFEDD5),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              '$number',
              style: const TextStyle(
                fontFamily: 'IBM Plex Sans Arabic',
                fontWeight: FontWeight.bold,
                color: Color(0xFFC2410C),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'IBM Plex Sans Arabic',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1C1917),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontFamily: 'IBM Plex Sans Arabic',
                  fontSize: 14,
                  color: Color(0xFF57534E),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepDivider() {
    return Padding(
      padding: const EdgeInsets.only(right: 16.0, top: 4, bottom: 4),
      child: Container(
        height: 24,
        width: 2,
        color: const Color(0xFFFFEDD5),
      ),
    );
  }
}

// Bottom Navigation Bar with Integrated Add Button and Fully Functional Navigation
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
            // Home Tab
            _buildNavItem(
              context: context,
              icon: Icons.home,
              label: 'الرئيسية',
              isActive: activeTabIndex == 0,
              onTap: () {
                if (activeTabIndex != 0) {
                  Navigator.pushReplacementNamed(context, '/home');
                } else {
                  // If already on Home, scroll to top or refresh behavior
                  Scrollable.ensureVisible(
                    context,
                    alignment: 0,
                    duration: const Duration(milliseconds: 300),
                  );
                }
              },
            ),
            // My Requests Tab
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
            // Add New Request Tab (Integrated inside the bottom bar)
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
            // Profile Tab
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
