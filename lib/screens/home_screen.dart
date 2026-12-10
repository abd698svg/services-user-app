import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/app_theme.dart';
import '../core/convex_bottom_nav_bar.dart';
import '../core/helpers.dart';
import '../core/app_header.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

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
      final response = await Api.get('/user')
          .timeout(const Duration(seconds: 10));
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
      final response = await Api.get('/departments')
          .timeout(const Duration(seconds: 10));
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
        appBar: AppHeader(
          title: _studentName.isNotEmpty ? 'مرحباً، $_studentName' : 'مرحباً',
          subtitle: 'Smart Service Request',
          trailing: AppHeaderAvatar(name: _studentName),
        ),
        body: RefreshIndicator(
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
                          AppColors.primarySoft,
                          AppColors.priorityMedium,
                          AppColors.priorityHigh,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: AppColors.primary,
                              child: _studentName.isNotEmpty
                                  ? Text(
                                      _studentName.substring(0, 1),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge
                                          ?.copyWith(
                                            color: AppColors.surface,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    )
                                  : const Icon(
                                      Icons.person,
                                      color: AppColors.surface,
                                      size: 20,
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _studentName.isNotEmpty
                                    ? 'مرحباً، $_studentName'
                                    : 'مرحباً',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'قدم مشكلتك أو استفسارك واحصل على مساعدة أولية وتابع الطلب من مكان واحد.',
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Our Services Section
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.0),
                  child: Text('خدماتنا'),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: _isLoadingDepartments
                      ? const Center(child: CircularProgressIndicator())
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
                            final String description =
                                dept['description'] as String;
                            final IconData icon = dept['icon'] as IconData;

                            return Container(
                              margin: const EdgeInsets.only(bottom: 12.0),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.card,
                                ),
                                border: const Border.fromBorderSide(
                                  AppBorders.outline,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.primarySoft,
                                    ),
                                    child: Icon(
                                      icon,
                                      color: AppColors.statusNew,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        if (description.isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            description,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium,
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
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'كيف يعمل؟',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ثلاث خطوات بسيطة لإنجاز طلبك',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: const _HowItWorksSection(),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
        bottomNavigationBar: const AppConvexNavBar(activeTabIndex: 0),
      ),
    );
  }
}

class _HowItWorksSection extends StatefulWidget {
  const _HowItWorksSection();

  @override
  State<_HowItWorksSection> createState() => _HowItWorksSectionState();
}

class _HowItWorksSectionState extends State<_HowItWorksSection>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _didConfigureAnimation = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didConfigureAnimation) return;
    _didConfigureAnimation = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Animation<double> _stepAnimation(int index) {
    final start = index * 80 / 460;
    final end = ((index * 80 + 300) / 460).clamp(0.0, 1.0).toDouble();
    return CurvedAnimation(
      parent: _controller,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
  }

  Widget _buildAnimatedStep(int index, Widget child) {
    final animation = _stepAnimation(index);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        return Opacity(
          opacity: animation.value,
          child: Transform.translate(
            offset: Offset(0, 12 * (1 - animation.value)),
            child: child,
          ),
        );
      },
    );
  }

  Widget _buildStepItem(
    int number,
    String title,
    String subtitle,
    IconData icon,
  ) {
    final isFirst = number == 1;
    final circleColor = isFirst
        ? AppColors.primary
        : AppColors.primarySoft;
    final foregroundColor = isFirst
        ? AppColors.ink
        : AppColors.statusNew;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 72),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        textDirection: TextDirection.rtl,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: circleColor,
              shape: BoxShape.circle,
              border: const Border.fromBorderSide(AppBorders.outline),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: foregroundColor),
                Text(
                  '$number',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: foregroundColor,
                        height: 1,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: const Border.fromBorderSide(AppBorders.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              Positioned(
                top: 36,
                bottom: 36,
                right: 19,
                child: Container(
                  width: 2,
                  color: AppColors.primary.withValues(alpha: 0.45),
                ),
              ),
              Column(
                children: [
                  _buildAnimatedStep(
                    0,
                    _buildStepItem(
                      1,
                      'صف طلبك',
                      'اشرح مشكلتك أو استفسارك بوضوح.',
                      Icons.edit_note_rounded,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildAnimatedStep(
                    1,
                    _buildStepItem(
                      2,
                      'اختر القسم',
                      'حدد القسم المسؤول عن طلبك.',
                      Icons.apartment_rounded,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildAnimatedStep(
                    2,
                    _buildStepItem(
                      3,
                      'تابع طلبك',
                      'ابقَ على اطلاع بحالة طلبك في أي وقت.',
                      Icons.track_changes_rounded,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => Navigator.pushNamed(context, '/new_request'),
            icon: const Icon(Icons.add_rounded),
            label: const Text('ابدأ طلباً جديداً'),
          ),
        ],
      ),
    );
  }
}
