import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:test_app/services/auth_service.dart';

class PhoneAuthScreen extends StatefulWidget {
  const PhoneAuthScreen({super.key});

  @override
  State<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends State<PhoneAuthScreen> {
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();
  String? _verificationId;
  bool _isCodeSent = false;
  bool _isLoading = false;
  String _errorMessage = '';
  String _phoneNumber = '';

  // Format Iraqi phone numbers
  String _formatIraqiPhone(String input) {
    // Remove all non-digit characters
    String digits = input.replaceAll(RegExp(r'[^0-9]'), '');

    // Format based on common Iraqi patterns
    if (digits.startsWith('0')) {
      return '+964${digits.substring(1)}';
    } else if (digits.startsWith('964')) {
      return '+$digits';
    }
    return '+964$digits';
  }

  // Validate Iraqi phone number format
  bool _isValidIraqiPhone(String phone) {
    // Pattern for Iraqi mobile numbers: +964 followed by 7, 7, or 7 then 8 digits
    final regex = RegExp(r'^\+964(7\d{9})$');
    return regex.hasMatch(phone);
  }

  Future<void> _verifyPhoneNumber() async {
    // Format and validate phone number
    final rawPhone = _phoneController.text.trim();
    if (rawPhone.isEmpty) {
      setState(() => _errorMessage = 'الرجاء إدخال رقم الهاتف');
      return;
    }

    final formattedPhone = _formatIraqiPhone(rawPhone);
    if (!_isValidIraqiPhone(formattedPhone)) {
      setState(() => _errorMessage = 'رقم غير صحيح. مثال: 7901234567');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      await Provider.of<AuthService>(context, listen: false)
          .verifyPhoneNumber(formattedPhone);

      setState(() {
        _isCodeSent = true;
        _phoneNumber = formattedPhone;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().contains('BILLING_NOT_ENABLED')
            ? 'تم تجاوز الحد اليومي. الرجاء تفعيل الفواتير في Firebase'
            : 'خطأ في المصادقة: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  Future<void> _verifyCode() async {
    if (_codeController.text.isEmpty) {
      setState(() => _errorMessage = 'الرجاء إدخال رمز التحقق');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      await Provider.of<AuthService>(context, listen: false)
          .signInWithPhoneCode(_codeController.text);

      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _resendCode() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      await Provider.of<AuthService>(context, listen: false)
          .resendSmsCode(_phoneNumber);
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Phone Authentication')),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!_isCodeSent) ...[
                const Text(
                  'أدخل رقم هاتفك مع رمز الدولة',
                  style: TextStyle(fontSize: 18),
                  textAlign: TextAlign.right,
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'رقم الهاتف',
                    prefix: const Padding(
                      padding: EdgeInsets.only(right: 8.0),
                      child: Text('+964'),
                    ),
                    border: const OutlineInputBorder(),
                    hintText: '7901234567',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => _phoneController.clear(),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'مثال: 7901234567, 07801234567, أو 9647901234567',
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                  textAlign: TextAlign.right,
                ),
              ] else ...[
                Text(
                  'تم إرسال الرمز إلى $_phoneNumber',
                  style: const TextStyle(fontSize: 16),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                const Text(
                  'أدخل رمز التحقق المرسل إلى هاتفك',
                  style: TextStyle(fontSize: 18),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _codeController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(
                    labelText: 'رمز التحقق',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: _isLoading ? null : _resendCode,
                  child: const Text('إعادة إرسال الرمز'),
                ),
              ],
              const SizedBox(height: 20),
              if (_errorMessage.isNotEmpty)
                Text(
                  _errorMessage,
                  style: const TextStyle(color: Colors.red),
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _isLoading
                    ? null
                    : _isCodeSent
                        ? _verifyCode
                        : _verifyPhoneNumber,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(_isCodeSent ? 'تحقق' : 'إرسال رمز التحقق'),
              ),
              const SizedBox(height: 20),
              if (_isCodeSent)
                TextButton(
                  onPressed: () => setState(() {
                    _isCodeSent = false;
                    _codeController.clear();
                  }),
                  child: const Text('تغيير رقم الهاتف'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    super.dispose();
  }
}
