import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/auth/model/registration.dart';
import 'package:aqvionai/features/auth/view/registration_screen.dart';
import 'package:aqvionai/features/auth/view_model/login_view_model.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_screen.dart';

const _pageColor = Color(0xFF0B0F1A);
const _brandColor = Color(0xFF0B111B);
const _cardColor = Color(0xFF14192B);
const _cardBorder = Color(0xFF262C45);
const _fieldBorder = Color(0xFF535A73);
const _accent = Color(0xFF8B7CF6);
const _mutedText = Color(0xFF9CA3B8);

class ServerLoginScreen extends ConsumerStatefulWidget {
  const ServerLoginScreen({super.key});

  @override
  ConsumerState<ServerLoginScreen> createState() => _ServerLoginScreenState();
}

class _ServerLoginScreenState extends ConsumerState<ServerLoginScreen> {
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool obscurePassword = true;

  Future<void> login() async {
    final loggedIn = await ref
        .read(loginViewModelProvider.notifier)
        .login(usernameController.text, passwordController.text);
    if (!loggedIn || !mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const DashboardScreen()),
    );
  }

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(loginViewModelProvider.select((state) => state.error),
        (_, error) {
      if (error != null) showErrorMessage(context, error);
    });
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      backgroundColor: _pageColor,
      body: isWide ? _wideLayout() : _mobileLayout(),
    );
  }

  Widget _wideLayout() {
    return Row(
      children: [
        const Expanded(flex: 57, child: _BrandPanel()),
        Expanded(
          flex: 43,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: _loginCard(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _mobileLayout() {
    return CustomPaint(
      painter: const _BackdropPainter(),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Image.asset("assets/Cube.png", width: 72),
                const SizedBox(height: 12),
                const Text(
                  "Aqvion AI",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 28),
                _loginCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _loginCard() {
    final isLoading = ref.watch(loginViewModelProvider).isLoading;
    return Container(
      constraints: const BoxConstraints(maxWidth: 390),
      padding: const EdgeInsets.fromLTRB(1, 3, 1, 1),
      // Shows around the inner card as its border, with an accent on top.
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_accent, _accent, _cardBorder, _cardBorder],
          stops: [0, 0.02, 0.04, 1],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 60,
            offset: Offset(0, 24),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(36, 36, 36, 34),
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(17),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              "Server Login",
              style: TextStyle(
                color: Colors.white,
                fontSize: 29,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              "Sign in to continue",
              style: TextStyle(color: _mutedText, fontSize: 14),
            ),
            const SizedBox(height: 26),
            _field(
              label: "Username or email",
              hint: "Enter username or email",
              icon: Icons.person_outline,
              controller: usernameController,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            _field(
              label: "Password",
              hint: "Enter password",
              icon: Icons.lock_outline,
              controller: passwordController,
              obscureText: obscurePassword,
              onSubmitted: (_) => login(),
              suffixIcon: IconButton(
                tooltip: obscurePassword ? "Show password" : "Hide password",
                icon: Icon(
                  obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 19,
                  color: _mutedText,
                ),
                onPressed: () =>
                    setState(() => obscurePassword = !obscurePassword),
              ),
            ),
            const SizedBox(height: 28),
            _loginButton(isLoading),
            const SizedBox(height: 22),
            const Row(
              children: [
                Expanded(child: Divider(color: _cardBorder)),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    "New here?",
                    style: TextStyle(color: _mutedText, fontSize: 12),
                  ),
                ),
                Expanded(child: Divider(color: _cardBorder)),
              ],
            ),
            const SizedBox(height: 16),
            _registerButton(
              Icons.rocket_launch_outlined,
              "Start free trial",
              "For one person",
              Plan.trial,
            ),
            const SizedBox(height: 10),
            _registerButton(
              Icons.apartment_rounded,
              "Register as Enterprise",
              "For companies and teams",
              Plan.enterprise,
            ),
            const SizedBox(height: 24),
            const Text(
              "Version 1.0.0",
              textAlign: TextAlign.center,
              style: TextStyle(color: _mutedText, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    bool obscureText = false,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
    Widget? suffixIcon,
  }) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: color, width: width),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscureText,
          textInputAction: textInputAction,
          onSubmitted: onSubmitted,
          cursorColor: _accent,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: _mutedText, fontSize: 14),
            filled: true,
            fillColor: _pageColor,
            isDense: true,
            visualDensity: VisualDensity.standard,
            contentPadding: const EdgeInsets.symmetric(vertical: 15),
            prefixIcon: Icon(icon, size: 19, color: _mutedText),
            suffixIcon: suffixIcon,
            enabledBorder: border(_fieldBorder),
            focusedBorder: border(_accent, 1.5),
          ),
        ),
      ],
    );
  }

  Widget _registerButton(
      IconData icon, String title, String text, Plan type) {
    return OutlinedButton(
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => RegistrationScreen(type: type)),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: _pageColor,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        side: const BorderSide(color: _cardBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: _accent),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: const TextStyle(color: _mutedText, fontSize: 12),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              size: 20, color: _mutedText),
        ],
      ),
    );
  }

  Widget _loginButton(bool isLoading) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        gradient: const LinearGradient(
          colors: [Color(0xFF4F46D8), Color(0xFF84418E)],
        ),
      ),
      child: TextButton(
        onPressed: isLoading ? null : login,
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(46),
          visualDensity: VisualDensity.standard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Text(
                "Login",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
      ),
    );
  }
}

/// Left side of the wide layout: logo, name and what the app manages.
class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  static const _features = [
    ("Linux Servers", Color(0xFFA9C95A)),
    ("Docker", Color(0xFF5B9FE0)),
    ("Kubernetes", _accent),
    ("Monitoring", Color(0xFFF2C75C)),
    ("CI/CD", Color(0xFFC2609B)),
  ];

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _BackdropPainter(),
      child: LayoutBuilder(
        builder: (context, constraints) => Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
                constraints.maxWidth * 0.157, 40, 32, 40),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset("assets/Cube.png", width: 82),
                  const SizedBox(height: 22),
                  const Text(
                    "Aqvion AI",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 47,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    "Secure SSH Terminal\n& Server Management",
                    style: TextStyle(
                      color: Color(0xFFCBD0DE),
                      fontSize: 24,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 34),
                  // Three chips per row at most, as in the design.
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final (label, color) in _features)
                          _chip(label, color),
                      ],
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

  Widget _chip(String label, Color color) {
    return Container(
      width: 153,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: _cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dark background with a faint grid and two soft glows.
class _BackdropPainter extends CustomPainter {
  const _BackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas.clipRect(area);
    canvas.drawRect(area, Paint()..color = _brandColor);

    void glow(Offset center, double radius, Color color) {
      final circle = Rect.fromCircle(center: center, radius: radius);
      canvas.drawRect(
        area,
        Paint()
          ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
              .createShader(circle),
      );
    }

    glow(Offset(size.width * 0.16, size.height * 0.24), size.height * 0.42,
        const Color(0xFF3D1D33));
    glow(Offset(size.width * 0.82, size.height * 0.87), size.height * 0.52,
        const Color(0xFF2B2760));

    final line = Paint()..color = const Color(0x0AFFFFFF);
    for (double x = 34; x < size.width; x += 34) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (double y = 34; y < size.height; y += 34) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter oldDelegate) => false;
}
