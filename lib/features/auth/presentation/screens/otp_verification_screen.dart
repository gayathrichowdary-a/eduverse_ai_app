
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;
import 'package:http/http.dart' as http;

import '../../../../state/locale_controller.dart';
import '../../domain/auth_models.dart';
import 'auth_success_screen.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String role;
  final String email;
  final Map<String, dynamic> profileData;
  final LocaleController localeController;

  const OtpVerificationScreen({
    super.key,
    required this.role,
    required this.email,
    required this.profileData,
    required this.localeController,
  });

  @override
  State<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  static const Color brandRed = Color(0xFFEF3340);
  static const Color navy = Color(0xFF1D3B64);
  static const Color subtitleBlue = Color(0xFF4D86AD);
  static const Color green = Color(0xFF1D9445);

  final List<TextEditingController> otpControllers =
      List.generate(6, (_) => TextEditingController());

  final List<FocusNode> otpFocusNodes =
      List.generate(6, (_) => FocusNode());

  final SupabaseClient _supabase = Supabase.instance.client;

  bool isVerifying = false;
  bool isResending = false;

  @override
  void dispose() {
    for (final controller in otpControllers) {
      controller.dispose();
    }

    for (final node in otpFocusNodes) {
      node.dispose();
    }

    super.dispose();
  }

  UserRole _resolveRole(String roleStr) {
    final normalizedRole = roleStr
        .trim()
        .toLowerCase()
        .replaceAll(' ', '')
        .replaceAll('_', '')
        .replaceAll('-', '');

    switch (normalizedRole) {
      case 'student':
        return UserRole.student;
      case 'parent':
        return UserRole.parent;
      case 'teacher':
        return UserRole.teacher;
      case 'school':
        return UserRole.school;
      case 'admin':
        return UserRole.admin;
      default:
        throw FormatException(
          'Invalid user role received: "$roleStr". '
          'Please select your role again.',
        );
    }
  }

  Future<void> _verifyOtp() async {
    if (isVerifying) return;

    final otp = otpControllers.map((c) => c.text.trim()).join();

    if (otp.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter all 6 digits'),
        ),
      );
      return;
    }

    setState(() => isVerifying = true);

    try {
      // Get role from LoginScreen and profile data.
      final screenRole = widget.role.trim();
      final profileRole =
          (widget.profileData['role'] ?? '').toString().trim();

      // Both values should normally match.
      if (screenRole.isNotEmpty &&
          profileRole.isNotEmpty &&
          _resolveRole(screenRole) != _resolveRole(profileRole)) {
        throw FormatException(
          'Role mismatch: Login selected $screenRole '
          'but profile contains $profileRole.',
        );
      }

      final roleToUse =
          screenRole.isNotEmpty ? screenRole : profileRole;

      final UserRole resolvedRole = _resolveRole(roleToUse);

      debugPrint('========== EDUVERSE OTP DEBUG ==========');
      debugPrint('LOGIN SCREEN ROLE: $screenRole');
      debugPrint('PROFILE DATA ROLE: $profileRole');
      debugPrint('FINAL ROLE: ${resolvedRole.key}');

      // Verify OTP.
      final AuthResponse response =
          await _supabase.auth.verifyOTP(
        email: widget.email,
        token: otp,
        type: OtpType.email,
      );

      final User? user =
          response.user ?? _supabase.auth.currentUser;

      if (user == null) {
        throw const AuthException(
          'Verification failed. Invalid OTP code.',
        );
      }

      // Save the role in Supabase user metadata.
      try {
        await _supabase.auth.updateUser(
          UserAttributes(
            data: {'role': resolvedRole.key},
          ),
        );

        debugPrint(
          'USER METADATA ROLE SAVED: ${resolvedRole.key}',
        );
      } catch (e) {
        debugPrint('USER METADATA UPDATE ERROR: $e');
      }

      // Save the role in the profiles table.
      try {
        await _supabase.from('profiles').upsert({
          'id': user.id,
          'email': widget.email,
          'role': resolvedRole.key,
        });

        debugPrint(
          'DATABASE PROFILE ROLE SAVED: ${resolvedRole.key}',
        );
      } catch (e) {
        debugPrint('PROFILE DATABASE ERROR: $e');
      }

      // Get the current access token for the Go API request.
      final accessToken =
          _supabase.auth.currentSession?.accessToken;

      if (accessToken == null || accessToken.isEmpty) {
        throw const AuthException(
          'Access token not found. Please sign in again.',
        );
      }

      // Check Go backend API.
      try {
        final apiResponse = await http.get(
          Uri.parse(
            'http://192.168.1.121:8080/api/v1/users/me',
          ),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
          },
        );

        debugPrint('GO API STATUS: ${apiResponse.statusCode}');
        debugPrint('GO API RESPONSE: ${apiResponse.body}');
      } catch (e) {
        debugPrint('GO API CONNECTION ERROR: $e');
      }

      if (!mounted) return;

      final displayName =
          user.email?.split('@').first ?? 'User';

      final authProfile = AuthProfile(
        displayName: displayName,
        identifier: widget.email,
      );

      // Create authenticated user with the resolved role.
      final authUser = AuthUser(
        id: user.id,
        name: displayName,
        identifier: widget.email,
        role: resolvedRole,
        profile: authProfile,
      );

      debugPrint(
        'FINAL NAVIGATION ROLE: ${authUser.role.key}',
      );
      debugPrint('========================================');

      // Navigate to role-based success screen.
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => AuthSuccessScreen(
            user: authUser,
            localeController: widget.localeController,
          ),
        ),
        (route) => false,
      );
    } on AuthException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Colors.redAccent,
        ),
      );

      _clearOtp();
    } on FormatException catch (e) {
      debugPrint('ROLE VALIDATION ERROR: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Colors.redAccent,
        ),
      );
    } catch (e) {
      debugPrint('OTP VERIFICATION ERROR: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Verification error: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );

      _clearOtp();
    } finally {
      if (mounted) {
        setState(() => isVerifying = false);
      }
    }
  }

  Future<void> _resendOtp() async {
    if (isResending) return;

    setState(() => isResending = true);

    try {
      await _supabase.auth.signInWithOtp(
        email: widget.email,
        shouldCreateUser: false,
      );

      if (!mounted) return;

      _clearOtp();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'A new 6-digit OTP has been sent to your email.',
          ),
          backgroundColor: green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not resend OTP: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isResending = false);
      }
    }
  }

  void _clearOtp() {
    for (final controller in otpControllers) {
      controller.clear();
    }

    if (otpFocusNodes.isNotEmpty) {
      FocusScope.of(context).requestFocus(otpFocusNodes[0]);
    }
  }

  void _onOtpChanged(String value, int index) {
    if (value.isNotEmpty && index < 5) {
      FocusScope.of(context).requestFocus(
        otpFocusNodes[index + 1],
      );
    }

    if (value.isEmpty && index > 0) {
      FocusScope.of(context).requestFocus(
        otpFocusNodes[index - 1],
      );
    }

    final otp = otpControllers.map((c) => c.text).join();

    if (otp.length == 6 && !isVerifying) {
      _verifyOtp();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.arrow_back,
                    color: navy,
                    size: 28,
                  ),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 30),
                      Container(
                        width: 110,
                        height: 110,
                        decoration: const BoxDecoration(
                          color: green,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.mark_email_read_outlined,
                          color: Colors.white,
                          size: 60,
                        ),
                      ),
                      const SizedBox(height: 30),
                      const Text(
                        'Verify Your Account',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: navy,
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Enter the 6-digit code sent to\n${widget.email}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: subtitleBlue,
                          fontSize: 16,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 36),
                      Row(
                        children: List.generate(6, (index) {
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                              ),
                              child: SizedBox(
                                height: 56,
                                child: TextField(
                                  controller: otpControllers[index],
                                  focusNode: otpFocusNodes[index],
                                  keyboardType: TextInputType.number,
                                  textAlign: TextAlign.center,
                                  maxLength: 1,
                                  style: const TextStyle(
                                    color: navy,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  onChanged: (value) =>
                                      _onOtpChanged(value, index),
                                  decoration: InputDecoration(
                                    counterText: '',
                                    filled: true,
                                    fillColor: const Color(0xFFF8FAFB),
                                    contentPadding: EdgeInsets.zero,
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius:
                                          BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFE9EDF0),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius:
                                          BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: brandRed,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 36),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed:
                              isVerifying ? null : _verifyOtp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: brandRed,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          child: isVerifying
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : const Text(
                                  'Verify',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Flexible(
                            child: Text(
                              "Didn't receive the code?",
                              style: TextStyle(
                                color: subtitleBlue,
                                fontSize: 15,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed:
                                isResending ? null : _resendOtp,
                            child: isResending
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: brandRed,
                                    ),
                                  )
                                : const Text(
                                    'Resend OTP',
                                    style: TextStyle(
                                      color: brandRed,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 20),
              child: Text(
                'Secure verification powered by EduVerse AI',
                style: TextStyle(
                  color: navy,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
