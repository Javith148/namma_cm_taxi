import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/document_picker_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bank_provider.dart';

class BankAccountScreen extends StatefulWidget {
  const BankAccountScreen({super.key});

  @override
  State<BankAccountScreen> createState() => _BankAccountScreenState();
}

class _BankAccountScreenState extends State<BankAccountScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _holderController;
  late TextEditingController _accountController;
  late TextEditingController _confirmAccountController;
  late TextEditingController _ifscController;
  late TextEditingController _bankNameController;
  late TextEditingController _branchController;

  File? _passbookImage;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final bankProvider = Provider.of<BankProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    bankProvider.loadBankDetails(authProvider);

    final existing = bankProvider.bankAccount;
    _holderController = TextEditingController(
      text: existing?.accountHolderName ?? authProvider.displayName,
    );
    _accountController = TextEditingController(text: existing?.accountNumber ?? '');
    _confirmAccountController =
        TextEditingController(text: existing?.accountNumber ?? '');
    _ifscController = TextEditingController(text: existing?.ifscCode ?? '');
    _bankNameController = TextEditingController(text: existing?.bankName ?? '');
    _branchController = TextEditingController(text: existing?.branchName ?? '');

    if (existing?.passbookPhotoPath != null &&
        File(existing!.passbookPhotoPath!).existsSync()) {
      _passbookImage = File(existing.passbookPhotoPath!);
    }
  }

  @override
  void dispose() {
    _holderController.dispose();
    _accountController.dispose();
    _confirmAccountController.dispose();
    _ifscController.dispose();
    _bankNameController.dispose();
    _branchController.dispose();
    super.dispose();
  }

  void _onIfscChanged(String value) {
    final detected = BankProvider.resolveBankName(value);
    if (detected.isNotEmpty && _bankNameController.text.isEmpty) {
      setState(() {
        _bankNameController.text = detected;
      });
    }
  }

  Future<void> _pickPassbook() async {
    final file = await DocumentPickerService.pickDocumentImage(
      context: context,
      title: 'Bank Passbook / Cancelled Cheque',
    );
    if (file != null) {
      setState(() => _passbookImage = file);
    }
  }

  Future<void> _saveBank() async {
    if (!_formKey.currentState!.validate()) return;

    if (_passbookImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload a photo of your Bank Passbook or Cancelled Cheque'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final bankProvider = Provider.of<BankProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    final success = await bankProvider.saveBankDetails(
      authProvider: authProvider,
      accountHolderName: _holderController.text.trim(),
      accountNumber: _accountController.text.trim(),
      ifscCode: _ifscController.text.trim().toUpperCase(),
      bankName: _bankNameController.text.trim(),
      branchName: _branchController.text.trim(),
      passbookPhotoPath: _passbookImage!.path,
    );

    setState(() => _isSaving = false);

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Bank Account & Passbook details saved successfully!'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Bank Details for Payout'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Info Banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.yellowLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primaryYellow),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.account_balance_rounded, color: AppColors.secondaryRed, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Provide your bank account details and passbook photo to receive instant daily earnings payouts with 0% deduction.',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.textPrimary,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Account Holder Name
              _buildLabel('Account Holder Name'),
              TextFormField(
                controller: _holderController,
                decoration: const InputDecoration(
                  hintText: 'Name as in bank account',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Enter account holder name' : null,
              ),

              const SizedBox(height: 16),

              // Account Number
              _buildLabel('Bank Account Number'),
              TextFormField(
                controller: _accountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: 'Enter your bank account number',
                  prefixIcon: Icon(Icons.pin_outlined),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Enter account number';
                  if (val.trim().length < 9) return 'Enter valid account number';
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Confirm Account Number
              _buildLabel('Confirm Account Number'),
              TextFormField(
                controller: _confirmAccountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: 'Enter your confirm account number',
                  prefixIcon: Icon(Icons.check_circle_outline_rounded),
                ),
                validator: (val) {
                  if (val != _accountController.text) {
                    return 'Account numbers do not match';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // IFSC Code
              _buildLabel('IFSC Code'),
              TextFormField(
                controller: _ifscController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  hintText: 'Enter your IFSC code',
                  prefixIcon: Icon(Icons.domain_rounded),
                ),
                onChanged: _onIfscChanged,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Enter IFSC code';
                  if (val.trim().length != 11) return 'IFSC must be 11 characters';
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Bank Name
              _buildLabel('Bank Name'),
              TextFormField(
                controller: _bankNameController,
                decoration: const InputDecoration(
                  hintText: 'Enter your bank name',
                  prefixIcon: Icon(Icons.account_balance_outlined),
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Enter bank name' : null,
              ),

              const SizedBox(height: 16),

              // Branch Name
              _buildLabel('Branch Name'),
              TextFormField(
                controller: _branchController,
                decoration: const InputDecoration(
                  hintText: 'Enter your branch name',
                  prefixIcon: Icon(Icons.place_outlined),
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Enter branch name' : null,
              ),

              const SizedBox(height: 24),

              // Bank Passbook Photo Upload
              Text(
                'Upload Bank Passbook / Cheque',
                style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Upload the front page of your bank passbook showing your name, account number, and IFSC code clearly.',
                style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary),
              ),

              const SizedBox(height: 12),

              InkWell(
                onTap: _pickPassbook,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: double.infinity,
                  height: 160,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _passbookImage != null ? AppColors.success : AppColors.border,
                      width: 1.5,
                    ),
                  ),
                  child: _passbookImage != null
                      ? Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(15),
                              child: Image.file(
                                _passbookImage!,
                                width: double.infinity,
                                height: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.black87,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.edit, color: Colors.white, size: 14),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Change Photo',
                                      style: GoogleFonts.inter(fontSize: 11, color: Colors.white),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: const BoxDecoration(
                                color: AppColors.yellowLight,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                color: AppColors.secondaryRed,
                                size: 30,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Tap to Capture or Upload Passbook Photo',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              'Supports Camera Photo & Gallery Images',
                              style: GoogleFonts.inter(fontSize: 11, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 32),

              // Save Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveBank,
                  child: _isSaving
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : Text(
                          'Save & Verify Bank Account',
                          style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                ),
              ),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }
}
