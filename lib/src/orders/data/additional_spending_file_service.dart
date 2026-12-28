import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sharix_mobile/src/orders/models/additional_spending_models.dart';
import 'package:url_launcher/url_launcher.dart';

class AdditionalSpendingFileService {
  AdditionalSpendingFileService({ImagePicker? imagePicker})
    : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  Future<AdditionalPurchaseProofDraft?> takePhoto() async {
    final file = await _imagePicker.pickImage(source: ImageSource.camera);
    return _draft(file);
  }

  Future<AdditionalPurchaseProofDraft?> pickImage() async {
    final file = await _imagePicker.pickImage(source: ImageSource.gallery);
    return _draft(file);
  }

  Future<AdditionalPurchaseProofDraft?> pickFile() async {
    const group = XTypeGroup(
      label: 'Expense proof',
      extensions: <String>['jpg', 'jpeg', 'png', 'pdf'],
    );
    final file = await openFile(acceptedTypeGroups: const [group]);
    return _draft(file);
  }

  Future<void> openDownloadedProof({
    required List<int> bytes,
    required String filename,
  }) async {
    if (bytes.isEmpty) return;
    final directory = await getTemporaryDirectory();
    final safeName = _safeFilename(filename);
    final file = File('${directory.path}/$safeName');
    await file.writeAsBytes(bytes, flush: true);
    final opened = await launchUrl(
      file.uri,
      mode: LaunchMode.externalApplication,
    );
    if (!opened) {
      throw StateError('Unable to open downloaded proof.');
    }
  }

  Future<AdditionalPurchaseProofDraft?> _draft(XFile? file) async {
    if (file == null) return null;
    return AdditionalPurchaseProofDraft(
      bytes: await file.readAsBytes(),
      filename: file.name,
    );
  }

  String _safeFilename(String value) {
    final normalized = value.trim().replaceAll(
      RegExp(r'[^A-Za-z0-9._-]+'),
      '_',
    );
    return normalized.isEmpty ? 'expense-proof' : normalized;
  }
}
