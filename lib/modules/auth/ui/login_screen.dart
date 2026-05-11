import 'package:flutter/material.dart';
import 'package:linkschool/modules/auth/provider/auth_provider.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/constants.dart';
import 'package:linkschool/modules/common/text_styles.dart';

import 'package:linkschool/modules/common/custom_toaster.dart';

import 'package:provider/provider.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback onLoginSuccess;
  final VoidCallback? onBack;
  final String schoolCode;
  final String? schoolName;

  const LoginScreen({
    super.key,
    required this.onLoginSuccess,
    required this.schoolCode,
    this.onBack,
    this.schoolName,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  static const double _inputHeight = 52;

  bool _obscurePassword = true;
  bool _isLoading = false;

  void _navigateBack() {
    // Use callback if provided, otherwise try Navigator.pop
    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _usernameFocus.dispose();
    _passwordFocus.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();

    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      setState(() => _isLoading = true);

      final username = _usernameController.text.trim();
      final password = _passwordController.text;
      final schoolCode = widget.schoolCode;

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      try {
        await authProvider.login(username, password, schoolCode);
        if (!mounted) return;
        widget.onLoginSuccess();
        CustomToaster.toastSuccess(context, 'Success', 'Login successful!');
      } catch (e) {
        if (!mounted) return;
        final message = e
            .toString()
            .replaceFirst('Exception: Login failed: Exception: ', '');
        CustomToaster.toastError(context, 'Error', message);
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _navigateBack();
      },
      child: Scaffold(
        body: Container(
          width: double.infinity,
          decoration: Constants.customScreenDec0ration(),
          child: Form(
            key: _formKey,
            child: Stack(
              children: [
                // 🔙 Back Button
                Positioned(
                  top: 120,
                  right: 300,
                  left: 0,
                  child: InkWell(
                    onTap: () => _navigateBack(),
                    child: Icon(Icons.arrow_back,
                        size: 25, color: AppColors.attCheckColor1),
                  ),
                ),

                // 🧩 Form
                Positioned(
                  top: 100,
                  right: 0,
                  left: 0,
                  child: _buildLoginForm(),
                ),
                if (_isLoading) _buildLoadingOverlay(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 68, 24, 16),
          child: Row(
            children: [
              Image.asset('assets/images/explore-images/ls-logo.png',
                  width: 20, height: 20),
              const SizedBox(width: 10),
              Text("Link",
                  style: AppTextStyles.normal700(
                      fontSize: 16, color: AppColors.aboutTitle)),
              Text("Skool",
                  style: AppTextStyles.normal700(
                      fontSize: 16, color: AppColors.bgXplore1)),
            ],
          ),
        ),

        // Titles
        Padding(
          padding: const EdgeInsets.only(top: 24, left: 10, right: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Get Started now",
                  style: AppTextStyles.normal700(
                      fontSize: 32, color: AppColors.bookText)),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 8),
                child: Text(
                  "Log in and simplify your school processes",
                  style: AppTextStyles.normal400(
                      fontSize: 14, color: AppColors.assessmentColor2),
                ),
              ),
              const SizedBox(height: 15),

              // ✅ Display Selected School
              if (widget.schoolName != null)
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  padding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.assessmentColor1,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.school, color: AppColors.aicircle, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.schoolName!,
                          style: AppTextStyles.normal500(
                              fontSize: 13, color: AppColors.bookText),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 10),

              // 🧍 Username
              TextFormField(
                controller: _usernameController,
                focusNode: _usernameFocus,
                style: AppTextStyles.normal500(
                  fontSize: 16,
                  color: AppColors.bookText,
                ),
                decoration: _inputDecoration('Enter Username'),
                validator: (value) => value == null || value.isEmpty
                    ? 'Please enter a username'
                    : null,
                onFieldSubmitted: (_) =>
                    FocusScope.of(context).requestFocus(_passwordFocus),
              ),
              const SizedBox(height: 20),

              // 🔒 Password
              TextFormField(
                controller: _passwordController,
                focusNode: _passwordFocus,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                style: AppTextStyles.normal500(
                  fontSize: 16,
                  color: AppColors.bookText,
                ),
                decoration: _inputDecoration(
                  'Enter Password',
                  suffixIcon: IconButton(
                    constraints: const BoxConstraints(
                      minHeight: _inputHeight,
                      minWidth: _inputHeight,
                    ),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: AppColors.assessmentColor2,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                validator: (value) => value == null || value.isEmpty
                    ? 'Please enter a password'
                    : null,
                onFieldSubmitted: (_) {
                  if (!_isLoading) _login();
                },
              ),
              const SizedBox(height: 30),

              _buildLoginButton(),
            ],
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration(String hintText, {Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: AppTextStyles.normal400(
        fontSize: 16,
        color: AppColors.assessmentColor2,
      ),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.92),
      isDense: true,
      constraints: const BoxConstraints(minHeight: _inputHeight),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 16,
      ),
      suffixIcon: suffixIcon,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: AppColors.assessmentColor2.withValues(alpha: 0.18),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: AppColors.aicircle.withValues(alpha: 0.65),
          width: 1.4,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.4),
      ),
    );
  }

  Widget _buildLoginButton() {
    return Container(
      width: double.infinity,
      height: 52,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _login,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.aicircle,
          disabledBackgroundColor: AppColors.aicircle.withValues(alpha: 0.55),
          elevation: 0,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(
          'Login',
          style: AppTextStyles.normal700(
            fontSize: 16,
            color: AppColors.assessmentColor1,
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Positioned.fill(
      child: AbsorbPointer(
        child: Container(
          color: Colors.black.withValues(alpha: 0.18),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppColors.aicircle),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Signing in...',
                    style: AppTextStyles.normal600(
                      fontSize: 15,
                      color: AppColors.bookText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
