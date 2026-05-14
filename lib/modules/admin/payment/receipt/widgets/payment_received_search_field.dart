import 'package:flutter/material.dart';
import 'package:linkschool/modules/common/app_colors.dart';

class PaymentReceivedSearchField extends StatelessWidget {
  final ValueChanged<String> onChanged;

  const PaymentReceivedSearchField({
    super.key,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search student name',
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppColors.text10Light,
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE5EAF3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.eLearningBtnColor1),
        ),
      ),
    );
  }
}
