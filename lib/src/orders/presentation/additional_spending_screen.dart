import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/orders/data/additional_spending_file_service.dart';
import 'package:sharix_mobile/src/orders/models/additional_spending_models.dart';
import 'package:sharix_mobile/src/orders/presentation/order_providers.dart';

class AdditionalSpendingScreen extends ConsumerStatefulWidget {
  const AdditionalSpendingScreen({
    super.key,
    required this.orderId,
    this.stagePublicId,
  });

  final int orderId;
  final String? stagePublicId;

  @override
  ConsumerState<AdditionalSpendingScreen> createState() =>
      _AdditionalSpendingScreenState();
}

class _AdditionalSpendingScreenState
    extends ConsumerState<AdditionalSpendingScreen> {
  final _files = AdditionalSpendingFileService();
  bool _working = false;

  Future<void> _refresh() async {
    ref.invalidate(additionalSpendingProvider(widget.orderId));
    ref.invalidate(orderExecutionProvider(widget.orderId));
    await ref.read(additionalSpendingProvider(widget.orderId).future);
  }

  Future<void> _editPolicy(AdditionalSpendingSnapshot snapshot) async {
    final l10n = AppLocalizations.of(context);
    var purchases = snapshot.policy.allowProviderPurchases;
    var related = snapshot.policy.allowProviderRelatedServices;
    var unlimited = snapshot.policy.limitUnlimited;
    final limit = TextEditingController(
      text: snapshot.policy.limitAmount ?? '',
    );
    final draft = await showDialog<AdditionalSpendingPolicyDraft>(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setDialogState) => AlertDialog(
                  title: Text(l10n.additionalSpendingPolicy),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.additionalSpendingPurchasesAllowed),
                          value: purchases,
                          onChanged:
                              (value) =>
                                  setDialogState(() => purchases = value),
                        ),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.additionalSpendingRelatedAllowed),
                          value: related,
                          onChanged:
                              (value) => setDialogState(() => related = value),
                        ),
                        if (purchases || related) ...[
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: Text(l10n.additionalSpendingUnlimited),
                            value: unlimited,
                            onChanged:
                                (value) =>
                                    setDialogState(() => unlimited = value),
                          ),
                          if (!unlimited)
                            TextField(
                              controller: limit,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: l10n.additionalSpendingLimit,
                                suffixText: snapshot.totals.currency,
                              ),
                            ),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          l10n.additionalSpendingImpactHelp,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(l10n.orderExecutionCancel),
                    ),
                    FilledButton(
                      onPressed: () {
                        if ((purchases || related) &&
                            !unlimited &&
                            limit.text.trim().isEmpty) {
                          return;
                        }
                        Navigator.pop(
                          context,
                          AdditionalSpendingPolicyDraft(
                            allowProviderPurchases: purchases,
                            allowProviderRelatedServices: related,
                            unlimited: unlimited,
                            limitAmount: limit.text.trim(),
                            currency: snapshot.totals.currency,
                          ),
                        );
                      },
                      child: Text(l10n.additionalSpendingSave),
                    ),
                  ],
                ),
          ),
    );
    limit.dispose();
    if (draft == null) return;
    await _run(() async {
      await ref
          .read(ordersRepositoryProvider)
          .updateAdditionalSpendingPolicy(widget.orderId, draft);
    });
  }

  Future<void> _createPurchase(AdditionalSpendingSnapshot snapshot) async {
    final l10n = AppLocalizations.of(context);
    final title = TextEditingController();
    final description = TextEditingController();
    final amount = TextEditingController();
    final draft = await showDialog<AdditionalPurchaseDraft>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(
              widget.stagePublicId == null
                  ? l10n.additionalSpendingAddExpense
                  : l10n.additionalSpendingStageExpense,
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: title,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: l10n.additionalSpendingPurchaseTitle,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.additionalSpendingPurchaseAmount,
                      suffixText: snapshot.totals.currency,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: description,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: l10n.additionalSpendingPurchaseDescription,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l10n.orderExecutionCancel),
              ),
              FilledButton(
                onPressed: () {
                  if (title.text.trim().isEmpty || amount.text.trim().isEmpty) {
                    return;
                  }
                  Navigator.pop(
                    context,
                    AdditionalPurchaseDraft(
                      title: title.text.trim(),
                      description: description.text.trim(),
                      amount: amount.text.trim(),
                      stagePublicId: widget.stagePublicId,
                      currency: snapshot.totals.currency,
                    ),
                  );
                },
                child: Text(l10n.additionalSpendingCreateDraft),
              ),
            ],
          ),
    );
    title.dispose();
    description.dispose();
    amount.dispose();
    if (draft == null) return;
    await _run(() async {
      await ref
          .read(ordersRepositoryProvider)
          .createAdditionalPurchase(widget.orderId, draft);
    });
  }

  Future<void> _proof(AdditionalPurchase purchase) async {
    final l10n = AppLocalizations.of(context);
    final source = await showModalBottomSheet<_ProofSource>(
      context: context,
      builder:
          (context) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: Text(l10n.additionalSpendingTakePhoto),
                  onTap: () => Navigator.pop(context, _ProofSource.camera),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: Text(l10n.additionalSpendingPickImage),
                  onTap: () => Navigator.pop(context, _ProofSource.image),
                ),
                ListTile(
                  leading: const Icon(Icons.attach_file),
                  title: Text(l10n.additionalSpendingPickFile),
                  onTap: () => Navigator.pop(context, _ProofSource.file),
                ),
              ],
            ),
          ),
    );
    if (source == null) return;
    final proof = switch (source) {
      _ProofSource.camera => await _files.takePhoto(),
      _ProofSource.image => await _files.pickImage(),
      _ProofSource.file => await _files.pickFile(),
    };
    if (proof == null) return;
    await _run(() async {
      await ref
          .read(ordersRepositoryProvider)
          .attachAdditionalPurchaseProof(
            widget.orderId,
            purchase.publicId,
            proof,
          );
    });
  }

  Future<void> _openProof(AdditionalPurchaseProof proof) async {
    await _run(() async {
      final bytes = await ref
          .read(ordersRepositoryProvider)
          .downloadAdditionalPurchaseProof(proof.downloadUrl);
      await _files.openDownloadedProof(
        bytes: bytes,
        filename: proof.filename.isEmpty ? proof.title : proof.filename,
      );
    });
  }

  Future<void> _purchaseAction(
    AdditionalPurchase purchase,
    String action,
  ) async {
    await _run(() async {
      await ref
          .read(ordersRepositoryProvider)
          .performAdditionalPurchaseAction(
            widget.orderId,
            purchase.publicId,
            action,
          );
    });
  }

  Future<void> _run(Future<void> Function() task) async {
    if (_working) return;
    setState(() => _working = true);
    try {
      await task();
      ref.invalidate(additionalSpendingProvider(widget.orderId));
      ref.invalidate(orderExecutionProvider(widget.orderId));
      ref.invalidate(orderDetailProvider(widget.orderId));
      await ref.read(additionalSpendingProvider(widget.orderId).future);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(additionalSpendingProvider(widget.orderId));
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.additionalSpendingTitle),
        actions: [
          IconButton(
            tooltip: l10n.additionalSpendingRefresh,
            onPressed: _working ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (error, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(error.toString(), textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _refresh,
                      child: Text(l10n.additionalSpendingRefresh),
                    ),
                  ],
                ),
              ),
            ),
        data: (snapshot) => _body(snapshot),
      ),
    );
  }

  Widget _body(AdditionalSpendingSnapshot snapshot) {
    final l10n = AppLocalizations.of(context);
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.additionalSpendingPolicy,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      if (snapshot.can(AdditionalSpendingAction.updatePolicy))
                        TextButton(
                          onPressed:
                              _working ? null : () => _editPolicy(snapshot),
                          child: Text(l10n.additionalSpendingEditPolicy),
                        ),
                    ],
                  ),
                  _line(
                    l10n.additionalSpendingPurchasesAllowed,
                    snapshot.policy.allowProviderPurchases
                        ? l10n.additionalSpendingAllowed
                        : l10n.additionalSpendingForbidden,
                  ),
                  _line(
                    l10n.additionalSpendingRelatedAllowed,
                    snapshot.policy.allowProviderRelatedServices
                        ? l10n.additionalSpendingAllowed
                        : l10n.additionalSpendingForbidden,
                  ),
                  _line(
                    l10n.additionalSpendingLimit,
                    snapshot.policy.limitUnlimited
                        ? l10n.additionalSpendingNoLimit
                        : '${snapshot.policy.limitAmount ?? '0.00'} ${snapshot.totals.currency}',
                  ),
                  const Divider(),
                  _line(
                    l10n.additionalSpendingConfirmed,
                    '${snapshot.totals.confirmedAmount} ${snapshot.totals.currency}',
                  ),
                  _line(
                    l10n.additionalSpendingIncluded,
                    '${snapshot.totals.includedAmount} ${snapshot.totals.currency}',
                  ),
                  _line(
                    l10n.additionalSpendingRemaining,
                    snapshot.totals.remainingAmount == null
                        ? l10n.additionalSpendingNoLimit
                        : '${snapshot.totals.remainingAmount} ${snapshot.totals.currency}',
                  ),
                ],
              ),
            ),
          ),
          if (snapshot.can(AdditionalSpendingAction.createPurchase)) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _working ? null : () => _createPurchase(snapshot),
              icon: const Icon(Icons.add_shopping_cart_outlined),
              label: Text(
                widget.stagePublicId == null
                    ? l10n.additionalSpendingAddExpense
                    : l10n.additionalSpendingStageExpense,
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (snapshot.purchases.isEmpty)
            Text(l10n.additionalSpendingNoPurchases)
          else
            for (final purchase in snapshot.purchases) ...[
              _PurchaseCard(
                purchase: purchase,
                working: _working,
                onProof: () => _proof(purchase),
                onConfirm: () => _purchaseAction(purchase, 'confirm'),
                onCancel: () => _purchaseAction(purchase, 'cancel'),
                onOpenProof: _openProof,
              ),
              const SizedBox(height: 12),
            ],
          if (snapshot.paymentBreakdown != null) ...[
            const SizedBox(height: 8),
            _PaymentBreakdownCard(breakdown: snapshot.paymentBreakdown!),
          ],
        ],
      ),
    );
  }

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 12),
        Text(value, textAlign: TextAlign.end),
      ],
    ),
  );
}

class _PurchaseCard extends StatelessWidget {
  const _PurchaseCard({
    required this.purchase,
    required this.working,
    required this.onProof,
    required this.onConfirm,
    required this.onCancel,
    required this.onOpenProof,
  });

  final AdditionalPurchase purchase;
  final bool working;
  final VoidCallback onProof;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;
  final ValueChanged<AdditionalPurchaseProof> onOpenProof;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    purchase.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Chip(
                  label: Text(
                    purchase.isConfirmed
                        ? l10n.additionalSpendingConfirmedState
                        : l10n.additionalSpendingDraft,
                  ),
                ),
              ],
            ),
            Text('${purchase.amount} ${purchase.currency}'),
            if (purchase.stageTitle.isNotEmpty) Text(purchase.stageTitle),
            if (purchase.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(purchase.description),
            ],
            if (purchase.proofs.isNotEmpty) ...[
              const Divider(height: 24),
              Text(
                l10n.additionalSpendingProofs,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              for (final proof in purchase.proofs)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: const Icon(Icons.receipt_long_outlined),
                  title: Text(
                    proof.filename.isEmpty ? proof.title : proof.filename,
                  ),
                  subtitle:
                      proof.mediaType.isEmpty ? null : Text(proof.mediaType),
                  onTap: working ? null : () => onOpenProof(proof),
                ),
            ],
            if (purchase.availableActions.isNotEmpty) ...[
              const Divider(height: 24),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (purchase.can(AdditionalSpendingAction.attachProof))
                    OutlinedButton.icon(
                      onPressed: working ? null : onProof,
                      icon: const Icon(Icons.attach_file),
                      label: Text(l10n.additionalSpendingAddProof),
                    ),
                  if (purchase.can(AdditionalSpendingAction.confirmPurchase))
                    FilledButton.icon(
                      onPressed: working ? null : onConfirm,
                      icon: const Icon(Icons.check_circle_outline),
                      label: Text(l10n.additionalSpendingConfirm),
                    ),
                  if (purchase.can(AdditionalSpendingAction.cancelPurchase))
                    OutlinedButton.icon(
                      onPressed: working ? null : onCancel,
                      icon: const Icon(Icons.cancel_outlined),
                      label: Text(l10n.additionalSpendingCancelDraft),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PaymentBreakdownCard extends StatelessWidget {
  const _PaymentBreakdownCard({required this.breakdown});

  final PaymentBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rows = <(String, String)>[];
    void add(String label, String value) {
      if (value.isNotEmpty) rows.add((label, value));
    }

    add(l10n.additionalSpendingMainService, breakdown.serviceAmount);
    add(l10n.additionalSpendingExpenses, breakdown.additionalExpensesAmount);
    add(
      l10n.additionalSpendingProcessingFee,
      breakdown.additionalExpensesProcessingFeeAmount,
    );
    add(l10n.additionalSpendingTotalPayable, breakdown.totalAmount);
    add(
      l10n.additionalSpendingProviderReward,
      breakdown.providerServiceRewardAmount,
    );
    add(
      l10n.additionalSpendingProviderReimbursement,
      breakdown.providerExpenseReimbursementAmount,
    );
    if (rows.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.additionalSpendingPaymentBreakdown,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Expanded(child: Text(row.$1)),
                    Text('${row.$2} ${breakdown.currency}'),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

enum _ProofSource { camera, image, file }
