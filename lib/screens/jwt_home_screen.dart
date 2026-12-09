import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:safekid_core/base/base_screen.dart';
import 'package:safekid_core/components/buttons/core_button.dart';
import 'package:safekid_core/components/dialogs/core_dialog.dart';
import 'package:safekid_core/components/forms/core_form.dart';
import 'package:safekid_core/components/typography/core_text.dart';
import 'package:safekid_core/constants/theme/color_constants.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../network/supabase_dio_client.dart';
import '../services/jwt_service.dart';

class JwtHomeScreen extends StatefulWidget {
  const JwtHomeScreen({super.key, required this.session});

  final Session session;

  @override
  State<JwtHomeScreen> createState() => _JwtHomeScreenState();
}

class _JwtHomeScreenState extends State<JwtHomeScreen> {
  bool _isRefreshing = false;
  bool _isLoadingJwks = false;
  bool _isCallingDio = false;
  Map<String, dynamic>? _jwks;
  Map<String, dynamic>? _dioUserResponse;

  Future<void> _refreshSession() async {
    setState(() => _isRefreshing = true);
    try {
      await Supabase.instance.client.auth.refreshSession();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã làm mới JWT session thành công')),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      OneUiDialog.showDialogByType(
        context: context,
        type: dialogError,
        title: 'Lỗi làm mới session',
        content: e.message,
      );
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  Future<void> _loadJwks() async {
    setState(() => _isLoadingJwks = true);
    try {
      final result = await JwtService.fetchJwks();
      if (!mounted) return;
      setState(() => _jwks = result);
    } catch (e) {
      if (!mounted) return;
      OneUiDialog.showDialogByType(
        context: context,
        type: dialogError,
        title: 'Lỗi tải JWKS',
        content: e.toString(),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoadingJwks = false);
      }
    }
  }

  Future<void> _callDioUserApi() async {
    setState(() => _isCallingDio = true);
    try {
      final result = await SupabaseDioClient.instance.fetchCurrentUser();
      if (!mounted) return;
      setState(() => _dioUserResponse = result);
    } on Exception catch (e) {
      if (!mounted) return;
      OneUiDialog.showDialogByType(
        context: context,
        type: dialogError,
        title: 'Lỗi gọi API qua Dio',
        content: e.toString(),
      );
    } finally {
      if (mounted) {
        setState(() => _isCallingDio = false);
      }
    }
  }

  Future<void> _signOut() async {
    await Supabase.instance.client.auth.signOut();
  }

  void _copyValue(String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Đã copy $label')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accessToken = widget.session.accessToken;
    final refreshToken = widget.session.refreshToken ?? '';
    final user = widget.session.user;

    JwtTokenDetails? decoded;
    String? decodeError;
    try {
      decoded = JwtService.decode(accessToken);
    } catch (e) {
      decodeError = e.toString();
    }

    const encoder = JsonEncoder.withIndent('  ');

    return BaseScreen(
      title: 'Supabase JWT Inspector',
      hideLeftIcon: true,
      actions: [
        IconButton(
          tooltip: 'Đăng xuất',
          icon: const Icon(Icons.logout, color: Colors.white),
          onPressed: _signOut,
        ),
      ],
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSectionCard(
              title: 'Thông tin phiên đăng nhập',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _kvRow('Project Ref', SupabaseConfig.projectRef),
                  _kvRow('User ID', user.id),
                  _kvRow('Email', user.email ?? '-'),
                  _kvRow('Role', decoded?.role ?? user.role ?? '-'),
                  _kvRow('Algorithm', decoded?.algorithm ?? '-'),
                  _kvRow('Key ID (kid)', decoded?.keyId ?? '-'),
                  _kvRow(
                    'Hết hạn (UTC)',
                    decoded?.expiresAt?.toIso8601String() ?? '-',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OneUiButton(
                    text: _isRefreshing ? 'Đang làm mới...' : 'Refresh JWT',
                    height: 44,
                    borderRadius: BorderRadius.circular(10),
                    onPress: _isRefreshing ? () {} : _refreshSession,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OneUiButton(
                    text: _isLoadingJwks ? 'Đang tải...' : 'Fetch JWKS',
                    height: 44,
                    backgroundColor: const Color(0xFF1F3A60),
                    borderRadius: BorderRadius.circular(10),
                    onPress: _isLoadingJwks ? () {} : _loadJwks,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            OneUiButton(
              text: _isCallingDio
                  ? 'Đang gọi /auth/v1/user...'
                  : 'Test Dio Interceptor (/auth/v1/user)',
              height: 44,
              backgroundColor: const Color(0xFF0E7C66),
              borderRadius: BorderRadius.circular(10),
              onPress: _isCallingDio ? () {} : _callDioUserApi,
            ),
            const SizedBox(height: 14),
            OneUiForm(
              title: 'Access Token (JWT)',
              isReadOnly: true,
              padding: const EdgeInsets.all(12),
              contentWidget: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(
                    accessToken,
                    style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => _copyValue('Access Token', accessToken),
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Copy JWT'),
                    ),
                  ),
                ],
              ),
            ),
            if (refreshToken.isNotEmpty) ...[
              const SizedBox(height: 14),
              OneUiForm(
                title: 'Refresh Token',
                isReadOnly: true,
                padding: const EdgeInsets.all(12),
                contentWidget: Row(
                  children: [
                    Expanded(
                      child: SelectableText(
                        refreshToken,
                        style: const TextStyle(
                          fontSize: 12,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () =>
                          _copyValue('Refresh Token', refreshToken),
                      icon: const Icon(Icons.copy, size: 18),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            if (decodeError != null)
              _buildSectionCard(
                title: 'Lỗi giải mã JWT',
                child: OneUiText.textWidget(
                  title: decodeError,
                  color: ColorApp.colorFF0000,
                ),
              )
            else if (decoded != null) ...[
              _buildSectionCard(
                title: 'JWT Header',
                child: SelectableText(
                  encoder.convert(decoded.header),
                  style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                ),
              ),
              const SizedBox(height: 14),
              _buildSectionCard(
                title: 'JWT Payload (Claims)',
                child: SelectableText(
                  encoder.convert(decoded.payload),
                  style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                ),
              ),
            ],
            if (_dioUserResponse != null) ...[
              const SizedBox(height: 14),
              _buildSectionCard(
                title: 'Dio Interceptor Response (/auth/v1/user)',
                child: SelectableText(
                  encoder.convert(_dioUserResponse),
                  style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                ),
              ),
            ],
            if (_jwks != null) ...[
              const SizedBox(height: 14),
              _buildSectionCard(
                title: 'Supabase Public JWKS',
                child: SelectableText(
                  encoder.convert(_jwks),
                  style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                ),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFCFDAEC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OneUiText.textWidget(
            title: title,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: ColorApp.textDefault,
          ),
          const Divider(height: 18),
          child,
        ],
      ),
    );
  }

  Widget _kvRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: OneUiText.textWidget(
              title: label,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: ColorApp.color7D8798,
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontSize: 12, color: ColorApp.textDefault),
            ),
          ),
        ],
      ),
    );
  }
}
