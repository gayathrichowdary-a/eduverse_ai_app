
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'manage_schools.dart';
import 'manage_teachers.dart';
import 'manage_students.dart';
import 'system_reports.dart';
import 'platform_settings.dart';
import 'global_analytics.dart';
import 'tenant_client_hub.dart';
import 'infra_compiler.dart';
import 'cms_bank.dart';
import 'portal_code_generator.dart';
import 'management_approval_screen.dart';

// Soft card shadow used across the dashboard.
final List<BoxShadow> _softShadow = [
  BoxShadow(
    color: const Color(0xFF0B2F63).withValues(alpha: 0.06),
    blurRadius: 16,
    offset: const Offset(0, 6),
  ),
];

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  static const Color navy = Color(0xFF0B2F63);
  static const Color subtitleBlue = Color(0xFF4D86AD);
  static const Color brandRed = Color(0xFFEF3340);
  static const Color yellow = Color(0xFFFFD52E);

  final SupabaseClient _supabase = Supabase.instance.client;

  int schoolCount = 0;
  int teacherCount = 0;
  int studentCount = 0;
  bool isLoadingStats = true;

  @override
  void initState() {
    super.initState();
    _fetchLiveStats();
  }

  // ============================================================
  // FETCH REAL STATS FROM SUPABASE PROFILES TABLE
  // ============================================================

  Future<void> _fetchLiveStats() async {
    if (mounted) {
      setState(() => isLoadingStats = true);
    }

    try {
      final studentsRes = await _supabase
          .from('profiles')
          .select('id')
          .ilike('role', 'student');

      final teachersRes = await _supabase
          .from('profiles')
          .select('id')
          .ilike('role', 'teacher');

      final schoolsRes = await _supabase
          .from('profiles')
          .select('id')
          .ilike('role', 'school');

      if (mounted) {
        setState(() {
          studentCount = (studentsRes as List).length;
          teacherCount = (teachersRes as List).length;
          schoolCount = (schoolsRes as List).length;
          isLoadingStats = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoadingStats = false);
      }
    }
  }

  // ============================================================
  // NAVIGATION FUNCTIONS
  // ============================================================

  void _openManageSchools(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ManageSchools(),
      ),
    );
  }

  void _openManageTeachers(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ManageTeachers(),
      ),
    );
  }

  // NEW: MANAGEMENT CONTENT APPROVAL
  void _openManagementApproval(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ManagementApprovalScreen(),
      ),
    );
  }

  void _openManageStudents(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ManageStudents(),
      ),
    );
  }

  void _openSystemReports(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SystemReports(),
      ),
    );
  }

  void _openPlatformSettings(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const PlatformSettings(),
      ),
    );
  }

  void _openGlobalAnalytics(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const GlobalAnalyticsScreen(),
      ),
    );
  }

  void _openTenantClientHub(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const TenantClientHubScreen(),
      ),
    );
  }

  void _openInfraCompiler(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const InfraCompilerScreen(),
      ),
    );
  }

  void _openCmsBank(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CmsBankScreen(),
      ),
    );
  }

  void _openPortalCodeGenerator(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const PortalCodeGeneratorScreen(),
      ),
    );
  }

  // ============================================================
  // LOGOUT
  // ============================================================

  Future<void> _confirmLogout(BuildContext context) async {
    final bool? shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Log out?',
          style: TextStyle(
            color: navy,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: navy),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Log out',
              style: TextStyle(
                color: Color(0xFFF12C68),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (shouldLogout == true && context.mounted) {
      await Supabase.instance.client.auth.signOut();

      if (!context.mounted) return;

      Navigator.of(context).pushNamedAndRemoveUntil(
        '/login',
        (route) => false,
      );
    }
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F5FD),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // ==================================================
              // HEADER
              // ==================================================

              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(28),
                    bottomRight: Radius.circular(28),
                  ),
                  boxShadow: _softShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0EEFB),
                            borderRadius: BorderRadius.circular(26),
                          ),
                          child: const Icon(
                            Icons.account_balance,
                            color: Color(0xFF4F46E5),
                          ),
                        ),

                        const SizedBox(width: 14),

                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Admin Console",
                                style: TextStyle(
                                  color: navy,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                "System-wide overview",
                                style: TextStyle(
                                  color: Color(0xFF7B8798),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),

                        IconButton(
                          onPressed: _fetchLiveStats,
                          tooltip: 'Refresh live stats',
                          icon: const Icon(
                            Icons.refresh_rounded,
                            color: navy,
                          ),
                        ),

                        IconButton(
                          onPressed: () => _confirmLogout(context),
                          tooltip: 'Log out',
                          icon: const Icon(
                            Icons.logout_rounded,
                            color: navy,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    // LIVE STAT CARDS

                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            label: "Schools",
                            value: isLoadingStats ? "..." : "$schoolCount",
                            color: yellow,
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: _StatCard(
                            label: "Teachers",
                            value: isLoadingStats ? "..." : "$teacherCount",
                            color: yellow,
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: _StatCard(
                            label: "Students",
                            value: isLoadingStats ? "..." : "$studentCount",
                            color: yellow,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // ==================================================
              // MODULE LIST
              // ==================================================

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Manage Platform",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),

                    const SizedBox(height: 14),

                    // 1. MANAGE SCHOOLS

                    _AdminModuleTile(
                      icon: Icons.business_rounded,
                      color: const Color(0xFF58C7F3),
                      title: "Manage Schools",
                      subtitle: "Add, edit, or remove schools",
                      onTap: () => _openManageSchools(context),
                    ),

                    const SizedBox(height: 14),

                    // 2. MANAGE TEACHERS

                    _AdminModuleTile(
                      icon: Icons.psychology_rounded,
                      color: const Color(0xFFF12C68),
                      title: "Manage Teachers",
                      subtitle: "Approve and oversee teacher accounts",
                      onTap: () => _openManageTeachers(context),
                    ),

                    const SizedBox(height: 14),

                    // 3. MANAGEMENT APPROVAL

                    _AdminModuleTile(
                      icon: Icons.fact_check_rounded,
                      color: const Color(0xFF7E57C2),
                      title: "Management Approval",
                      subtitle:
                          "Review and finalise teacher-uploaded content",
                      onTap: () => _openManagementApproval(context),
                    ),

                    const SizedBox(height: 14),

                    // 4. MANAGE STUDENTS

                    _AdminModuleTile(
                      icon: Icons.groups_rounded,
                      color: const Color(0xFF57B97A),
                      title: "Manage Students",
                      subtitle: "View and manage student accounts",
                      onTap: () => _openManageStudents(context),
                    ),

                    const SizedBox(height: 14),

                    // 5. SYSTEM REPORTS

                    _AdminModuleTile(
                      icon: Icons.bar_chart_rounded,
                      color: const Color(0xFFF7C948),
                      title: "System Reports",
                      subtitle: "Platform-wide usage and performance",
                      onTap: () => _openSystemReports(context),
                    ),

                    const SizedBox(height: 14),

                    // 6. PLATFORM SETTINGS

                    _AdminModuleTile(
                      icon: Icons.settings_rounded,
                      color: const Color(0xFF9BE3A6),
                      title: "Platform Settings",
                      subtitle: "Configure global app settings",
                      onTap: () => _openPlatformSettings(context),
                    ),

                    const SizedBox(height: 14),

                    // 7. GLOBAL ANALYTICS

                    _AdminModuleTile(
                      icon: Icons.analytics_rounded,
                      color: const Color(0xFF7E57C2),
                      title: "Global Analytics",
                      subtitle: "View system-wide analytics and insights",
                      onTap: () => _openGlobalAnalytics(context),
                    ),

                    const SizedBox(height: 14),

                    // 8. TENANT CLIENT HUB

                    _AdminModuleTile(
                      icon: Icons.hub_rounded,
                      color: const Color(0xFF26A69A),
                      title: "Tenant Client Hub",
                      subtitle: "Manage tenant and client operations",
                      onTap: () => _openTenantClientHub(context),
                    ),

                    const SizedBox(height: 14),

                    // 9. INFRA COMPILER

                    _AdminModuleTile(
                      icon: Icons.build_circle_rounded,
                      color: const Color(0xFF5C6BC0),
                      title: "Infra Compiler",
                      subtitle: "Configure and manage infrastructure",
                      onTap: () => _openInfraCompiler(context),
                    ),

                    const SizedBox(height: 14),

                    // 10. CMS BANK

                    _AdminModuleTile(
                      icon: Icons.account_balance_rounded,
                      color: const Color(0xFFEC407A),
                      title: "CMS Bank",
                      subtitle: "Manage CMS resources and services",
                      onTap: () => _openCmsBank(context),
                    ),

                    const SizedBox(height: 14),

                    // 11. PORTAL CODE GENERATOR

                    _AdminModuleTile(
                      icon: Icons.code_rounded,
                      color: const Color(0xFF42A5F5),
                      title: "Portal Code Generator",
                      subtitle: "Generate portal code and configurations",
                      onTap: () => _openPortalCodeGenerator(context),
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ================================================================
// STAT CARD
// ================================================================

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 14,
        horizontal: 8,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F5FD),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE6E2F7),
          width: 1.2,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF0B2F63),
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF7B8798),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ================================================================
// ADMIN MODULE TILE
// ================================================================

class _AdminModuleTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AdminModuleTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  static const Color navy = Color(0xFF0B2F63);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFFE6E2F7),
            width: 1.2,
          ),
          boxShadow: _softShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF7B8798),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: navy,
            ),
          ],
        ),
      ),
    );
  }
}
