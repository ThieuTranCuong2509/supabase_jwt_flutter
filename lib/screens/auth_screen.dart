import 'package:flutter/material.dart';
import 'package:safekid_core/base/base_screen.dart';
import 'package:safekid_core/components/buttons/core_button.dart';
import 'package:safekid_core/components/dialogs/core_dialog.dart';
import 'package:safekid_core/components/forms/core_form.dart';
import 'package:safekid_core/components/typography/core_text.dart';
import 'package:safekid_core/constants/theme/color_constants.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: 'demo@trancuong.dev');
  final _passwordController = TextEditingController(text: 'Test@123456');

  bool _isSignUp = false;
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final auth = Supabase.instance.client.auth;
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      if (_isSignUp) {
        final response = await auth.signUp(email: email, password: password);
        if (!mounted) return;
        if (response.session == null) {
          OneUiDialog.showDialogByType(
            context: context,
            type: dialogSuccess,
            title: 'Đăng ký thành công',
            content:
                'Vui lòng kiểm tra email để xác nhận tài khoản trước khi đăng nhập.',
          );
        }
      } else {
        await auth.signInWithPassword(email: email, password: password);
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      OneUiDialog.showDialogByType(
        context: context,
        type: dialogError,
        title: 'Lỗi xác thực',
        content: e.message,
      );
    } catch (e) {
      if (!mounted) return;
      OneUiDialog.showDialogByType(
        context: context,
        type: dialogError,
        title: 'Lỗi',
        content: e.toString(),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BaseScreen(
      title: _isSignUp ? 'Đăng ký Supabase' : 'Đăng nhập Supabase',
      hideLeftIcon: true,
      resizeToAvoidBottomInset: true,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFCFDAEC)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OneUiText.textWidget(
                      title: 'Supabase Project: ${SupabaseConfig.projectRef}',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: ColorApp.brand,
                    ),
                    const SizedBox(height: 6),
                    OneUiText.textWidget(
                      title: SupabaseConfig.supabaseUrl,
                      fontSize: 12,
                      color: ColorApp.color7D8798,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              OneUiTextFormField(
                title: 'Email',
                isRequired: true,
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                hintText: 'you@example.com',
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vui lòng nhập email';
                  }
                  if (!value.contains('@')) {
                    return 'Email không hợp lệ';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              OneUiTextFormField(
                title: 'Mật khẩu',
                isRequired: true,
                controller: _passwordController,
                obscureText: _obscurePassword,
                hintText: 'Tối thiểu 6 ký tự',
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_off : Icons.visibility,
                    color: ColorApp.color7D8798,
                  ),
                  onPressed: () {
                    setState(() => _obscurePassword = !_obscurePassword);
                  },
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Vui lòng nhập mật khẩu';
                  }
                  if (value.length < 6) {
                    return 'Mật khẩu cần ít nhất 6 ký tự';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              OneUiButton(
                text: _isLoading
                    ? 'Đang xử lý...'
                    : (_isSignUp ? 'Tạo tài khoản' : 'Đăng nhập & Lấy JWT'),
                height: 48,
                borderRadius: BorderRadius.circular(10),
                onPress: _isLoading ? () {} : _submit,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _isLoading
                    ? null
                    : () => setState(() => _isSignUp = !_isSignUp),
                child: OneUiText.textWidget(
                  title: _isSignUp
                      ? 'Đã có tài khoản? Đăng nhập'
                      : 'Chưa có tài khoản? Đăng ký mới',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: ColorApp.brand,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
