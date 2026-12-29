import 'package:flutter/material.dart';

import 'package:aqvionai/features/auth/view/countries.dart';
import 'package:aqvionai/features/auth/view/legal_texts.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';

enum RegistrationType { freeTrial, enterprise }

const _teamSizes = ["1 to 10", "11 to 50", "51 to 200", "More than 200"];
const _minPasswordLength = 12;

/// Registration for a free trial or a company. The backend has no
/// registration yet, so the form is only checked: nothing is sent or saved.
class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key, required this.type});

  /// The choice selected at first; it can be changed on the page.
  final RegistrationType type;

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _company = TextEditingController();
  final _website = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _repeatPassword = TextEditingController();

  late RegistrationType _type = widget.type;
  String? _teamSize;
  String? _country;
  bool _termsAccepted = false;
  bool _disclaimerAccepted = false;

  bool get _isCompany => _type == RegistrationType.enterprise;

  @override
  void dispose() {
    for (final controller in [
      _company,
      _website,
      _name,
      _email,
      _password,
      _repeatPassword,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _choose(RegistrationType type) {
    if (type == _type) return;
    setState(() {
      _type = type;
      // The texts differ, so they have to be accepted again.
      _termsAccepted = false;
      _disclaimerAccepted = false;
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    showDialog<void>(
      context: context,
      builder: (context) => Theme(
        data: serversTheme,
        child: AlertDialog(
          title: const Text("Registration opens soon"),
          content: const Text(
            "Your details are complete, but registration isn't available yet. "
            "Nothing was sent or saved.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK"),
            ),
          ],
        ),
      ),
    );
  }

  FormFieldValidator<String> _required(String message) =>
      (value) => (value ?? "").trim().isEmpty ? message : null;

  String? _checkEmail(String? value) =>
      RegExp(r"^[^@\s]+@[^@\s]+\.[^@\s]+$").hasMatch((value ?? "").trim())
          ? null
          : "Enter a valid email address";

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    return Theme(
      data: serversTheme,
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
                horizontal: isWide ? 32 : 16, vertical: isWide ? 32 : 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: Form(key: _formKey, child: _page()),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _page() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(),
        const SizedBox(height: 22),
        const Text(
          "Create your account",
          style: TextStyle(
              color: serversText, fontSize: 27, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        const Text(
          "Choose how you want to use Aqvion AI",
          style: TextStyle(color: serversMutedText, fontSize: 14),
        ),
        const SizedBox(height: 20),
        _Pair(
          _choice(
            RegistrationType.freeTrial,
            icon: Icons.rocket_launch_outlined,
            title: "Free trial",
            subtitle: "For one person",
            points: const [
              "14 days, up to 2 servers",
              "You add your own servers and keys",
              "Starts after confirming your email",
            ],
          ),
          _choice(
            RegistrationType.enterprise,
            icon: Icons.apartment_rounded,
            title: "Company",
            subtitle: "For teams",
            points: const [
              "Admin, sub-admins, users and groups",
              "Only admins add servers and keys",
              "Starts after our approval",
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_isCompany) ...[_companySection(), const SizedBox(height: 16)],
        _personSection(),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 12,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _accept(
                  title: termsTitle,
                  text: termsFor(company: _isCompany),
                  value: _termsAccepted,
                  onChanged: (value) => _termsAccepted = value,
                ),
                _accept(
                  title: disclaimerTitle,
                  text: disclaimerFor(company: _isCompany),
                  value: _disclaimerAccepted,
                  onChanged: (value) => _disclaimerAccepted = value,
                ),
              ],
            ),
            FilledButton(
              onPressed: _submit,
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 22)),
              child: Text(_isCompany ? "Send registration" : "Start free trial"),
            ),
          ],
        ),
      ],
    );
  }

  Widget _header() => Row(
        children: [
          Image.asset("assets/Cube.png", width: 38),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              "Aqvion AI",
              style: TextStyle(
                  color: serversText,
                  fontSize: 18,
                  fontWeight: FontWeight.bold),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Back to login"),
          ),
        ],
      );

  Widget _choice(
    RegistrationType type, {
    required IconData icon,
    required String title,
    required String subtitle,
    required List<String> points,
  }) {
    final selected = _type == type;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? const Color(0xFFEEF2FF) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? serversPrimary : serversLine,
            width: 1.8,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _choose(type),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              spacing: 11,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color:
                            selected ? Colors.white : const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(icon, color: serversPrimary, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                                color: serversText,
                                fontSize: 16,
                                fontWeight: FontWeight.bold),
                          ),
                          Text(
                            subtitle,
                            style: const TextStyle(
                                color: serversMutedText, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_off_rounded,
                      color:
                          selected ? serversPrimary : const Color(0xFF9CA3AF),
                    ),
                  ],
                ),
                for (final point in points)
                  Row(
                    children: [
                      const Icon(Icons.check_rounded,
                          size: 17, color: Color(0xFF15803D)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          point,
                          style: const TextStyle(
                              color: serversText, fontSize: 13.5),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _companySection() => _Section(
        title: "Company",
        children: [
          _Pair(
            _field("Company name", _company, "Enter company name",
                Icons.apartment_rounded,
                validator: _required("Enter the company name")),
            _field("Website (optional)", _website, "company.com",
                Icons.public_rounded,
                keyboardType: TextInputType.url),
          ),
          _Pair(
            _Labelled(
              "Number of users",
              DropdownButtonFormField<String>(
                initialValue: _teamSize,
                isExpanded: true,
                hint: const Text("Choose"),
                icon: const Icon(Icons.expand_more_rounded),
                style: serversTheme.textTheme.bodyLarge?.copyWith(
                    color: serversText, fontSize: 14.5),
                decoration: _decoration(null, Icons.groups_outlined),
                items: [
                  for (final size in _teamSizes)
                    DropdownMenuItem(value: size, child: Text(size)),
                ],
                onChanged: (size) => _teamSize = size,
                validator: _required("Choose the number of users"),
              ),
            ),
            _Labelled(
              "Country",
              DropdownButtonFormField<String>(
                initialValue: _country,
                isExpanded: true,
                menuMaxHeight: 360,
                hint: const Text("Choose"),
                icon: const Icon(Icons.expand_more_rounded),
                style: serversTheme.textTheme.bodyLarge?.copyWith(
                    color: serversText, fontSize: 14.5),
                decoration: _decoration(null, Icons.flag_outlined),
                items: [
                  for (final country in countries)
                    DropdownMenuItem(value: country, child: Text(country)),
                ],
                onChanged: (country) => _country = country,
                validator: _required("Choose the country"),
              ),
            ),
          ),
        ],
      );

  Widget _personSection() => _Section(
        title: _isCompany ? "First admin" : "Your details",
        children: [
          _Pair(
            _field("Your name", _name, "Enter your name",
                Icons.person_outline_rounded,
                validator: _required("Enter your name")),
            _field(_isCompany ? "Work email" : "Email", _email,
                "name@example.com", Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                validator: _checkEmail),
          ),
          _Pair(
            _Labelled(
              "Password",
              _PasswordField(
                controller: _password,
                decoration: _decoration("Enter password", Icons.lock_outline)
                    .copyWith(
                        helperText: "At least $_minPasswordLength characters"),
                validator: (value) => (value ?? "").length < _minPasswordLength
                    ? "Use at least $_minPasswordLength characters"
                    : null,
              ),
            ),
            _Labelled(
              "Repeat password",
              _PasswordField(
                controller: _repeatPassword,
                decoration: _decoration("Enter it again", Icons.lock_outline),
                validator: (value) => value != _password.text
                    ? "The passwords are not the same"
                    : null,
              ),
            ),
          ),
        ],
      );

  /// Checkbox for one text, whose name opens it for reading.
  Widget _accept({
    required String title,
    required List<LegalSection> text,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) =>
      FormField<bool>(
        validator: (_) => value ? null : "Accept the $title to register",
        builder: (field) {
          void change(bool accepted) {
            setState(() => onChanged(accepted));
            field.reset();
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: value,
                    semanticLabel: "I accept the $title",
                    onChanged: (accepted) => change(accepted!),
                  ),
                  const Text(
                    "I accept the ",
                    style: TextStyle(color: serversText, fontSize: 13.5),
                  ),
                  Flexible(
                    child: InkWell(
                      onTap: () async {
                        final accepted = await showDialog<bool>(
                          context: context,
                          builder: (_) => _LegalDialog(title, text),
                        );
                        if (accepted == true && mounted) change(true);
                      },
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: serversPrimary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                          decorationColor: serversPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (field.errorText case final error?)
                Padding(
                  padding: const EdgeInsets.only(left: 12, bottom: 4),
                  child: Text(
                    error,
                    style: TextStyle(
                        color: serversTheme.colorScheme.error, fontSize: 12),
                  ),
                ),
            ],
          );
        },
      );

  Widget _field(
    String label,
    TextEditingController controller,
    String hint,
    IconData icon, {
    TextInputType? keyboardType,
    FormFieldValidator<String>? validator,
  }) =>
      _Labelled(
        label,
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          textInputAction: TextInputAction.next,
          style: const TextStyle(color: serversText, fontSize: 14.5),
          decoration: _decoration(hint, icon),
          validator: validator,
        ),
      );

  InputDecoration _decoration(String? hint, IconData icon) => InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, size: 20),
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
      );
}

/// Two widgets side by side, or below each other when there is little room.
class _Pair extends StatelessWidget {
  const _Pair(this.first, this.second);

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth < 560
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [first, second],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [Expanded(child: first), Expanded(child: second)],
              ),
      );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: serversLine),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0A0F172A), blurRadius: 12, offset: Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Text(
              title,
              style: const TextStyle(
                  color: serversText,
                  fontSize: 16,
                  fontWeight: FontWeight.bold),
            ),
            ...children,
          ],
        ),
      );
}

/// Shows one text in full. Returns true when it is accepted there.
class _LegalDialog extends StatelessWidget {
  const _LegalDialog(this.title, this.sections);

  final String title;
  final List<LegalSection> sections;

  @override
  Widget build(BuildContext context) => Theme(
        data: serversTheme,
        child: AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final section in sections) ...[
                    Text(
                      section.title,
                      style: const TextStyle(
                          color: serversText,
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      section.text,
                      style: const TextStyle(
                          color: serversMutedText, fontSize: 14, height: 1.45),
                    ),
                    const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Close"),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Accept"),
            ),
          ],
        ),
      );
}

class _Labelled extends StatelessWidget {
  const _Labelled(this.label, this.child);

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 7,
        children: [
          Text(
            label,
            style: const TextStyle(
                color: serversText,
                fontSize: 13.5,
                fontWeight: FontWeight.w600),
          ),
          child,
        ],
      );
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.controller,
    required this.decoration,
    required this.validator,
  });

  final TextEditingController controller;
  final InputDecoration decoration;
  final FormFieldValidator<String> validator;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: widget.controller,
        obscureText: _obscure,
        textInputAction: TextInputAction.next,
        style: const TextStyle(color: serversText, fontSize: 14.5),
        validator: widget.validator,
        decoration: widget.decoration.copyWith(
          suffixIcon: IconButton(
            tooltip: _obscure ? "Show password" : "Hide password",
            icon: Icon(
              _obscure
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              size: 20,
            ),
            onPressed: () => setState(() => _obscure = !_obscure),
          ),
        ),
      );
}
