import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:erp_app/api_manager/api_client.dart';

class InstituteLogo extends StatefulWidget {
  const InstituteLogo({super.key, this.size = 60});

  final double size;

  @override
  State<InstituteLogo> createState() => _InstituteLogoState();
}

class _InstituteLogoState extends State<InstituteLogo> {
  String? _url;
  String _token = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final preferences = await SharedPreferences.getInstance();
    final instituteId = preferences.getInt('institute_id');
    final token = preferences.getString('auth_token') ?? '';
    if (!mounted) return;
    setState(() {
      _token = token;
      _url = instituteId == null
          ? null
          : '${ApiClient.baseUrl}/institute-details/logo/$instituteId';
    });
  }

    Widget _fallback() {
    return Image.asset(
      'assets/Image/GSlogo.png',
      width: widget.size * 1.9,
      height: widget.size,
      fit: BoxFit.contain,
    );
  }
  @override
  Widget build(BuildContext context) {
    final url = _url;
    if (url == null) return _fallback();

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        url,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.contain,
        headers: {'Authorization': 'Bearer $_token'},
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : SizedBox(width: widget.size, height: widget.size),
        errorBuilder: (context, error, stackTrace) => _fallback(),
      ),
    );
  }
}